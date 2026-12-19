import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as mui;
import 'package:provider/provider.dart';

import 'package:petme_uas/core/theme/app_theme.dart';

import 'package:petme_uas/features/adoption/data/models/adoption_request_model.dart';
import 'package:petme_uas/features/adoption/data/services/adoption_service.dart';
import 'package:petme_uas/features/adoption/presentation/providers/adoption_provider.dart';
import 'package:petme_uas/features/adoption/presentation/screens/outgoing_requests_screen.dart';
import 'package:petme_uas/features/transaction/data/models/pet_transaction.dart';
import 'package:petme_uas/features/transaction/data/transaction_repository.dart';
import 'package:petme_uas/features/transaction/presentation/providers/transaction_provider.dart';
import 'package:petme_uas/features/transaction/presentation/screens/checkout_screen.dart';

class FakeAdoptionRepository implements BaseAdoptionRepository {
  FakeAdoptionRepository({
    this.currentUserId = 'buyer-1',
    List<AdoptionRequest>? initialRequests,
    this.loadError,
    this.submitError,
    this.approveError,
    this.rejectError,
  }) : _requests = List<AdoptionRequest>.from(initialRequests ?? const []);

  @override
  String? currentUserId;

  final List<AdoptionRequest> _requests;
  Object? loadError;
  Object? submitError;
  Object? approveError;
  Object? rejectError;

  @override
  Future<bool> hasExistingRequest({
    required String petId,
    required String adopterId,
  }) async {
    return _requests.any(
      (r) =>
          r.petId == petId &&
          r.adopterId == adopterId &&
          (r.status == 'pending' || r.status == 'approved'),
    );
  }

  @override
  Future<void> submitRequest({
    required String petId,
    required String adopterId,
    required String ownerId,
    required String experience,
    required String housingCondition,
    required String costCommitment,
  }) async {
    if (submitError != null) throw submitError!;
    final duplicated = await hasExistingRequest(
      petId: petId,
      adopterId: adopterId,
    );
    if (duplicated) {
      throw StateError('Kamu sudah memiliki pengajuan aktif untuk hewan ini.');
    }
    _requests.insert(
      0,
      AdoptionRequest(
        id: 'req-${_requests.length + 1}',
        petId: petId,
        adopterId: adopterId,
        ownerId: ownerId,
        questionnaire: {
          'experience': experience,
          'housing_condition': housingCondition,
          'cost_commitment': costCommitment,
        },
        status: 'pending',
        createdAt: DateTime.now(),
        petName: 'Mochi',
        petPrice: 0,
        petStatus: 'available',
      ),
    );
  }

  @override
  Future<List<AdoptionRequest>> fetchIncomingRequests(String ownerId) async {
    if (loadError != null) throw loadError!;
    return _requests.where((r) => r.ownerId == ownerId).toList();
  }

  @override
  Future<List<AdoptionRequest>> fetchOutgoingRequests(String adopterId) async {
    if (loadError != null) throw loadError!;
    return _requests.where((r) => r.adopterId == adopterId).toList();
  }

  @override
  Future<bool> approveRequest({
    required String requestId,
    required String petId,
    required num adoptionFee,
  }) async {
    if (approveError != null) throw approveError!;
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx != -1) {
      _requests[idx] = _requests[idx].copyWith(status: 'approved');
    }
    return adoptionFee > 0;
  }

  @override
  Future<void> rejectRequest(String requestId) async {
    if (rejectError != null) throw rejectError!;
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx != -1) {
      _requests[idx] = _requests[idx].copyWith(status: 'rejected');
    }
  }
}

class FakeTransactionRepository implements BaseTransactionRepository {
  FakeTransactionRepository({
    this.currentUserId = 'buyer-1',
    List<PetTransaction>? initialTransactions,
  }) : _transactions = List<PetTransaction>.from(initialTransactions ?? const []);

  @override
  String? currentUserId;

  final List<PetTransaction> _transactions;

  @override
  Future<List<PetTransaction>> fetchMyTransactions() async {
    return List<PetTransaction>.from(_transactions);
  }

  @override
  Future<PetTransaction> fetchTransactionById(String transactionId) async {
    return _transactions.firstWhere((t) => t.id == transactionId);
  }

