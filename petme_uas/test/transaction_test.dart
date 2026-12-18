import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petme_uas/core/theme/app_theme.dart';
import 'package:petme_uas/features/transaction/data/models/pet_transaction.dart';
import 'package:petme_uas/features/transaction/data/transaction_repository.dart';
import 'package:petme_uas/features/transaction/presentation/providers/transaction_provider.dart';
import 'package:petme_uas/features/transaction/presentation/screens/checkout_screen.dart';
import 'package:petme_uas/features/transaction/presentation/screens/transaction_detail_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Backend Rekber in-memory yang meniru RPC 003_rekber_rpc_and_realtime.sql
/// (RLS multi-akun, penguncian status hewan, pencairan wallet_balance Seller,
/// komplain, dan auto-release 2 x 24 jam).
class FakeTransactionBackend {
  final Map<String, TransactionPetSummary> petsById = {};
  final Map<String, String> petOwnerById = {};
  final Map<String, PetTransaction> transactionsById = {};
  final Map<String, double> walletByUserId = {};

  int _txSeq = 1;

  void seedPet({
    required TransactionPetSummary pet,
    required String ownerId,
  }) {
    petsById[pet.id] = pet;
    petOwnerById[pet.id] = ownerId;
    walletByUserId.putIfAbsent(ownerId, () => 0);
  }

  PetTransaction createEscrow({
    required String buyerId,
    required String petId,
    required String paymentMethod,
    String? adoptionRequestId,
  }) {
    final pet = petsById[petId];
    final ownerId = petOwnerById[petId];
    if (pet == null || ownerId == null) {
      throw const PostgrestException(message: 'Hewan tidak ditemukan.');
    }
    if (ownerId == buyerId) {
      throw const PostgrestException(
        message: 'Anda tidak dapat membeli hewan milik Anda sendiri.',
      );
    }
    if (pet.status != 'available') {
      throw PostgrestException(
        message:
            'Hewan ini sudah tidak tersedia untuk ditransaksikan (status: ${pet.status}).',
      );
    }

    final reservedPet = TransactionPetSummary(
      id: pet.id,
      name: pet.name,
      category: pet.category,
      listingType: pet.listingType,
      price: pet.price,
      status: 'reserved',
      province: pet.province,
      city: pet.city,
      images: pet.images,
    );
    petsById[petId] = reservedPet;

    final tx = PetTransaction(
      id: 'tx-${_txSeq++}',
      petId: petId,
      buyerId: buyerId,
      sellerId: ownerId,
      adoptionRequestId: adoptionRequestId,
      amount: pet.price,
      paymentMethod: paymentMethod,
      status: TransactionStatus.escrowHeld,
      createdAt: DateTime.now(),
      pet: reservedPet,
    );
    transactionsById[tx.id] = tx;
    return tx;
  }

  PetTransaction markDelivered({
    required String userId,
    required String transactionId,
  }) {
    final tx = transactionsById[transactionId];
    if (tx == null) {
      throw const PostgrestException(message: 'Transaksi tidak ditemukan.');
    }
    if (tx.sellerId != userId) {
      throw const PostgrestException(
        message: 'Hanya penjual yang dapat menandai hewan sudah dikirim.',
      );
    }
    if (tx.status != TransactionStatus.escrowHeld) {
      throw const PostgrestException(
        message:
            'Transaksi hanya dapat ditandai dikirim saat berstatus escrow_held.',
      );
    }

    final now = DateTime.now();
    final updated = tx.copyWith(
      status: TransactionStatus.delivered,
      deliveredAt: now,
      autoReleaseAt: now.add(const Duration(hours: 48)),
      updatedAt: now,
    );
    transactionsById[transactionId] = updated;
    return updated;
  }

