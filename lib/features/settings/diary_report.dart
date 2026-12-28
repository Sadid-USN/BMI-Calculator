import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/l10n/strings.dart';
import '../../core/widgets/history_plot.dart';
import '../../core/widgets/journal_widgets.dart' show stamp;
import '../analytics/analytics_page.dart';
import '../dashboard/dashboard_cubit.dart';

// Flutter shapes text with the system fonts, including Arabic and Indic scripts.
// Rasterize at print resolution so the report is identical offline on all readers.
Future<Uint8List> diaryReport(
  DashboardState state,
  int days,
  String language,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(2.5);
  const width = 600.0;
  const ink = Color(0xff142540),
      muted = Color(0xff455d76),
      paper = Color(0xffeff3f9);
  const tints = [
    Color(0xff6453ae),
    Color(0xff287689),
    Color(0xffa75826),
    Color(0xff306ab4),
    Color(0xff14786f),
    Color(0xff86529a),
  ];
  final rtl = language == 'ar' || language == 'ur';
  final numbers = NumberFormat.decimalPattern(language)
    ..maximumFractionDigits = 2;
  String tr(String key, [List<Object?> args = const []]) =>
      translate(language, key, args);
  void label(
    String text,
    double x,
    double y,
    double size,
    double maxWidth, {
    Color color = ink,
    bool bold = false,
    bool end = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final scale = painter.width > maxWidth ? maxWidth / painter.width : 1.0;
    canvas.save();
    canvas.translate(
      (end != rtl) ? x + maxWidth - painter.width * scale : x,
      y,
    );
    canvas.scale(scale);
    painter.paint(canvas, Offset.zero);
    canvas.restore();
    painter.dispose();
  }

  canvas.drawColor(paper, BlendMode.src);
  canvas.drawRect(const Rect.fromLTWH(0, 0, width, 116), Paint()..color = ink);
  final start = DateTime(
    state.day.year,
    state.day.month,
    state.day.day - days + 1,
  );
  label(
    'BMI Calculator',
    26,
    18,
    13,
    548,
    color: const Color(0xffc2c6ff),
    bold: true,
  );
  label(tr('Аналитика'), 26, 40, 27, 548, color: Colors.white, bold: true);
  label(
    '${stamp(start)} — ${stamp(state.day)}',
    26,
    81,
    13,
    548,
    color: Colors.white,
  );
  for (final item in Series.values) {
    final rows = dailySeries(state, item, days);
    final i = item.index;
    final col = rtl ? 1 - i % 2 : i % 2;
    final x = 24.0 + col * 282;
    final y = 136.0 + (i ~/ 2) * 224;
    final accent = tints[i];
    final rect = Rect.fromLTWH(x, y, 270, 211);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(16)),
      Paint()..color = Colors.white,
    );
    label(tr(item.label), x + 14, y + 12, 15, 242, bold: true, color: accent);
    if (rows.isEmpty) {
      label(
        tr('За этот период записей нет.'),
        x + 14,
        y + 89,
        12,
        242,
        color: muted,
      );
      continue;
    }
    final unit = tr(item.unit);
    String value(double n) => '${numbers.format(n)} $unit'.trimRight();
    final avg = rows.fold<double>(0, (v, r) => v + r.amount) / rows.length;
    label(
      value(rows.last.amount),
      x + (rtl ? 112 : 14),
      y + 35,
      21,
      144,
      bold: true,
    );
    label(
      stamp(rows.last.time),
      x + (rtl ? 14 : 164),
      y + 42,
      10,
      92,
      color: muted,
      end: true,
    );
    canvas.save();
    canvas.translate(x + 12, y + 68);
    HistoryPlot(
      rows,
      accent,
      selected: rows.length - 1,
    ).paint(canvas, const Size(246, 65));
    canvas.restore();
    label(
      stamp(rows.first.time),
      x + 14,
      y + 135,
      9,
      110,
      color: muted,
      end: rtl,
    );
    if (rows.length > 1)
      label(
        stamp(rows.last.time),
        x + 146,
        y + 135,
        9,
        110,
        color: muted,
        end: !rtl,
      );
    label(
      '${tr("Среднее")}  ·  ${value(avg)}',
      x + 14,
      y + 158,
      12,
      242,
      bold: true,
    );
    label(
      '${tr("Дней с записями")}  ·  ${tr("{0} из {1}", [rows.length, days])}',
      x + 14,
      y + 180,
      11,
      242,
      color: muted,
    );
  }
  label(
    'BMI Calculator   /   ${tr("Данные и приватность")}',
    24,
    815,
    10,
    552,
    color: muted,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(1500, 2121);
  picture.dispose();
  final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  return compute(_encodePdf, bytes!.buffer.asUint8List());
}

Future<Uint8List> _encodePdf(Uint8List bytes) async {
  final pdf = pw.Document(title: 'BMI Calculator');
  final image = pw.RawImage(bytes: bytes, width: 1500, height: 2121);
  pdf.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (_) => pw.FullPage(
        ignoreMargins: true,
        child: pw.Image(image, fit: pw.BoxFit.fill),
      ),
    ),
  );
  return pdf.save();
}
