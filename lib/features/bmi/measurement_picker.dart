import 'package:bmi_calculate/core/theme/field_style.dart';
import 'package:bmi_calculate/core/l10n/local_digits.dart';
import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import 'calculator_cubit.dart';

class MeasurementPicker extends HookWidget {
  const MeasurementPicker({
    super.key,
    required this.field,
    required this.snapshot,
  });
  final Measurement field;
  final CalculatorState snapshot;

  @override
  Widget build(BuildContext context) {
    final imperial = snapshot.imperial;
    final factor = field.factor(imperial);
    final unit = context.tr(field.unit(imperial));
    final first = (field.minSI / factor * 10).ceil();
    final last = (field.maxSI / factor * 10).floor();
    final initial = (field.read(snapshot.profile) ?? field.initialSI) / factor;
    final start = (initial * 10).round().clamp(first, last) - first;
    final wheel = useMemoized(
      () => FixedExtentScrollController(initialItem: start),
    );
    useEffect(() => wheel.dispose, [wheel]);
    final input = useTextEditingController(
      text: snapshot.text(field) ?? field.format((start + first) / 10),
    );
    final focus = useFocusNode();
    final typing = useListenable(focus).hasFocus;
    final key = useMemoized(GlobalKey<FormState>.new);
    void save() {
      if (key.currentState!.validate())
        Navigator.pop(context, input.text.trim());
    }

    final colors = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        22,
        0,
        22,
        MediaQuery.viewInsetsOf(context).bottom + 28,
      ),
      child: Form(
        key: key,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr(field.label),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                TextButton(
                  onPressed: AppHaptics.press(save),
                  child: Text(
                    context.tr('Готово'),
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              focusNode: focus,
              controller: input,
              textAlign: TextAlign.center,
              inputFormatters: const [LocalDigits()],
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => save(),
              onTap: () {
                input.selection = TextSelection(
                  baseOffset: 0,
                  extentOffset: input.text.length,
                );
              },
              validator: (raw) =>
                  context.errorText(field.validate(raw, imperial)),
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 24),
              decoration: fieldStyle(
                context,
                prefixIcon: const Icon(Icons.keyboard_alt_outlined),
                suffixText: unit,
              ),
            ),
            if (!typing) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 220,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    ListWheelScrollView.useDelegate(
                      controller: wheel,
                      itemExtent: 48,
                      physics: const FixedExtentScrollPhysics(),
                      diameterRatio: 1.6,
                      overAndUnderCenterOpacity: .46,
                      onSelectedItemChanged: (index) {
                        input.text = field.format((index + first) / 10);
                      },
                      childDelegate: ListWheelChildBuilderDelegate(
                        childCount: last - first + 1,
                        builder: (_, index) => Center(
                          child: Text(
                            '${field.format((index + first) / 10)} $unit',
                            style: const TextStyle(fontSize: 20),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
