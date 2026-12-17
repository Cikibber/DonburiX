import 'package:flutter/material.dart';

import '../../../../core/theme.dart';
import '../../domain/bowl_validation.dart';

/// Portion stepper. The number stays typable, so validation still applies.
class PortionField extends StatefulWidget {
  const PortionField({
    super.key,
    required this.initialText,
    required this.enabled,
    required this.onChanged,
  });

  final String initialText;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  State<PortionField> createState() => _PortionFieldState();
}

class _PortionFieldState extends State<PortionField> {
  static const _min = 1;
  static const _max = 10;

  late final _text = TextEditingController(text: widget.initialText);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FormField<String>(
    initialValue: widget.initialText,
    validator: (_) => BowlValidation.quantity(_text.text),
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.md,
              vertical: Space.sm,
            ),
            child: Row(children: _controls(context, field)),
          ),
        ),
        if (field.hasError)
          Padding(
            padding: const EdgeInsets.only(top: Space.sm),
            child: Text(
              field.errorText!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    ),
  );

  List<Widget> _controls(BuildContext context, FormFieldState<String> field) {
    void change(String value) {
      field.didChange(value);
      widget.onChanged(value);
    }

    final value = int.tryParse(_text.text.trim());
    void step(int delta) {
      final next = '${((value ?? 0) + delta).clamp(_min, _max)}';
      _text.text = next;
      change(next);
    }

    final canDecrease = widget.enabled && value != null && value > _min;
    final canIncrease = widget.enabled && (value == null || value < _max);
    return [
      Expanded(
        child: Text(
          'Jumlah porsi',
          style: Theme.of(context).textTheme.labelMedium,
        ),
      ),
      IconButton(
        key: const Key('quantity-decrease'),
        tooltip: 'Kurangi porsi',
        style: squareIconStyle,
        onPressed: canDecrease ? () => step(-1) : null,
        icon: const Icon(Icons.remove),
      ),
      SizedBox(
        width: 56,
        child: Semantics(
          label: 'Jumlah porsi',
          child: TextFormField(
            key: const Key('quantity-input'),
            controller: _text,
            enabled: widget.enabled,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: ticketStyle,
            decoration: const InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 14),
            ),
            onChanged: change,
          ),
        ),
      ),
      IconButton(
        key: const Key('quantity-increase'),
        tooltip: 'Tambah porsi',
        style: squareIconStyle,
        onPressed: canIncrease ? () => step(1) : null,
        icon: const Icon(Icons.add),
      ),
    ];
  }
}
