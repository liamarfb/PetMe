import 'package:flutter_test/flutter_test.dart';
import 'package:petme_uas/main.dart';

import 'auth_test.dart';

void main() {
  testWidgets('Menampilkan LoginScreen saat pengguna belum login',
      (WidgetTester tester) async {
    final fakeRepository = FakeAuthRepository();
    addTearDown(fakeRepository.dispose);

    await tester.pumpWidget(PetMeApp(authRepository: fakeRepository));

    expect(find.text('Masuk ke PetMe'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
  });
}
