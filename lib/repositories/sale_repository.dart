import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../db/database_helper.dart';
import '../models/inventory_movement.dart';
import '../models/sale.dart';
import 'inventory_repository.dart';

class CartLine {
  final String productId;
  final String productName;
  final double quantity;
  final double unitPrice;

  const CartLine({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
  });

  double get subtotal => quantity * unitPrice;
}

class SaleRepository {
  final _uuid = const Uuid();
  final _inventoryRepo = InventoryRepository();

  /// Crea la venta, sus items y descuenta el stock de cada producto,
  /// todo dentro de una sola transacción: si algo falla (ej. stock
  /// insuficiente de un producto), no se guarda nada.
  Future<Sale> checkout({
    required List<CartLine> lines,
    required PaymentMethod paymentMethod,
    double cashAmount = 0,
    double cardAmount = 0,
  }) async {
    if (lines.isEmpty) {
      throw Exception('El carrito está vacío');
    }

    final db = await DatabaseHelper.instance.database;
    final total = lines.fold<double>(0, (sum, l) => sum + l.subtotal);
    final saleId = _uuid.v4();
    final now = DateTime.now();

    final sale = Sale(
      id: saleId,
      total: total,
      cashAmount: paymentMethod == PaymentMethod.mixto ? cashAmount : 0,
      cardAmount: paymentMethod == PaymentMethod.mixto ? cardAmount : 0,
      paymentMethod: paymentMethod,
      createdAt: now,
    );

    await db.transaction((txn) async {
      await txn.insert('sales', sale.toMap());

      for (final line in lines) {
        final itemId = _uuid.v4();
        await txn.insert('sale_items', {
          'id': itemId,
          'sale_id': saleId,
          'product_id': line.productId,
          'product_name': line.productName,
          'quantity': line.quantity,
          'unit_price': line.unitPrice,
          'subtotal': line.subtotal,
        });

        // Descuenta stock; lanza excepción y revierte la transacción
        // completa si no hay suficiente inventario.
        await _inventoryRepo.registerMovement(
          productId: line.productId,
          type: MovementType.venta,
          quantity: line.quantity,
          note: 'Venta $saleId',
          existingTxn: txn,
        );
      }
    });

    return sale;
  }

  Future<void> cancel(String saleId) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'sales',
      {'cancelled': 1},
      where: 'id = ?',
      whereArgs: [saleId],
    );
    // Nota: la reversión de stock para una venta cancelada se maneja
    // aparte (fase de cierre/devoluciones), para no revertir stock
    // silenciosamente sin que el usuario lo confirme.
  }

  Future<List<Sale>> getSalesBetween(DateTime start, DateTime end) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'sales',
      where: 'created_at >= ? AND created_at <= ? AND cancelled = 0',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'created_at DESC',
    );
    return rows.map(Sale.fromMap).toList();
  }

  Future<List<Map<String, dynamic>>> getItemsForSale(String saleId) async {
    final db = await DatabaseHelper.instance.database;
    return db.query('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
  }
}
