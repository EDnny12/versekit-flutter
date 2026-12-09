import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:versekit/features/research/data/data_sources/research_data_sources.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('native SQLite retains a scoped recovery across reopening', (
    tester,
  ) async {
    final file = path.join(
      await getDatabasesPath(),
      'synthetic-recovery-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    var source = await LocalDataSource.openAt(file, databaseFactory);
    try {
      final profile = (await source.signIn('synthetic-native-a'))['id'] as int;
      final operation = (await source.beginFinding(profile))!;
      expect(
        await source.prepareFindingPhoto(operation, profile, 7, '{}'),
        isTrue,
      );
      await source.db.close();
      source = await LocalDataSource.openAt(file, databaseFactory);
      expect(await source.pendingFindingPhoto(), operation);
      await source.finishFindingPhoto(operation, Uint8List.fromList([1, 2, 3]));
      final next = (await source.beginFinding(profile))!;
      expect(await source.restoreFindingPhoto(next, profile, 8), isNull);
      expect(await source.restoreFindingPhoto(next, profile, 7), [1, 2, 3]);
      await source.signOut();
      final second = (await source.signIn('synthetic-native-b'))['id'] as int;
      expect(await source.recoveredFindingSnapshot(second), isNull);
    } finally {
      await source.db.close();
      await databaseFactory.deleteDatabase(file);
    }
  });
}
