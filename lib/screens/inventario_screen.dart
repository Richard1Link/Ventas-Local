import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/inventory_movement.dart';
import '../models/product.dart';
import '../repositories/inventory_repository.dart';
import '../repositories/product_repository.dart';

final _currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');

class InventarioScreen extends StatefulWidget {
  const InventarioScreen({super.key});

  @override
  State<InventarioScreen> createState() => _InventarioScreenState();
}

class _InventarioScreenState extends State<InventarioScreen> {
  final _productRepo = ProductRepository();
  final _inventoryRepo = InventoryRepository();

  List<Product> _products = [];
  bool _loading = true;
  bool _onlyLowStock = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final products = _onlyLowStock
        ? await _productRepo.getLowStock()
        : await _productRepo.getAll();
    setState(() {
      _products = products;
      _loading = false;
    });
  }

  Future<void> _openProductForm({Product? product}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ProductFormSheet(product: product),
    );
    if (saved == true) _load();
  }

  Future<void> _openStockAdjust(Product product) async {
    final adjusted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _StockAdjustSheet(product: product),
    );
    if (adjusted == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventario'),
        actions: [
          IconButton(
            tooltip: 'Solo stock bajo',
            icon: Icon(
              _onlyLowStock ? Icons.warning : Icons.warning_amber_outlined,
              color: _onlyLowStock ? Colors.orange : null,
            ),
            onPressed: () {
              setState(() => _onlyLowStock = !_onlyLowStock);
              _load();
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
              ? const Center(child: Text('Sin productos'))
              : ListView.builder(
                  itemCount: _products.length,
                  itemBuilder: (context, i) {
                    final p = _products[i];
                    return ListTile(
                      leading: p.lowStock
                          ? const Icon(Icons.warning, color: Colors.orange)
                          : const Icon(Icons.inventory_2_outlined),
                      title: Text(p.name),
                      subtitle: Text(
                        '${_currency.format(p.price)} · ${p.category}',
                      ),
                      trailing: Text(
                        '${p.stock} ${p.unit}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: p.lowStock ? Colors.orange : null,
                        ),
                      ),
                      onTap: () => _openProductForm(product: p),
                      onLongPress: () => _openStockAdjust(p),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductForm(),
        icon: const Icon(Icons.add),
        label: const Text('Producto'),
      ),
    );
  }
}

class _ProductFormSheet extends StatefulWidget {
  final Product? product;
  const _ProductFormSheet({this.product});

  @override
  State<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<_ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _repo = ProductRepository();

  late final _nameCtrl = TextEditingController(text: widget.product?.name);
  late final _barcodeCtrl =
      TextEditingController(text: widget.product?.barcode);
  late final _categoryCtrl =
      TextEditingController(text: widget.product?.category);
  late final _priceCtrl =
      TextEditingController(text: widget.product?.price.toString());
  late final _costCtrl =
      TextEditingController(text: widget.product?.cost.toString());
  late final _stockCtrl =
      TextEditingController(text: widget.product?.stock.toString() ?? '0');
  late final _unitCtrl =
      TextEditingController(text: widget.product?.unit ?? 'pza');
  late final _minStockCtrl = TextEditingController(
    text: widget.product?.minStock.toString() ?? '0',
  );

  bool _saving = false;

  bool get _isEditing => widget.product != null;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (_isEditing) {
        await _repo.update(widget.product!.copyWith(
          name: _nameCtrl.text.trim(),
          barcode: _barcodeCtrl.text.trim().isEmpty
              ? null
              : _barcodeCtrl.text.trim(),
          category: _categoryCtrl.text.trim(),
          price: double.parse(_priceCtrl.text),
          cost: double.parse(_costCtrl.text),
          unit: _unitCtrl.text.trim(),
          minStock: double.parse(_minStockCtrl.text),
        ));
        // La existencia (stock) se cambia solo vía ajustes de inventario,
        // no desde este formulario, para mantener el historial de
        // movimientos consistente.
      } else {
        await _repo.create(
          name: _nameCtrl.text.trim(),
          barcode: _barcodeCtrl.text.trim().isEmpty
              ? null
              : _barcodeCtrl.text.trim(),
          category: _categoryCtrl.text.trim(),
          price: double.parse(_priceCtrl.text),
          cost: double.parse(_costCtrl.text),
          stock: double.parse(_stockCtrl.text),
          unit: _unitCtrl.text.trim(),
          minStock: double.parse(_minStockCtrl.text),
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _requiredValidator(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Requerido' : null;

  String? _numberValidator(String? v) {
    if (v == null || v.trim().isEmpty) return 'Requerido';
    if (double.tryParse(v) == null) return 'Número inválido';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing ? 'Editar producto' : 'Nuevo producto',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: _requiredValidator,
              ),
              TextFormField(
                controller: _categoryCtrl,
                decoration: const InputDecoration(labelText: 'Categoría'),
                validator: _requiredValidator,
              ),
              TextFormField(
                controller: _barcodeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Código de barras (opcional)',
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Precio venta'),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      validator: _numberValidator,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _costCtrl,
                      decoration: const InputDecoration(labelText: 'Costo'),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      validator: _numberValidator,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _unitCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Unidad (pza, kg)'),
                      validator: _requiredValidator,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _minStockCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Stock mínimo'),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      validator: _numberValidator,
                    ),
                  ),
                ],
              ),
              if (!_isEditing)
                TextFormField(
                  controller: _stockCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Existencia inicial'),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: _numberValidator,
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Guardar'),
              ),
              if (_isEditing)
                TextButton.icon(
                  onPressed: () async {
                    await ProductRepository().deactivate(widget.product!.id);
                    if (context.mounted) Navigator.pop(context, true);
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Dar de baja producto'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StockAdjustSheet extends StatefulWidget {
  final Product product;
  const _StockAdjustSheet({required this.product});

  @override
  State<_StockAdjustSheet> createState() => _StockAdjustSheetState();
}

class _StockAdjustSheetState extends State<_StockAdjustSheet> {
  final _repo = InventoryRepository();
  final _qtyCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  MovementType _type = MovementType.entrada;
  bool _saving = false;

  Future<void> _submit() async {
    final qty = double.tryParse(_qtyCtrl.text);
    if (qty == null || qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cantidad inválida')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await _repo.registerMovement(
        productId: widget.product.id,
        type: _type,
        quantity: qty,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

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
            'Ajustar stock: ${widget.product.name}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text('Existencia actual: ${widget.product.stock} ${widget.product.unit}'),
          const SizedBox(height: 12),
          SegmentedButton<MovementType>(
            segments: const [
              ButtonSegment(
                value: MovementType.entrada,
                label: Text('Entrada'),
                icon: Icon(Icons.add_box_outlined),
              ),
              ButtonSegment(
                value: MovementType.salida,
                label: Text('Salida'),
                icon: Icon(Icons.indeterminate_check_box_outlined),
              ),
              ButtonSegment(
                value: MovementType.ajuste,
                label: Text('Ajuste'),
                icon: Icon(Icons.tune),
              ),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _qtyCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Cantidad'),
          ),
          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(labelText: 'Nota (opcional)'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Aplicar'),
          ),
        ],
      ),
    );
  }
}