  PetTransaction confirmReceived({
    required String userId,
    required String transactionId,
  }) {
    final tx = transactionsById[transactionId];
    if (tx == null) {
      throw const PostgrestException(message: 'Transaksi tidak ditemukan.');
    }
    if (tx.buyerId != userId) {
      throw const PostgrestException(
        message: 'Hanya pembeli yang dapat mengonfirmasi penerimaan hewan.',
      );
    }
    if (tx.status != TransactionStatus.delivered) {
      throw const PostgrestException(
        message:
            'Konfirmasi penerimaan hanya dapat dilakukan saat transaksi berstatus delivered.',
      );
    }

    return _completeAndReleaseFunds(tx);
  }

  PetTransaction dispute({
    required String userId,
    required String transactionId,
    required String reason,
  }) {
    final tx = transactionsById[transactionId];
    if (tx == null) {
      throw const PostgrestException(message: 'Transaksi tidak ditemukan.');
    }
    if (tx.buyerId != userId) {
      throw const PostgrestException(
        message: 'Hanya pembeli yang dapat mengajukan komplain.',
      );
    }
    if (tx.status != TransactionStatus.delivered) {
      throw const PostgrestException(
        message:
            'Komplain hanya dapat diajukan saat transaksi berstatus delivered.',
      );
    }
    if (tx.autoReleaseAt != null && !DateTime.now().isBefore(tx.autoReleaseAt!)) {
      throw const PostgrestException(
        message: 'Batas waktu komplain 2 x 24 jam telah berakhir.',
      );
    }

    final updated = tx.copyWith(
      status: TransactionStatus.disputed,
      complaintReason: reason.trim(),
      updatedAt: DateTime.now(),
    );
    transactionsById[transactionId] = updated;
    return updated;
  }

  /// Helper simulasi skenario uji T16: mengubah `auto_release_at` ke waktu lampau.
  void overrideAutoReleaseAt(String transactionId, DateTime newTime) {
    final tx = transactionsById[transactionId]!;
    transactionsById[transactionId] = tx.copyWith(autoReleaseAt: newTime);
  }

  int releaseExpiredForUser(String userId) {
    var count = 0;
    final now = DateTime.now();
    for (final tx in List<PetTransaction>.from(transactionsById.values)) {
      if (tx.status == TransactionStatus.delivered &&
          tx.autoReleaseAt != null &&
          !now.isBefore(tx.autoReleaseAt!) &&
          tx.isParticipant(userId)) {
        _completeAndReleaseFunds(tx);
        count++;
      }
    }
    return count;
  }

  PetTransaction _completeAndReleaseFunds(PetTransaction tx) {
    final pet = petsById[tx.petId]!;
    final finalPetStatus = pet.isAdoption ? 'adopted' : 'sold';
    final updatedPet = TransactionPetSummary(
      id: pet.id,
      name: pet.name,
      category: pet.category,
      listingType: pet.listingType,
      price: pet.price,
      status: finalPetStatus,
      province: pet.province,
      city: pet.city,
      images: pet.images,
    );
    petsById[pet.id] = updatedPet;

    walletByUserId[tx.sellerId] =
        (walletByUserId[tx.sellerId] ?? 0) + tx.amount;

    final updatedTx = tx.copyWith(
      status: TransactionStatus.completed,
      updatedAt: DateTime.now(),
      pet: updatedPet,
    );
    transactionsById[tx.id] = updatedTx;
    return updatedTx;
  }
}

class FakeTransactionRepository implements BaseTransactionRepository {
  FakeTransactionRepository({
    required this.backend,
    required this.activeUserId,
  });

  final FakeTransactionBackend backend;
  String? activeUserId;
  bool simulateOffline = false;

  @override
  String? get currentUserId => activeUserId;

  String _requireUser() {
    if (activeUserId == null || activeUserId!.isEmpty) {
      throw const AuthException('Sesi login tidak ditemukan.');
    }
    return activeUserId!;
  }

  @override
  Future<List<PetTransaction>> fetchMyTransactions() async {
    if (simulateOffline) throw const SocketException('Failed host lookup');
    final userId = _requireUser();
    return backend.transactionsById.values
        .where((tx) => tx.isParticipant(userId))
        .toList();
  }

