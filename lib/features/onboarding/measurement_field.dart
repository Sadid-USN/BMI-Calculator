import 'package:bmi_calculate/core/theme/field_style.dart';
import 'package:bmi_calculate/core/l10n/local_digits.dart';
import 'package:bmi_calculate/core/theme/roadmap_theme.dart';
import 'package:material_ui/material_ui.dart';

class MeasurementField extends StatelessWidget {
  const MeasurementField({
    super.key,
    required this.label,
    required this.unit,
    required this.icon,
    required this.initialValue,
    required this.onChanged,
    required this.validator,
    this.integer = false,
  });

  final String label, unit, initialValue;
  final IconData icon;
  final ValueChanged<String> onChanged;
  final FormFieldValidator<String> validator;
  final bool integer;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark ? RoadmapTheme.blue : const Color(0xff365fa6);
    final muted = dark ? const Color(0xffbccbe0) : const Color(0xff52627a);
    final caption = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: accent, size: 23),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        final stacked =
            box.maxWidth < 260 ||
            MediaQuery.textScalerOf(context).scale(17) > 21;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (stacked)
              Padding(
                padding: const EdgeInsets.only(left: 12, bottom: 8),
                child: caption,
              ),
            Semantics(
              label: '$label, $unit',
              child: TextFormField(
                initialValue: initialValue,
                validator: validator,
                onChanged: onChanged,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                textAlign: TextAlign.end,
                textAlignVertical: TextAlignVertical.center,
                inputFormatters: const [LocalDigits()],
                keyboardType: TextInputType.numberWithOptions(
                  decimal: !integer,
                ),
                textInputAction: integer
                    ? TextInputAction.done
                    : TextInputAction.next,
                cursorColor: accent,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w600,
                ),
                decoration: fieldStyle(
                  context,
                  prefixIcon: stacked
                      ? null
                      : Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: 18,
                            end: 8,
                          ),
                          child: caption,
                        ),
                  suffixIcon: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 8,
                      end: 20,
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        unit,
                        style: TextStyle(fontSize: 16, color: muted),
                      ),
                    ),
                  ),
                  hintText: '—',
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
