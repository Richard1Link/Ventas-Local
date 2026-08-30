enum MovementType { entrada, salida, ajuste, venta }

extension MovementTypeX on MovementType {
  String get value => name;

  static MovementType fromValue(String value) {
    return MovementType.values.firstWhere((e) => e.name == value);
  }
}

class InventoryMovement {
  final String id;
  final String productId;
  final MovementType type;
  final double quantity; // siempre positivo; el signo lo determina el tipo
  final double resultingStock; // stock del producto después del movimiento
  final String? note;
  final DateTime createdAt;

  const InventoryMovement({
    required this.id,
    required this.productId,
    required this.type,
    required this.quantity,
    required this.resultingStock,
    this.note,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'product_id': productId,
      'type': type.value,
      'quantity': quantity,
      'resulting_stock': resultingStock,
      'note': note,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory InventoryMovement.fromMap(Map<String, dynamic> map) {
    return InventoryMovement(
      id: map['id'] as String,
      productId: map['product_id'] as String,
      type: MovementTypeX.fromValue(map['type'] as String),
      quantity: (map['quantity'] as num).toDouble(),
      resultingStock: (map['resulting_stock'] as num).toDouble(),
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
