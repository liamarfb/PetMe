import 'package:flutter_test/flutter_test.dart';
import 'package:petme_uas/features/catalog/data/dummy_catalog_repository.dart';
import 'package:petme_uas/features/catalog/data/wishlist_repository.dart';
import 'package:petme_uas/main.dart';

import 'auth_test.dart';
import 'profile_test.dart';

void main() {
  testWidgets(
      'Mode Guest menampilkan Katalog Beranda dan tab Masuk membuka LoginScreen',
      (WidgetTester tester) async {
    final fakeAuth = FakeAuthRepository();
    final fakeProfile = FakeProfileRepository();
    addTearDown(fakeAuth.dispose);

    await tester.pumpWidget(
      PetMeApp(
        authRepository: fakeAuth,
        profileRepository: fakeProfile,
        catalogRepository: DummyCatalogRepository(),
        wishlistRepository: DummyWishlistRepository(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    // Navigasi utama tampil dengan 4 tab.
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Favorit'), findsOneWidget);
    expect(find.text('Hewan Saya'), findsOneWidget);
    expect(find.text('Masuk'), findsWidgets);

    // Pindah ke tab Masuk -> tampil LoginScreen.
    await tester.tap(find.text('Masuk').last);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Masuk ke PetMe'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
  });
}
