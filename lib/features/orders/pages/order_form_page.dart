import 'package:flutter/material.dart';

import '../../../app/di.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/security/sanitizer.dart';
import '../../../core/security/validators.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/order.dart';
import '../../../data/repositories/order_repository.dart';
import '../../auth/session_x.dart';

/// Booking form for a service or purchase form for a product.
class OrderFormPage extends StatefulWidget {
  const OrderFormPage({
    super.key,
    required this.providerId,
    required this.kind,
    required this.itemId,
    required this.itemTitle,
    required this.unitPrice,
    this.maxQuantity,
  });

  final String providerId;
  final OrderKind kind;
  final String itemId;
  final String itemTitle;
  final double unitPrice;
  final int? maxQuantity;

  @override
  State<OrderFormPage> createState() => _OrderFormPageState();
}

class _OrderFormPageState extends State<OrderFormPage> {
  final _form = GlobalKey<FormState>();
  late final _address = TextEditingController(text: context.me.address.isNotEmpty ? context.me.address : context.me.city);
  late final _phone = TextEditingController(text: context.me.phone);
  final _note = TextEditingController();
  int _qty = 1;
  DateTime? _date;
  bool _saving = false;

  @override
  void dispose() {
    _address.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  bool get _isProduct => widget.kind == OrderKind.product;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, firstDate: now, lastDate: now.add(const Duration(days: 365)), initialDate: _date ?? now.add(const Duration(days: 1)));
    if (d != null) setState(() => _date = d);
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (!_isProduct && _date == null) {
      showSnack(context, 'errorPickDate', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await sl<OrderRepository>().place(
        Order(
          id: '',
          ownerId: context.me.id,
          providerId: widget.providerId,
          kind: widget.kind,
          itemId: widget.itemId,
          itemTitle: widget.itemTitle,
          quantity: _qty,
          total: widget.unitPrice * _qty,
          address: Sanitizer.text(_address.text, maxLength: 200),
          phone: Sanitizer.phone(_phone.text),
          note: Sanitizer.text(_note.text, maxLength: 500),
          scheduledFor: _date?.toUtc().toIso8601String(),
        ),
        actorId: context.me.id,
      );
      if (!mounted) return;
      showSnack(context, 'orderSent');
      Navigator.pop(context, true);
    } on AppException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(_isProduct ? 'buyProduct' : 'bookService'))),
      body: FormBody(
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Card(
              child: ListTile(
                leading: Icon(_isProduct ? Icons.shopping_bag_outlined : Icons.home_repair_service_outlined, color: theme.colorScheme.primary),
                title: Text(widget.itemTitle, style: theme.textTheme.titleMedium),
                subtitle: Text(Formatters.price(widget.unitPrice)),
              ),
            ),
            const SizedBox(height: 16),
            if (_isProduct)
              Row(children: [
                Text(context.tr('quantity'), style: theme.textTheme.titleMedium),
                const Spacer(),
                IconButton.outlined(onPressed: _qty > 1 ? () => setState(() => _qty--) : null, icon: const Icon(Icons.remove)),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('$_qty', style: theme.textTheme.titleLarge)),
                IconButton.outlined(
                  onPressed: _qty < (widget.maxQuantity ?? 99) ? () => setState(() => _qty++) : null,
                  icon: const Icon(Icons.add),
                ),
              ])
            else
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.event_outlined),
                label: Text(_date == null ? context.tr('pickDate') : Formatters.date(_date!.toIso8601String(), locale: context.langCode)),
              ),
            const SizedBox(height: 16),
            AppTextField(controller: _address, label: 'address', icon: Icons.location_on_outlined, maxLength: 200, validator: Validators.required),
            const SizedBox(height: 14),
            AppTextField(controller: _phone, label: 'phone', icon: Icons.phone_outlined, keyboardType: TextInputType.phone, maxLength: 16, validator: (v) => Validators.phone(v)),
            const SizedBox(height: 14),
            AppTextField(controller: _note, label: 'noteOptional', icon: Icons.notes, maxLines: 3, maxLength: 500),
            const SizedBox(height: 20),
            Row(children: [
              Text(context.tr('total'), style: theme.textTheme.titleMedium),
              const Spacer(),
              Text(Formatters.price(widget.unitPrice * _qty), style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.secondary)),
            ]),
            const SizedBox(height: 20),
            PrimaryButton(label: _isProduct ? 'placeOrder' : 'sendRequest', loading: _saving, onPressed: _submit),
          ]),
        ),
      ),
    );
  }
}
