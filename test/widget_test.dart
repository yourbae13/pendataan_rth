import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pendataan_rth/data/survey_model.dart';
import 'package:pendataan_rth/pages/splash_page.dart';

void main() {
  test('SurveyItem konversi SQLite bolak-balik', () {
    const item = SurveyItem(
      userId: 'u1',
      id: 'a1',
      judul: 'Taman Lansia - Trembesi',
      isi: 'Batang miring, perlu penopang.',
      kondisi: KondisiTanaman.rawanTumbang,
      tanggal: '2026-12-10',
      dirty: true,
    );
    final back = SurveyItem.fromSqlite(item.toSqlite());
    expect(back.kondisi, KondisiTanaman.rawanTumbang);
    expect(back.dirty, isTrue);
    expect(item.toSupabase()['kondisi'], 'rawan_tumbang');
    expect(item.toSupabase().containsKey('dirty'), isFalse);
  });

  testWidgets('Splash menampilkan pesan error kredensial', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SplashPage(errorMessage: 'kredensial kosong')),
    );
    expect(find.text('Pendataan RTH'), findsOneWidget);
    expect(find.text('kredensial kosong'), findsOneWidget);
  });
}
