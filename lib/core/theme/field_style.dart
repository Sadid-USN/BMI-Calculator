import 'package:material_ui/material_ui.dart';

import 'roadmap_theme.dart';

InputDecoration fieldStyle(
  BuildContext context, {
  String? hintText,
  String? suffixText,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  final accent = dark ? RoadmapTheme.blue : RoadmapTheme.action;
  final muted = dark ? const Color(0xffbccbe0) : const Color(0xff52627a);
  final error = dark ? const Color(0xffffb3b8) : const Color(0xffa52035);
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(24),
    borderSide: BorderSide(color: dark ? Colors.white12 : Colors.black12),
  );
  return InputDecoration(
    filled: true,
    fillColor: dark ? RoadmapTheme.input : const Color(0xfffcfdff),
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 19),
    prefixIcon: prefixIcon,
    prefixIconColor: accent,
    suffixIcon: suffixIcon,
    suffixText: suffixText,
    suffixStyle: TextStyle(color: muted),
    hintText: hintText,
    hintStyle: TextStyle(color: muted, fontWeight: FontWeight.w400),
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: BorderSide(color: accent, width: 1.6),
    ),
    errorBorder: border.copyWith(borderSide: BorderSide(color: error)),
    focusedErrorBorder: border.copyWith(
      borderSide: BorderSide(color: error, width: 1.6),
    ),
    errorStyle: TextStyle(color: error, fontSize: 13),
    errorMaxLines: 3,
  );
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {super.key, required this.child});
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 12, bottom: 7),
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
          ),
        ),
      ),
      Semantics(label: label, child: child),
    ],
  );
}
