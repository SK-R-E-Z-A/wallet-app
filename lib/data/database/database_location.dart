import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' show getDatabasesPath;

/// Where desktop builds keep the database: the user's app data folder.
///
/// Earlier versions used a folder relative to wherever the app was started.
Future<String> desktopDatabasePath() async => copyIntoAppData(
      oldPath: p.join(await getDatabasesPath(), 'wallet_app.db'),
      newPath: p.join((await getApplicationSupportDirectory()).path, 'wallet_app.db'),
    );

/// Copies an older database to [newPath] the first time, leaving the old file
/// in place. Never replaces a database that is already at [newPath].
Future<String> copyIntoAppData({required String oldPath, required String newPath}) async {
  final oldFile = File(oldPath);
  if (!await File(newPath).exists() && await oldFile.exists()) {
    await Directory(p.dirname(newPath)).create(recursive: true);
    // Rename at the end, so an interrupted copy is never used.
    final partial = await oldFile.copy('$newPath.partial');
    await partial.rename(newPath);
  }
  return newPath;
}
