import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../db/database_helper.dart';
import '../models/inventory_movement.dart';

class InventoryRepository {
  final _uuid = const Uuid();

  /// Registra un movimiento de inventario y actualiza el stock del producto
  /// de forma atómica (todo o nada) dentro de una transacción SQLite.
  ///
  /// [type] entrada/ajuste positivo -> suma stock.
  /// salida -> resta stock (lanza excepción si el stock quedaría negativo).
  /// venta -> se usa internamente desde SaleRepository, no debería llamarse
  /// directo salvo casos especiales (ej. devoluciones).
  Future<InventoryMovement> registerMovement({
    required String productId,
    required MovementType type,
    required double quantity,
    String? note,
    Transaction? existingTxn,
  }) async {
    Future<InventoryMovement> run(Transaction txn) async {
      final productRows = await txn.query(
        'products',
        where: 'id = ?',
        whereArgs: [productId],
      );
      if (productRows.isEmpty) {
        throw Exception('Producto no encontrado: $productId');
      }
      final currentStock = (productRows.first['stock'] as num).toDouble();

      double newStock;
      switch (type) {
        case MovementType.entrada:
        case MovementType.ajuste:
          newStock = currentStock + quantity;
          break;
        case MovementType.salida:
        case MovementType.venta:
          newStock = currentStock - quantity;
          if (newStock < 0) {
            throw Exception(
              'Stock insuficiente: disponible $currentStock, solicitado $quantity',
            );
          }
          break;
      }

      await txn.update(
        'products',
        {
          'stock': newStock,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [productId],
      );

      final movement = InventoryMovement(
        id: _uuid.v4(),
        productId: productId,
        type: type,
        quantity: quantity,
        resultingStock: newStock,
        note: note,
        createdAt: DateTime.now(),
      );
      await txn.insert('inventory_movements', movement.toMap());
      return movement;
    }

    if (existingTxn != null) {
      return run(existingTxn);
    }
    final db = await DatabaseHelper.instance.database;
    return db.transaction(run);
  }

  Future<List<InventoryMovement>> getMovementsForProduct(
    String productId,
  ) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'inventory_movements',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC',
    );
    return rows.map(InventoryMovement.fromMap).toList();
  }

  Future<List<InventoryMovement>> getMovementsBetween(
    DateTime start,
    DateTime end,
  ) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'inventory_movements',
      where: 'created_at >= ? AND created_at <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'created_at DESC',
    );
    return rows.map(InventoryMovement.fromMap).toList();
  }
}