  @override
  Future<PetTransaction> createEscrowTransaction({
    required String petId,
    required String paymentMethod,
    String? adoptionRequestId,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<PetTransaction> markDelivered(String transactionId) async {
    throw UnimplementedError();
  }

  @override
  Future<PetTransaction> confirmReceived(String transactionId) async {
    throw UnimplementedError();
  }

  @override
  Future<PetTransaction> submitComplaint({
    required String transactionId,
    required String reason,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<int> releaseExpiredTransactions() async => 0;
}

void main() {
  group('AdoptionProvider (T10 & T11)', () {
    test('submitRequest succeeds and prevents duplicate submission', () async {
      final repo = FakeAdoptionRepository(currentUserId: 'buyer-1');
      final provider = AdoptionProvider(repo);

      final firstOk = await provider.submitRequest(
        petId: 'pet-1',
        ownerId: 'owner-1',
        experience: '2 tahun',
        housingCondition: 'Rumah berpagar',
        costCommitment: 'Siap',
      );
      expect(firstOk, isTrue);
      expect(provider.errorMessage, isNull);

      final secondOk = await provider.submitRequest(
        petId: 'pet-1',
        ownerId: 'owner-1',
        experience: '2 tahun',
        housingCondition: 'Rumah berpagar',
        costCommitment: 'Siap',
      );
      expect(secondOk, isFalse);
      expect(
        provider.errorMessage,
        'Kamu sudah memiliki pengajuan aktif untuk hewan ini.',
      );
    });

    test('rejects submit and load when user is not logged in', () async {
      final repo = FakeAdoptionRepository(currentUserId: null);
      final provider = AdoptionProvider(repo);

      final submitOk = await provider.submitRequest(
        petId: 'pet-1',
        ownerId: 'owner-1',
        experience: '2 tahun',
        housingCondition: 'Rumah',
        costCommitment: 'Siap',
      );
      expect(submitOk, isFalse);
      expect(provider.errorMessage, 'Silakan login terlebih dahulu.');

      final loadOk = await provider.loadOutgoingRequests();
      expect(loadOk, isFalse);
      expect(provider.outgoingRequests, isEmpty);
    });

    test('loads incoming requests for owner and approves/rejects them',
        () async {
      final repo = FakeAdoptionRepository(
        currentUserId: 'owner-1',
        initialRequests: [
          AdoptionRequest(
            id: 'req-1',
            petId: 'pet-1',
            adopterId: 'buyer-1',
            ownerId: 'owner-1',
            questionnaire: const {'experience': 'Ada'},
            status: 'pending',
            createdAt: DateTime(2026, 12, 1),
          ),
          AdoptionRequest(
            id: 'req-2',
            petId: 'pet-1',
            adopterId: 'buyer-2',
            ownerId: 'owner-1',
            questionnaire: const {'experience': 'Ada'},
            status: 'pending',
            createdAt: DateTime(2026, 12, 2),
          ),
        ],
      );
      final provider = AdoptionProvider(repo);

      final loaded = await provider.loadIncomingRequests(petId: 'pet-1');
      expect(loaded, isTrue);
      expect(provider.incomingRequests.length, 2);

      final approveRes = await provider.approveRequest(
        requestId: 'req-1',
        petId: 'pet-1',
        adoptionFee: 150000,
      );
      expect(approveRes.success, isTrue);
      expect(approveRes.needsEscrow, isTrue);
      expect(provider.incomingRequests.first.status, 'approved');

      final rejectOk = await provider.rejectRequest('req-2');
      expect(rejectOk, isTrue);
      expect(provider.incomingRequests.last.status, 'rejected');
    });

    test('handles database failure cleanly', () async {
      final repo = FakeAdoptionRepository(
        currentUserId: 'buyer-1',
        loadError: Exception('DB timeout'),
      );
      final provider = AdoptionProvider(repo);

      final ok = await provider.loadOutgoingRequests();
      expect(ok, isFalse);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, contains('DB timeout'));
    });
  });

  group('OutgoingRequestsScreen (T11)', () {
    testWidgets(
        'shows payment button only for approved paid adoption without existing transaction',
        (tester) async {
      final adoptionRepo = FakeAdoptionRepository(
        currentUserId: 'buyer-1',
        initialRequests: [
          AdoptionRequest(
            id: 'req-paid-approved',
            petId: 'pet-paid',
            adopterId: 'buyer-1',
            ownerId: 'owner-1',
            questionnaire: const {},
            status: 'approved',
            createdAt: DateTime(2026, 12, 10),
            petName: 'Mochi Berbiaya',
            petPrice: 250000,
            petStatus: 'available',
          ),
          AdoptionRequest(
            id: 'req-paid-with-tx',
            petId: 'pet-paid-2',
            adopterId: 'buyer-1',
            ownerId: 'owner-2',
            questionnaire: const {},
            status: 'approved',
            createdAt: DateTime(2026, 12, 11),
            petName: 'Bobo Sudah Bayar',
            petPrice: 300000,
            petStatus: 'reserved',
          ),
        ],
      );

      final txRepo = FakeTransactionRepository(
        currentUserId: 'buyer-1',
        initialTransactions: [
          PetTransaction(
            id: 'tx-1',
            petId: 'pet-paid-2',
            buyerId: 'buyer-1',
            sellerId: 'owner-2',
            adoptionRequestId: 'req-paid-with-tx',
            amount: 300000,
            paymentMethod: 'qris',
            status: TransactionStatus.escrowHeld,
            createdAt: DateTime(2026, 12, 11),
            updatedAt: DateTime(2026, 12, 11),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => AdoptionProvider(adoptionRepo),
            ),
            ChangeNotifierProvider(
              create: (_) => TransactionProvider(txRepo),
            ),
          ],
          child: const MaterialApp(
            home: OutgoingRequestsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mochi Berbiaya'), findsOneWidget);
      expect(
        find.byKey(const Key('outgoing_pay_button_req-paid-approved')),
        findsOneWidget,
      );

      expect(find.text('Bobo Sudah Bayar'), findsOneWidget);
      expect(
        find.byKey(const Key('outgoing_pay_button_req-paid-with-tx')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('outgoing_view_tx_button_req-paid-with-tx')),
        findsOneWidget,
      );
    });

    testWidgets(
        'hides payment button for pending/rejected, isolates active buyer, and navigates to CheckoutScreen',
        (tester) async {
      final adoptionRepo = FakeAdoptionRepository(
        currentUserId: 'buyer-1',
        initialRequests: [
          AdoptionRequest(
            id: 'req-pending',
            petId: 'pet-1',
            adopterId: 'buyer-1',
            ownerId: 'owner-1',
            questionnaire: const {},
            status: 'pending',
            createdAt: DateTime(2026, 12, 10),
            petName: 'Luna Pending',
            petPrice: 200000,
            petStatus: 'available',
          ),
          AdoptionRequest(
            id: 'req-rejected',
            petId: 'pet-2',
            adopterId: 'buyer-1',
            ownerId: 'owner-1',
            questionnaire: const {},
            status: 'rejected',
            createdAt: DateTime(2026, 12, 11),
            petName: 'Koko Rejected',
            petPrice: 200000,
            petStatus: 'available',
          ),
          AdoptionRequest(
            id: 'req-other-buyer',
            petId: 'pet-3',
            adopterId: 'buyer-other',
            ownerId: 'owner-1',
            questionnaire: const {},
            status: 'approved',
            createdAt: DateTime(2026, 12, 12),
            petName: 'Milik Buyer Lain',
            petPrice: 200000,
            petStatus: 'available',
          ),
          AdoptionRequest(
            id: 'req-ready-pay',
            petId: 'pet-4',
            adopterId: 'buyer-1',
            ownerId: 'owner-1',
            questionnaire: const {},
            status: 'approved',
            createdAt: DateTime(2026, 12, 13),
            petName: 'Ciko Siap Bayar',
            petPrice: 350000,
            petStatus: 'available',
          ),
        ],
      );

      final txRepo = FakeTransactionRepository(currentUserId: 'buyer-1');

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => AdoptionProvider(adoptionRepo),
            ),
            ChangeNotifierProvider(
              create: (_) => TransactionProvider(txRepo),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: const [
              DefaultMaterialLocalizations.delegate,
              DefaultWidgetsLocalizations.delegate,
              mui.DefaultMaterialLocalizations.delegate,
            ],
            builder: (context, child) => mui.Theme(
              data: AppTheme.lightTheme,
              child: child ?? const SizedBox.shrink(),
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: ListTile(
                  key: const Key('profile_outgoing_requests_tile'),
                  title: const Text('Pengajuan Adopsi Saya'),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const OutgoingRequestsScreen(),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Pengajuan Adopsi Saya'), findsOneWidget);
      await tester.tap(find.byKey(const Key('profile_outgoing_requests_tile')));
      await tester.pumpAndSettle();

      expect(find.byType(OutgoingRequestsScreen), findsOneWidget);
      expect(find.text('Luna Pending'), findsOneWidget);
      expect(find.text('Koko Rejected'), findsOneWidget);
      expect(find.text('Milik Buyer Lain'), findsNothing);
      expect(find.byKey(const Key('outgoing_pay_button_req-pending')), findsNothing);
      expect(find.byKey(const Key('outgoing_pay_button_req-rejected')), findsNothing);
      expect(find.byKey(const Key('outgoing_pay_button_req-ready-pay')), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('outgoing_pay_button_req-ready-pay')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('outgoing_pay_button_req-ready-pay')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CheckoutScreen), findsOneWidget);
    });
  });
}
