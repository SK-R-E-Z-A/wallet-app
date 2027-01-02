import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/data/database/app_database.dart';

/// Reloads a screen whenever the database changes. Tabs stay alive in the
/// background, so without this they would keep showing old numbers.
mixin ReloadOnChange<T extends StatefulWidget> on State<T> {
  AppDatabase get watchedDatabase;

  Future<void> reload();

  late final AppDatabase _database;

  @override
  void initState() {
    super.initState();
    _database = watchedDatabase;
    _database.revision.addListener(reload);
  }

  @override
  void dispose() {
    _database.revision.removeListener(reload);
    super.dispose();
  }
}