  @override
  Future<PetTransaction> fetchTransactionById(String transactionId) async {
    if (simulateOffline) throw const SocketException('Failed host lookup');
    final userId = _requireUser();
    final tx = backend.transactionsById[transactionId];
    if (tx == null || !tx.isParticipant(userId)) {
      throw const PostgrestException(message: 'Akses ditolak oleh RLS.');
    }
    return tx;
  }

  @override
  Future<PetTransaction> createEscrowTransaction({
    required String petId,
    required String paymentMethod,
    String? adoptionRequestId,
  }) async {
    if (simulateOffline) throw const SocketException('Failed host lookup');
    return backend.createEscrow(
      buyerId: _requireUser(),
      petId: petId,
      paymentMethod: paymentMethod,
      adoptionRequestId: adoptionRequestId,
    );
  }

  @override
  Future<PetTransaction> markDelivered(String transactionId) async {
    if (simulateOffline) throw const SocketException('Failed host lookup');
    return backend.markDelivered(
      userId: _requireUser(),
      transactionId: transactionId,
    );
  }

  @override
  Future<PetTransaction> confirmReceived(String transactionId) async {
    if (simulateOffline) throw const SocketException('Failed host lookup');
    return backend.confirmReceived(
      userId: _requireUser(),
      transactionId: transactionId,
    );
  }

  @override
  Future<PetTransaction> submitComplaint({
    required String transactionId,
    required String reason,
  }) async {
    if (simulateOffline) throw const SocketException('Failed host lookup');
    return backend.dispute(
      userId: _requireUser(),
      transactionId: transactionId,
      reason: reason,
    );
  }

  @override
  Future<int> releaseExpiredTransactions() async {
    if (simulateOffline) throw const SocketException('Failed host lookup');
    return backend.releaseExpiredForUser(_requireUser());
  }
}

