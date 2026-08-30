enum PaymentMethod { efectivo, tarjeta, mixto, otro }

extension PaymentMethodX on PaymentMethod {
  String get value => name;

  static PaymentMethod fromValue(String value) {
    return PaymentMethod.values.firstWhere((e) => e.name == value);
  }
}

class SaleItem {
  final String id;
  final String saleId;
  final String productId;
  final String productName; // copia al momento de la venta (histórico)
  final double quantity;
  final double unitPrice; // precio al momento de la venta
  final double subtotal;

  const SaleItem({
    required this.id,
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sale_id': saleId,
      'product_id': productId,
      'product_name': productName,
      'quantity': quantity,
      'unit_price': unitPrice,
      'subtotal': subtotal,
    };
  }

  factory SaleItem.fromMap(Map<String, dynamic> map) {
    return SaleItem(
      id: map['id'] as String,
      saleId: map['sale_id'] as String,
      productId: map['product_id'] as String,
      productName: map['product_name'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      unitPrice: (map['unit_price'] as num).toDouble(),
      subtotal: (map['subtotal'] as num).toDouble(),
    );
  }
}

class Sale {
  final String id;
  final double total;
  final double cashAmount; // monto pagado en efectivo (para mixto)
  final double cardAmount; // monto pagado con tarjeta (para mixto)
  final PaymentMethod paymentMethod;
  final bool cancelled;
  final DateTime createdAt;

  const Sale({
    required this.id,
    required this.total,
    this.cashAmount = 0,
    this.cardAmount = 0,
    required this.paymentMethod,
    this.cancelled = false,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'total': total,
      'cash_amount': cashAmount,
      'card_amount': cardAmount,
      'payment_method': paymentMethod.value,
      'cancelled': cancelled ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Sale.fromMap(Map<String, dynamic> map) {
    return Sale(
      id: map['id'] as String,
      total: (map['total'] as num).toDouble(),
      cashAmount: (map['cash_amount'] as num).toDouble(),
      cardAmount: (map['card_amount'] as num).toDouble(),
      paymentMethod: PaymentMethodX.fromValue(map['payment_method'] as String),
      cancelled: (map['cancelled'] as int) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
