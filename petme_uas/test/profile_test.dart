import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:petme_uas/core/constants/indonesia_regions.dart';
import 'package:petme_uas/core/utils/currency_formatter.dart';
import 'package:petme_uas/features/auth/data/models/user_profile.dart';
import 'package:petme_uas/features/auth/data/profile_repository.dart';
import 'package:petme_uas/features/auth/presentation/providers/profile_provider.dart';

class FakeProfileRepository implements BaseProfileRepository {
  FakeProfileRepository({UserProfile? initialProfile})
      : _storedProfile = initialProfile ??
            const UserProfile(
              id: 'user-1',
              fullName: 'Liam Arta Febrio',
              phone: '081234567890',
              province: 'Bali',
              city: 'Kota Denpasar',
              bankName: 'BCA',
              bankAccountNumber: '1234567890',
              bankAccountName: 'Liam Arta Febrio',
              walletBalance: 250000,
            );

  UserProfile _storedProfile;
  bool simulateOffline = false;
  int fetchCalls = 0;
  int updateCalls = 0;
  Map<String, dynamic>? lastSentPayload;

  @override
  Future<UserProfile> fetchProfile() async {
    fetchCalls++;
    if (simulateOffline) {
      throw const SocketException('Failed host lookup');
    }
    return _storedProfile;
  }

  @override
  Future<UserProfile> updateProfile(UserProfile profile) async {
    updateCalls++;
    if (simulateOffline) {
      throw const SocketException('Failed host lookup');
    }

    lastSentPayload = profile.toUpdatePayload();
    // Simulasi backend: hanya kolom payload yang berubah, wallet_balance tetap dari DB.
    _storedProfile = UserProfile(
      id: _storedProfile.id,
      fullName: lastSentPayload!['full_name'] as String,
      phone: lastSentPayload!['phone'] as String?,
      province: lastSentPayload!['province'] as String?,
      city: lastSentPayload!['city'] as String?,
      bankName: lastSentPayload!['bank_name'] as String?,
      bankAccountNumber: lastSentPayload!['bank_account_number'] as String?,
      bankAccountName: lastSentPayload!['bank_account_name'] as String?,
      walletBalance: _storedProfile.walletBalance,
    );
    return _storedProfile;
  }
}

