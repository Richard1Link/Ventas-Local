import 'package:uuid/uuid.dart';

import '../db/database_helper.dart';
import '../models/product.dart';

class ProductRepository {
  final _uuid = const Uuid();

  Future<Product> create({
    required String name,
    String? barcode,
    required String category,
    required double price,
    required double cost,
    required double stock,
    required String unit,
    double minStock = 0,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final now = DateTime.now();
    final product = Product(
      id: _uuid.v4(),
      name: name,
      barcode: barcode,
      category: category,
      price: price,
      cost: cost,
      stock: stock,
      unit: unit,
      minStock: minStock,
      createdAt: now,
      updatedAt: now,
    );
    await db.insert('products', product.toMap());
    return product;
  }

  Future<void> update(Product product) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'products',
      product.copyWith(updatedAt: DateTime.now()).toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  /// Baja lógica (no se borra: podría estar referenciado en ventas históricas)
  Future<void> deactivate(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'products',
      {'active': 0, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Product?> getById(String id) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('products', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
  }

  Future<Product?> getByBarcode(String barcode) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'products',
      where: 'barcode = ? AND active = 1',
      whereArgs: [barcode],
    );
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
  }

  Future<List<Product>> getAll({bool onlyActive = true}) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'products',
      where: onlyActive ? 'active = 1' : null,
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<List<Product>> search(String query) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'products',
      where: 'active = 1 AND (name LIKE ? OR barcode LIKE ?)',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<List<Product>> getLowStock() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'products',
      where: 'active = 1 AND stock <= min_stock',
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(Product.fromMap).toList();
  }
}
