import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/product.dart';
import '../models/sale.dart';
import '../repositories/product_repository.dart';
import '../repositories/sale_repository.dart';

final _currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');

class VentaScreen extends StatefulWidget {
  const VentaScreen({super.key});

  @override
  State<VentaScreen> createState() => _VentaScreenState();
}

class _VentaScreenState extends State<VentaScreen> {
  final _productRepo = ProductRepository();
  final _saleRepo = SaleRepository();
  final _searchCtrl = TextEditingController();

  List<Product> _products = [];
  final Map<String, CartLine> _cart = {}; // productId -> CartLine
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts([String query = '']) async {
    setState(() => _loading = true);
    final products = query.isEmpty
        ? await _productRepo.getAll()
        : await _productRepo.search(query);
    setState(() {
      _products = products;
      _loading = false;
    });
  }

  void _addToCart(Product p) {
    if (p.stock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${p.name} no tiene stock disponible')),
      );
      return;
    }
    setState(() {
      final existing = _cart[p.id];
      final newQty = (existing?.quantity ?? 0) + 1;
      if (newQty > p.stock) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Solo hay ${p.stock} ${p.unit} de ${p.name}')),
        );
        return;
      }
      _cart[p.id] = CartLine(
        productId: p.id,
        productName: p.name,
        quantity: newQty,
        unitPrice: p.price,
      );
    });
  }

  void _decrementCartLine(String productId) {
    setState(() {
      final existing = _cart[productId];
      if (existing == null) return;
      if (existing.quantity <= 1) {
        _cart.remove(productId);
      } else {
        _cart[productId] = CartLine(
          productId: existing.productId,
          productName: existing.productName,
          quantity: existing.quantity - 1,
          unitPrice: existing.unitPrice,
        );
      }
    });
  }

  double get _cartTotal =>
      _cart.values.fold(0, (sum, l) => sum + l.subtotal);

  Future<void> _checkout() async {
    if (_cart.isEmpty) return;

    final result = await showModalBottomSheet<_CheckoutResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CheckoutSheet(total: _cartTotal),
    );
    if (result == null) return;

    try {
      await _saleRepo.checkout(
        lines: _cart.values.toList(),
        paymentMethod: result.method,
        cashAmount: result.cashAmount,
        cardAmount: result.cardAmount,
      );
      setState(() => _cart.clear());
      await _loadProducts(_searchCtrl.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Venta registrada')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cobrar: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ventas'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Buscar producto o código de barras',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: _loadProducts,
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
              ? const Center(child: Text('Sin productos'))
              : ListView.builder(
                  itemCount: _products.length,
                  itemBuilder: (context, i) {
                    final p = _products[i];
                    final inCart = _cart[p.id]?.quantity ?? 0;
                    return ListTile(
                      title: Text(p.name),
                      subtitle: Text(
                        '${_currency.format(p.price)} · stock: ${p.stock} ${p.unit}',
                      ),
                      trailing: inCart > 0
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: () => _decrementCartLine(p.id),
                                ),
                                Text('$inCart'),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: () => _addToCart(p),
                                ),
                              ],
                            )
                          : IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () => _addToCart(p),
                            ),
                      onTap: () => _addToCart(p),
                    );
                  },
                ),
      bottomNavigationBar: _cart.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton(
                  onPressed: _checkout,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    'Cobrar ${_currency.format(_cartTotal)} '
                    '(${_cart.length} producto${_cart.length == 1 ? '' : 's'})',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ),
    );
  }
}

class _CheckoutResult {
  final PaymentMethod method;
  final double cashAmount;
  final double cardAmount;

  _CheckoutResult(this.method, this.cashAmount, this.cardAmount);
}

class _CheckoutSheet extends StatefulWidget {
  final double total;
  const _CheckoutSheet({required this.total});

  @override
  State<_CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends State<_CheckoutSheet> {
  PaymentMethod _method = PaymentMethod.efectivo;
  final _cashCtrl = TextEditingController();
  final _cardCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Total a cobrar: ${_currency.format(widget.total)}',
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          SegmentedButton<PaymentMethod>(
            segments: const [
              ButtonSegment(
                value: PaymentMethod.efectivo,
                label: Text('Efectivo'),
                icon: Icon(Icons.payments_outlined),
              ),
              ButtonSegment(
                value: PaymentMethod.tarjeta,
                label: Text('Tarjeta'),
                icon: Icon(Icons.credit_card),
              ),
              ButtonSegment(
                value: PaymentMethod.mixto,
                label: Text('Mixto'),
                icon: Icon(Icons.call_split),
              ),
            ],
            selected: {_method},
            onSelectionChanged: (s) => setState(() => _method = s.first),
          ),
          if (_method == PaymentMethod.mixto) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _cashCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Monto en efectivo'),
            ),
            TextField(
              controller: _cardCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Monto con tarjeta'),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () {
              final cash = double.tryParse(_cashCtrl.text) ?? 0;
              final card = double.tryParse(_cardCtrl.text) ?? 0;
              if (_method == PaymentMethod.mixto &&
                  (cash + card - widget.total).abs() > 0.01) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Efectivo + tarjeta debe ser igual al total'),
                  ),
                );
                return;
              }
              Navigator.pop(
                context,
                _CheckoutResult(_method, cash, card),
              );
            },
            child: const Text('Confirmar cobro'),
          ),
        ],
      ),
    );
  }
}