void main() {
  group('CurrencyFormatter', () {
    test('memformat nominal ke format Rupiah dengan pemisah ribuan', () {
      expect(CurrencyFormatter.formatRupiah(0), 'Rp 0');
      expect(CurrencyFormatter.formatRupiah(500), 'Rp 500');
      expect(CurrencyFormatter.formatRupiah(150000), 'Rp 150.000');
      expect(CurrencyFormatter.formatRupiah(1250000.0), 'Rp 1.250.000');
      expect(CurrencyFormatter.formatRupiah(-75000), '-Rp 75.000');
    });
  });

  group('IndonesiaRegions', () {
    test('memuat provinsi Bali beserta daftar kota/kabupatennya', () {
      expect(IndonesiaRegions.provinces, contains('Bali'));
      final baliCities = IndonesiaRegions.citiesForProvince('Bali');
      expect(baliCities, containsAll(['Kota Denpasar', 'Kab. Badung', 'Kab. Buleleng']));
      expect(IndonesiaRegions.isValidCity('Bali', 'Kota Denpasar'), isTrue);
      expect(IndonesiaRegions.isValidCity('Bali', 'Kota Bandung'), isFalse);
    });
  });

  group('UserProfile security payload', () {
    test('toUpdatePayload tidak menyertakan wallet_balance maupun id', () {
      const profile = UserProfile(
        id: 'user-1',
        fullName: 'Liam Arta Febrio',
        phone: '081234567890',
        province: 'Bali',
        city: 'Kab. Buleleng',
        bankName: 'BRI',
        bankAccountNumber: '9876543210',
        bankAccountName: 'Liam Arta',
        walletBalance: 9999999,
      );

      final payload = profile.toUpdatePayload();
      expect(payload.containsKey('wallet_balance'), isFalse);
      expect(payload.containsKey('id'), isFalse);
      expect(payload['full_name'], 'Liam Arta Febrio');
      expect(payload['province'], 'Bali');
      expect(payload['city'], 'Kab. Buleleng');
    });
  });

  group('ProfileProvider', () {
    late FakeProfileRepository fakeRepository;
    late ProfileProvider profileProvider;

    setUp(() {
      fakeRepository = FakeProfileRepository();
      profileProvider = ProfileProvider(fakeRepository);
    });

    tearDown(() {
      profileProvider.dispose();
    });

    test('loadProfile berhasil memuat data profil dan saldo dompet', () async {
      final result = await profileProvider.loadProfile();

      expect(result, isTrue);
      expect(profileProvider.isLoading, isFalse);
      expect(profileProvider.errorMessage, isNull);
      expect(profileProvider.profile?.fullName, 'Liam Arta Febrio');
      expect(profileProvider.profile?.walletBalance, 250000);
      expect(fakeRepository.fetchCalls, 1);
    });

    test('loadProfile saat offline mengembalikan false tanpa crash', () async {
      fakeRepository.simulateOffline = true;

      final result = await profileProvider.loadProfile();

      expect(result, isFalse);
      expect(profileProvider.isLoading, isFalse);
      expect(profileProvider.profile, isNull);
      expect(profileProvider.errorMessage, contains('koneksi internet'));
    });

    test('validasi updateProfile gagal jika nama kosong atau input tidak valid',
        () async {
      await profileProvider.loadProfile();

      final emptyName = await profileProvider.updateProfile(
        fullName: '   ',
      );
      expect(emptyName, isFalse);
      expect(profileProvider.errorMessage, contains('Nama lengkap'));

      final invalidPhone = await profileProvider.updateProfile(
        fullName: 'Liam Arta',
        phone: 'abc12',
      );
      expect(invalidPhone, isFalse);
      expect(profileProvider.errorMessage, contains('Nomor HP'));

      final cityWithoutProvince = await profileProvider.updateProfile(
        fullName: 'Liam Arta',
        city: 'Kota Denpasar',
      );
      expect(cityWithoutProvince, isFalse);
      expect(profileProvider.errorMessage, contains('provinsi'));

      final mismatchedCity = await profileProvider.updateProfile(
        fullName: 'Liam Arta',
        province: 'Bali',
        city: 'Kota Bandung',
      );
      expect(mismatchedCity, isFalse);
      expect(profileProvider.errorMessage, contains('tidak sesuai'));

      expect(fakeRepository.updateCalls, 0);
    });

    test('updateProfile berhasil menyimpan perubahan dan mempertahankan walletBalance',
        () async {
      await profileProvider.loadProfile();

      final result = await profileProvider.updateProfile(
        fullName: 'Liam Arta Updated',
        phone: '081999888777',
        province: 'Bali',
        city: 'Kab. Buleleng',
        bankName: 'Mandiri',
        bankAccountNumber: '1122334455',
        bankAccountName: 'Liam Arta Updated',
      );

      expect(result, isTrue);
      expect(profileProvider.isSaving, isFalse);
      expect(profileProvider.errorMessage, isNull);
      expect(profileProvider.profile?.fullName, 'Liam Arta Updated');
      expect(profileProvider.profile?.phone, '081999888777');
      expect(profileProvider.profile?.province, 'Bali');
      expect(profileProvider.profile?.city, 'Kab. Buleleng');
      expect(profileProvider.profile?.bankName, 'Mandiri');
      expect(profileProvider.profile?.bankAccountNumber, '1122334455');
      expect(profileProvider.profile?.walletBalance, 250000);
      expect(fakeRepository.lastSentPayload?.containsKey('wallet_balance'), isFalse);
      expect(fakeRepository.updateCalls, 1);
    });

    test('updateProfile saat offline mengembalikan false dengan pesan ramah',
        () async {
      await profileProvider.loadProfile();
      fakeRepository.simulateOffline = true;

      final result = await profileProvider.updateProfile(
        fullName: 'Liam Offline',
      );

      expect(result, isFalse);
      expect(profileProvider.isSaving, isFalse);
      expect(profileProvider.errorMessage, contains('koneksi internet'));
    });
  });
}
