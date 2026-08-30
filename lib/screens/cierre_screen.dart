import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/cash_closing.dart';
import '../repositories/cash_closing_repository.dart';

final _currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
final _dateFmt = DateFormat('dd/MM/yyyy HH:mm');

class CierreScreen extends StatefulWidget {
  const CierreScreen({super.key});

  @override
  State<CierreScreen> createState() => _CierreScreenState();
}

class _CierreScreenState extends State<CierreScreen> {
  final _repo = CashClosingRepository();
  CashClosing? _open;
  List<CashClosing> _history = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final open = await _repo.getOpenDay();
    final preview = open != null ? await _repo.previewCurrentDay(open) : null;
    final history = await _repo.getHistory();
    setState(() {
      _open = preview;
      _history = history;
      _loading = false;
    });
  }

  Future<void> _openDay() async {
    final amount = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _OpeningCashSheet(),
    );
    if (amount == null) return;
    try {
      await _repo.openDay(openingCash: amount);
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _closeDay() async {
    final open = _open;
    if (open == null) return;
    final result = await showModalBottomSheet<_ClosingInput>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ClosingSheet(open: open),
    );
    if (result == null) return;

    final closed = await _repo.closeDay(
      closingId: open.id,
      countedCash: result.countedCash,
      notes: result.notes,
    );
    _load();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => _ClosingSummaryDialog(closing: closed),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cierre del día')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_open == null) ...[
                    const Text('No hay ningún turno/día abierto.'),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _openDay,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Abrir día'),
                    ),
                  ] else ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Turno abierto desde ${_dateFmt.format(_open!.openedAt)}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const Divider(height: 24),
                            _row('Fondo de caja inicial', _open!.openingCash),
                            _row('Ventas en efectivo', _open!.totalCash),
                            _row('Ventas con tarjeta', _open!.totalCard),
                            _row('Total vendido', _open!.totalSales,
                                bold: true),
                            const Divider(height: 24),
                            _row('Efectivo esperado en caja',
                                _open!.expectedCash,
                                bold: true),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _closeDay,
                      icon: const Icon(Icons.stop_circle_outlined),
                      label: const Text('Cerrar día'),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text('Historial de cierres',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (_history.isEmpty) const Text('Aún no hay cierres.'),
                  for (final c in _history)
                    Card(
                      child: ListTile(
                        title: Text(_dateFmt.format(c.closedAt ?? c.openedAt)),
                        subtitle: Text(
                          'Ventas: ${_currency.format(c.totalSales)} · '
                          'Diferencia: ${_currency.format(c.difference ?? 0)}',
                        ),
                        trailing: Icon(
                          (c.difference ?? 0).abs() < 0.01
                              ? Icons.check_circle_outline
                              : Icons.error_outline,
                          color: (c.difference ?? 0).abs() < 0.01
                              ? Colors.green
                              : Colors.orange,
                        ),
                        onTap: () => showDialog(
                          context: context,
                          builder: (_) => _ClosingSummaryDialog(closing: c),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _row(String label, double value, {bool bold = false}) {
    final style = bold
        ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(_currency.format(value), style: style),
        ],
      ),
    );
  }
}

class _OpeningCashSheet extends StatefulWidget {
  const _OpeningCashSheet();

  @override
  State<_OpeningCashSheet> createState() => _OpeningCashSheetState();
}

class _OpeningCashSheetState extends State<_OpeningCashSheet> {
  final _ctrl = TextEditingController(text: '0');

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
          Text('Abrir día', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration:
                const InputDecoration(labelText: 'Fondo de caja inicial'),
            autofocus: true,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              final amount = double.tryParse(_ctrl.text) ?? 0;
              Navigator.pop(context, amount);
            },
            child: const Text('Abrir'),
          ),
        ],
      ),
    );
  }
}

class _ClosingInput {
  final double countedCash;
  final String? notes;
  _ClosingInput(this.countedCash, this.notes);
}

class _ClosingSheet extends StatefulWidget {
  final CashClosing open;
  const _ClosingSheet({required this.open});

  @override
  State<_ClosingSheet> createState() => _ClosingSheetState();
}

class _ClosingSheetState extends State<_ClosingSheet> {
  final _countedCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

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
          Text('Cerrar día', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Efectivo esperado: ${_currency.format(widget.open.expectedCash)}',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _countedCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Efectivo contado en caja',
            ),
            autofocus: true,
          ),
          TextField(
            controller: _notesCtrl,
            decoration: const InputDecoration(labelText: 'Notas (opcional)'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              final counted = double.tryParse(_countedCtrl.text);
              if (counted == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Monto inválido')),
                );
                return;
              }
              Navigator.pop(
                context,
                _ClosingInput(
                  counted,
                  _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
                ),
              );
            },
            child: const Text('Confirmar cierre'),
          ),
        ],
      ),
    );
  }
}

class _ClosingSummaryDialog extends StatelessWidget {
  final CashClosing closing;
  const _ClosingSummaryDialog({required this.closing});

  @override
  Widget build(BuildContext context) {
    final diff = closing.difference ?? 0;
    final ok = diff.abs() < 0.01;
    return AlertDialog(
      title: const Text('Resumen del cierre'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Total vendido: ${_currency.format(closing.totalSales)}'),
          Text('Efectivo: ${_currency.format(closing.totalCash)}'),
          Text('Tarjeta: ${_currency.format(closing.totalCard)}'),
          const Divider(),
          Text('Efectivo esperado: ${_currency.format(closing.expectedCash)}'),
          Text('Efectivo contado: ${_currency.format(closing.countedCash ?? 0)}'),
          const SizedBox(height: 8),
          Text(
            ok
                ? 'Caja cuadrada ✓'
                : 'Diferencia: ${_currency.format(diff)} '
                    '(${diff > 0 ? 'sobrante' : 'faltante'})',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: ok ? Colors.green : Colors.red,
            ),
          ),
          if (closing.notes != null && closing.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Notas: ${closing.notes}'),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}
