import 'package:flutter_test/flutter_test.dart';
import 'package:petme_uas/features/catalog/data/dummy_catalog_repository.dart';
import 'package:petme_uas/features/catalog/data/wishlist_repository.dart';
import 'package:petme_uas/main.dart';

import 'auth_test.dart';
import 'chat_test.dart';
import 'profile_test.dart';
import 'transaction_test.dart';

void main() {
  testWidgets(
      'Mode Guest menampilkan Katalog Beranda, 5 tab navigasi, dan tab Masuk membuka LoginScreen',
      (WidgetTester tester) async {
    final fakeAuth = FakeAuthRepository();
    final fakeProfile = FakeProfileRepository();
    final fakeChatBackend = FakeChatBackend();
    final fakeTxBackend = FakeTransactionBackend();
    addTearDown(() async {
      await fakeAuth.dispose();
      await fakeChatBackend.dispose();
    });

    await tester.pumpWidget(
      PetMeApp(
        authRepository: fakeAuth,
        profileRepository: fakeProfile,
        catalogRepository: DummyCatalogRepository(),
        wishlistRepository: DummyWishlistRepository(),
        chatRepository: FakeChatRepository(
          backend: fakeChatBackend,
          activeUserId: null,
        ),
        transactionRepository: FakeTransactionRepository(
          backend: fakeTxBackend,
          activeUserId: null,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    // Navigasi utama tampil dengan 5 tab.
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Favorit'), findsOneWidget);
    expect(find.text('Hewan Saya'), findsOneWidget);
    expect(find.text('Transaksi'), findsOneWidget);
    expect(find.text('Masuk'), findsWidgets);

    // Pindah ke tab Masuk -> tampil LoginScreen.
    await tester.tap(find.text('Masuk').last);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Masuk ke PetMe'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
  });
}
