import 'package:flutter/services.dart';

/// Keep selection offsets intact while accepting localized numeric keyboards.
class LocalDigits extends TextInputFormatter {
  const LocalDigits();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) return newValue;
    final text = newValue.text.replaceAllMapped(
      RegExp('[٠-٩۰-۹०-९০-৯０-９٫，．]'),
      (match) {
        final code = match[0]!.codeUnitAt(0);
        for (final zero in [0x660, 0x6f0, 0x966, 0x9e6, 0xff10]) {
          if (code >= zero && code < zero + 10) return (code - zero).toString();
        }
        return '.';
      },
    );
    return newValue.copyWith(text: text);
  }
}
