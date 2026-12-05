import 'package:flutter_test/flutter_test.dart';
import 'package:ppd_app/main.dart';

void main() {
  testWidgets('Aplikasi PPD berhasil ditampilkan', (tester) async {
    await tester.pumpWidget(const PPDApp());

    expect(find.text('Aplikasi Jadwal Dinas PPD'), findsOneWidget);
    expect(find.text('Jadwal Kegiatan'), findsOneWidget);
    expect(find.text('Daftar Kegiatan'), findsOneWidget);
  });
}
