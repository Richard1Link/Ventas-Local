class Product {
  final String id;
  final String name;
  final String? barcode;
  final String category;
  final double price; // precio de venta
  final double cost; // costo de compra
  final double stock; // existencia actual
  final String unit; // ej: "pza", "kg", "caja"
  final double minStock; // umbral para alerta de stock bajo
  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Product({
    required this.id,
    required this.name,
    this.barcode,
    required this.category,
    required this.price,
    required this.cost,
    required this.stock,
    required this.unit,
    this.minStock = 0,
    this.active = true,
    required this.createdAt,
    required this.updatedAt,
  });

  Product copyWith({
    String? name,
    String? barcode,
    String? category,
    double? price,
    double? cost,
    double? stock,
    String? unit,
    double? minStock,
    bool? active,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      category: category ?? this.category,
      price: price ?? this.price,
      cost: cost ?? this.cost,
      stock: stock ?? this.stock,
      unit: unit ?? this.unit,
      minStock: minStock ?? this.minStock,
      active: active ?? this.active,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  bool get lowStock => stock <= minStock;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'barcode': barcode,
      'category': category,
      'price': price,
      'cost': cost,
      'stock': stock,
      'unit': unit,
      'min_stock': minStock,
      'active': active ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String,
      name: map['name'] as String,
      barcode: map['barcode'] as String?,
      category: map['category'] as String,
      price: (map['price'] as num).toDouble(),
      cost: (map['cost'] as num).toDouble(),
      stock: (map['stock'] as num).toDouble(),
      unit: map['unit'] as String,
      minStock: (map['min_stock'] as num).toDouble(),
      active: (map['active'] as int) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
