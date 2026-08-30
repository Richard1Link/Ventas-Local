class CashClosing {
  final String id;
  final DateTime openedAt;
  final DateTime? closedAt;
  final double openingCash; // fondo de caja inicial
  final double totalSales;
  final double totalCash; // ventas en efectivo
  final double totalCard; // ventas con tarjeta
  final double expectedCash; // openingCash + totalCash
  final double? countedCash; // efectivo contado físicamente al cerrar
  final double? difference; // countedCash - expectedCash
  final String? notes;
  final bool closed;

  const CashClosing({
    required this.id,
    required this.openedAt,
    this.closedAt,
    required this.openingCash,
    this.totalSales = 0,
    this.totalCash = 0,
    this.totalCard = 0,
    required this.expectedCash,
    this.countedCash,
    this.difference,
    this.notes,
    this.closed = false,
  });

  CashClosing copyWith({
    DateTime? closedAt,
    double? totalSales,
    double? totalCash,
    double? totalCard,
    double? expectedCash,
    double? countedCash,
    double? difference,
    String? notes,
    bool? closed,
  }) {
    return CashClosing(
      id: id,
      openedAt: openedAt,
      closedAt: closedAt ?? this.closedAt,
      openingCash: openingCash,
      totalSales: totalSales ?? this.totalSales,
      totalCash: totalCash ?? this.totalCash,
      totalCard: totalCard ?? this.totalCard,
      expectedCash: expectedCash ?? this.expectedCash,
      countedCash: countedCash ?? this.countedCash,
      difference: difference ?? this.difference,
      notes: notes ?? this.notes,
      closed: closed ?? this.closed,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'opened_at': openedAt.toIso8601String(),
      'closed_at': closedAt?.toIso8601String(),
      'opening_cash': openingCash,
      'total_sales': totalSales,
      'total_cash': totalCash,
      'total_card': totalCard,
      'expected_cash': expectedCash,
      'counted_cash': countedCash,
      'difference': difference,
      'notes': notes,
      'closed': closed ? 1 : 0,
    };
  }

  factory CashClosing.fromMap(Map<String, dynamic> map) {
    return CashClosing(
      id: map['id'] as String,
      openedAt: DateTime.parse(map['opened_at'] as String),
      closedAt: map['closed_at'] != null
          ? DateTime.parse(map['closed_at'] as String)
          : null,
      openingCash: (map['opening_cash'] as num).toDouble(),
      totalSales: (map['total_sales'] as num).toDouble(),
      totalCash: (map['total_cash'] as num).toDouble(),
      totalCard: (map['total_card'] as num).toDouble(),
      expectedCash: (map['expected_cash'] as num).toDouble(),
      countedCash: map['counted_cash'] != null
          ? (map['counted_cash'] as num).toDouble()
          : null,
      difference: map['difference'] != null
          ? (map['difference'] as num).toDouble()
          : null,
      notes: map['notes'] as String?,
      closed: (map['closed'] as int) == 1,
    );
  }
}
