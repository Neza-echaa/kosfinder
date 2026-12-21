import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/about_screen.dart';

class _EmptyKosDataSource implements KosDataSource {
  @override
  Future<List<Map<String, dynamic>>> fetchPublicKosRows() async => const [];

  @override
  Future<Map<String, dynamic>?> fetchKosRowById(String id) async => null;
}

void main() {
  testWidgets(
    'AboutScreen menampilkan nama aplikasi dan identitas NIM - Nama dengan tepat',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: AboutScreen()),
      );

      expect(find.text('Tentang'), findsOneWidget);
      expect(find.text('KosFinder'), findsOneWidget);
      expect(find.text('Versi 1.0.0'), findsOneWidget);
      expect(find.text('2415051035 - Neza Aulia Safitri'), findsOneWidget);
    },
  );

  testWidgets(
    'Ikon Info di KosListScreen membuka AboutScreen',
    (tester) async {
      await tester.pumpWidget(
        MyApp(kosRepository: KosRepository(dataSource: _EmptyKosDataSource())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.info_outline));
      await tester.pumpAndSettle();

      expect(find.byType(AboutScreen), findsOneWidget);
      expect(find.text('2415051035 - Neza Aulia Safitri'), findsOneWidget);
    },
  );
}