void main() {
  const samplePet = TransactionPetSummary(
    id: 'pet-sale-1',
    name: 'Milo British Shorthair',
    category: 'Kucing',
    listingType: 'sale',
    price: 1500000,
    status: 'available',
    province: 'Bali',
    city: 'Kab. Badung',
  );

  late FakeTransactionBackend backend;
  late FakeTransactionRepository repoBuyerA;
  late FakeTransactionRepository repoSellerB;
  late FakeTransactionRepository repoOutsiderC;
  late TransactionProvider providerBuyerA;
  late TransactionProvider providerSellerB;
  late TransactionProvider providerOutsiderC;

  setUp(() {
    backend = FakeTransactionBackend();
    backend.seedPet(pet: samplePet, ownerId: 'seller-b');

    repoBuyerA = FakeTransactionRepository(
      backend: backend,
      activeUserId: 'buyer-a',
    );
    repoSellerB = FakeTransactionRepository(
      backend: backend,
      activeUserId: 'seller-b',
    );
    repoOutsiderC = FakeTransactionRepository(
      backend: backend,
      activeUserId: 'outsider-c',
    );

    providerBuyerA = TransactionProvider(repoBuyerA);
    providerSellerB = TransactionProvider(repoSellerB);
    providerOutsiderC = TransactionProvider(repoOutsiderC);
  });

  tearDown(() {
    providerBuyerA.dispose();
    providerSellerB.dispose();
    providerOutsiderC.dispose();
  });

  group('T13 — Checkout & Simulasi Payment Gateway', () {
    test('Simulasi Konfirmasi Bayar mengubah status ke escrow_held dan mengunci hewan reserved',
        () async {
      final tx = await providerBuyerA.checkout(
        petId: samplePet.id,
        paymentMethod: 'QRIS',
      );

      expect(tx, isNotNull);
      expect(tx!.status, TransactionStatus.escrowHeld);
      expect(tx.paymentMethod, 'QRIS');
      expect(tx.amount, 1500000);
      expect(backend.petsById[samplePet.id]!.status, 'reserved');
      expect(backend.walletByUserId['seller-b'], 0);

      // Pembeli lain tidak bisa membeli hewan yang sudah terkunci reserved.
      final duplicate = await providerOutsiderC.checkout(
        petId: samplePet.id,
        paymentMethod: 'VA',
      );
      expect(duplicate, isNull);
      expect(providerOutsiderC.errorMessage, contains('tidak tersedia'));
    });

    test('penjual tidak dapat membeli hewan miliknya sendiri', () async {
      final tx = await providerSellerB.checkout(
        petId: samplePet.id,
        paymentMethod: 'VA',
      );
      expect(tx, isNull);
      expect(providerSellerB.errorMessage, contains('milik Anda sendiri'));
    });
  });

  group('T14 — Alur Delivered, Konfirmasi Diterima & Pencairan Wallet Seller', () {
    test('Seller tandai delivered lalu Buyer konfirmasi Hewan Diterima -> completed & saldo cair',
        () async {
      final created = await providerBuyerA.checkout(
        petId: samplePet.id,
        paymentMethod: 'VA',
      );
      expect(created, isNotNull);

      // Buyer tidak boleh menandai delivered (ditegakkan backend).
      final illegalDeliver = await providerBuyerA.markDelivered(created!.id);
      expect(illegalDeliver, isNull);
      expect(providerBuyerA.errorMessage, contains('Hanya penjual'));

      // Seller menandai delivered.
      final delivered = await providerSellerB.markDelivered(created.id);
      expect(delivered, isNotNull);
      expect(delivered!.status, TransactionStatus.delivered);
      expect(delivered.deliveredAt, isNotNull);
      expect(delivered.autoReleaseAt, isNotNull);

      // Seller tidak boleh menekan Hewan Diterima (ditegakkan backend).
      final illegalConfirm = await providerSellerB.confirmReceived(created.id);
      expect(illegalConfirm, isNull);
      expect(providerSellerB.errorMessage, contains('Hanya pembeli'));

      // Buyer konfirmasi Hewan Diterima -> completed + saldo Seller bertambah.
      final completed = await providerBuyerA.confirmReceived(created.id);
      expect(completed, isNotNull);
      expect(completed!.status, TransactionStatus.completed);
      expect(backend.petsById[samplePet.id]!.status, 'sold');
      expect(backend.walletByUserId['seller-b'], 1500000);

      // Anti double-credit: konfirmasi ulang harus ditolak.
      final secondConfirm = await providerBuyerA.confirmReceived(created.id);
      expect(secondConfirm, isNull);
      expect(backend.walletByUserId['seller-b'], 1500000);
    });
  });

  group('T15 — Ajukan Komplain (Disputed & Pembekuan Dana)', () {
    test('validasi alasan komplain menolak input kosong atau kurang dari 10 karakter',
        () async {
      final created = await providerBuyerA.checkout(
        petId: samplePet.id,
        paymentMethod: 'E-Wallet',
      );
      await providerSellerB.markDelivered(created!.id);

      final emptyReason = await providerBuyerA.submitComplaint(
        transactionId: created.id,
        reason: '   ',
      );
      expect(emptyReason, isNull);
      expect(providerBuyerA.errorMessage, contains('tidak boleh kosong'));

      final shortReason = await providerBuyerA.submitComplaint(
        transactionId: created.id,
        reason: 'sakit',
      );
      expect(shortReason, isNull);
      expect(providerBuyerA.errorMessage, contains('minimal 10 karakter'));
    });

    test('Buyer mengajukan komplain saat delivered -> status disputed dan saldo Seller tetap 0',
        () async {
      final created = await providerBuyerA.checkout(
        petId: samplePet.id,
        paymentMethod: 'QRIS',
      );
      await providerSellerB.markDelivered(created!.id);

      final disputed = await providerBuyerA.submitComplaint(
        transactionId: created.id,
        reason: 'Hewan yang diterima tidak sesuai foto dan tampak lemas.',
      );

      expect(disputed, isNotNull);
      expect(disputed!.status, TransactionStatus.disputed);
      expect(
        disputed.complaintReason,
        'Hewan yang diterima tidak sesuai foto dan tampak lemas.',
      );
      expect(backend.walletByUserId['seller-b'], 0);
    });
  });

  group('T16 — Auto-Selesai 2 x 24 Jam & RLS + Offline', () {
    test('melewati auto_release_at -> loadTransactions otomatis completed dan cairkan saldo',
        () async {
      final created = await providerBuyerA.checkout(
        petId: samplePet.id,
        paymentMethod: 'VA',
      );
      await providerSellerB.markDelivered(created!.id);

      // Simulasi ubah auto_release_at ke waktu lampau di Supabase (skenario uji T16).
      backend.overrideAutoReleaseAt(
        created.id,
        DateTime.now().subtract(const Duration(minutes: 5)),
      );

      final loaded = await providerSellerB.loadTransactions(
        checkAutoRelease: true,
      );

      expect(loaded, isTrue);
      expect(providerSellerB.lastAutoReleasedCount, 1);
      final updated = providerSellerB.findById(created.id);
      expect(updated?.status, TransactionStatus.completed);
      expect(backend.petsById[samplePet.id]!.status, 'sold');
      expect(backend.walletByUserId['seller-b'], 1500000);
    });

    test('Akun C tidak melihat transaksi A & B, dan offline tidak crash',
        () async {
      await providerBuyerA.checkout(
        petId: samplePet.id,
        paymentMethod: 'VA',
      );

      await providerOutsiderC.loadTransactions();
      expect(providerOutsiderC.transactions, isEmpty);

      repoBuyerA.simulateOffline = true;
      final offlineLoad = await providerBuyerA.loadTransactions();
      expect(offlineLoad, isFalse);
      expect(providerBuyerA.errorMessage, contains('koneksi internet'));
    });
  });

  group('T13–T16 — Widget Tests CheckoutScreen & TransactionDetailScreen', () {
    testWidgets('CheckoutScreen memproses Simulasi Konfirmasi Bayar ke Detail Pesanan',
        (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<TransactionProvider>.value(
          value: providerBuyerA,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CheckoutScreen(pet: samplePet),
          ),
        ),
      );

      expect(find.text('Checkout Rekber'), findsOneWidget);
      expect(find.text('Milo British Shorthair'), findsOneWidget);
      expect(find.text('Simulasi Konfirmasi Bayar'), findsOneWidget);

      await tester.ensureVisible(find.text('QRIS (Simulasi)'));
      await tester.tap(find.text('QRIS (Simulasi)'));
      await tester.pump();

      await tester.ensureVisible(find.text('Simulasi Konfirmasi Bayar'));
      await tester.tap(find.text('Simulasi Konfirmasi Bayar'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Pesanan Rekber'), findsOneWidget);
      expect(find.text('Dana Ditahan Rekber'), findsOneWidget);
    });

    testWidgets(
        'TransactionDetailScreen menampilkan countdown 2 x 24 jam serta tombol Hewan Diterima & Ajukan Komplain',
        (tester) async {
      final created = await providerBuyerA.checkout(
        petId: samplePet.id,
        paymentMethod: 'VA',
      );
      final delivered = await providerSellerB.markDelivered(created!.id);

      await tester.pumpWidget(
        ChangeNotifierProvider<TransactionProvider>.value(
          value: providerBuyerA,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: TransactionDetailScreen(
              transactionId: delivered!.id,
              initialTransaction: delivered,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Auto-Selesai Rekber Dalam'), findsOneWidget);
      expect(find.text('Hewan Diterima'), findsOneWidget);
      expect(find.text('Ajukan Komplain'), findsOneWidget);
    });
  });
}
