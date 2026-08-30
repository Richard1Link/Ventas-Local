import 'package:uuid/uuid.dart';

import '../db/database_helper.dart';
import '../models/cash_closing.dart';
import '../models/sale.dart';

class CashClosingRepository {
  final _uuid = const Uuid();

  /// Abre un turno/día con un fondo de caja inicial. No permite abrir
  /// uno nuevo si ya hay uno abierto sin cerrar.
  Future<CashClosing> openDay({required double openingCash}) async {
    final db = await DatabaseHelper.instance.database;
    final existingOpen = await getOpenDay();
    if (existingOpen != null) {
      throw Exception('Ya hay un día abierto desde ${existingOpen.openedAt}');
    }

    final closing = CashClosing(
      id: _uuid.v4(),
      openedAt: DateTime.now(),
      openingCash: openingCash,
      expectedCash: openingCash,
    );
    await db.insert('cash_closings', closing.toMap());
    return closing;
  }

  Future<CashClosing?> getOpenDay() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'cash_closings',
      where: 'closed = 0',
      orderBy: 'opened_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CashClosing.fromMap(rows.first);
  }

  /// Calcula los totales del día abierto SIN cerrarlo (para mostrar
  /// en pantalla el avance del turno antes de que el usuario decida cerrar).
  Future<CashClosing> previewCurrentDay(CashClosing open) async {
    final db = await DatabaseHelper.instance.database;
    final saleRows = await db.query(
      'sales',
      where: 'created_at >= ? AND cancelled = 0',
      whereArgs: [open.openedAt.toIso8601String()],
    );
    final sales = saleRows.map(Sale.fromMap).toList();

    double totalCash = 0;
    double totalCard = 0;
    double totalSales = 0;
    for (final s in sales) {
      totalSales += s.total;
      switch (s.paymentMethod) {
        case PaymentMethod.efectivo:
          totalCash += s.total;
          break;
        case PaymentMethod.tarjeta:
          totalCard += s.total;
          break;
        case PaymentMethod.mixto:
          totalCash += s.cashAmount;
          totalCard += s.cardAmount;
          break;
        case PaymentMethod.otro:
          break;
      }
    }

    return open.copyWith(
      totalSales: totalSales,
      totalCash: totalCash,
      totalCard: totalCard,
      expectedCash: open.openingCash + totalCash,
    );
  }

  /// Calcula totales de ventas del día abierto (efectivo, tarjeta, total)
  /// a partir de la tabla sales, y cierra el turno registrando el
  /// efectivo contado físicamente por el usuario.
  Future<CashClosing> closeDay({
    required String closingId,
    required double countedCash,
    String? notes,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'cash_closings',
      where: 'id = ?',
      whereArgs: [closingId],
    );
    if (rows.isEmpty) {
      throw Exception('Cierre no encontrado: $closingId');
    }
    final open = CashClosing.fromMap(rows.first);

    final saleRows = await db.query(
      'sales',
      where: 'created_at >= ? AND cancelled = 0',
      whereArgs: [open.openedAt.toIso8601String()],
    );
    final sales = saleRows.map(Sale.fromMap).toList();

    double totalCash = 0;
    double totalCard = 0;
    double totalSales = 0;
    for (final s in sales) {
      totalSales += s.total;
      switch (s.paymentMethod) {
        case PaymentMethod.efectivo:
          totalCash += s.total;
          break;
        case PaymentMethod.tarjeta:
          totalCard += s.total;
          break;
        case PaymentMethod.mixto:
          totalCash += s.cashAmount;
          totalCard += s.cardAmount;
          break;
        case PaymentMethod.otro:
          break;
      }
    }

    final expectedCash = open.openingCash + totalCash;
    final difference = countedCash - expectedCash;

    final closed = open.copyWith(
      closedAt: DateTime.now(),
      totalSales: totalSales,
      totalCash: totalCash,
      totalCard: totalCard,
      expectedCash: expectedCash,
      countedCash: countedCash,
      difference: difference,
      notes: notes,
      closed: true,
    );

    await db.update(
      'cash_closings',
      closed.toMap(),
      where: 'id = ?',
      whereArgs: [closingId],
    );

    return closed;
  }

  Future<List<CashClosing>> getHistory({int limit = 30}) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'cash_closings',
      where: 'closed = 1',
      orderBy: 'closed_at DESC',
      limit: limit,
    );
    return rows.map(CashClosing.fromMap).toList();
  }
}
