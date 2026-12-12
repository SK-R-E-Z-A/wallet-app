import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/domain/models/category.dart';

class CategoryRepository {
  final AppDatabase database;

  CategoryRepository(this.database);

  Future<List<Category>> getAll() async {
    final rows = await database.query('categories', orderBy: 'sort_order ASC, name ASC');
    return rows.map(database.categoryFromRow).toList();
  }

  Future<List<Category>> getByType(String type) async {
    final rows = await database.query(
      'categories',
      where: 'type = ?',
      whereArgs: [type],
      orderBy: 'sort_order ASC, name ASC',
    );
    return rows.map(database.categoryFromRow).toList();
  }

  Future<int> create({
    required String name,
    required String type,
    required String iconName,
    required String colorHex,
    int sortOrder = 0,
  }) async {
    final category = Category(
      id: 0,
      name: name,
      type: type,
      iconName: iconName,
      colorHex: colorHex,
      sortOrder: sortOrder,
      createdAt: DateTime.now(),
    );
    return await database.insert('categories', category.toRow());
  }

  Future<void> update(Category category) async {
    await database.update(
      'categories',
      category.toRow(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<void> delete(int id) async {
    await database.delete(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
