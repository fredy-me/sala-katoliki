import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/asset_paths.dart';
import '../../core/theme/app_colors.dart';

class ShareCardContent {
  const ShareCardContent({
    required this.title,
    required this.body,
    this.eyebrow = '',
    this.source,
    this.sourceLabel = 'Source',
  });

  final String title;
  final String body;
  final String eyebrow;
  final String? source;
  final String sourceLabel;
}

class _SharePalette {
  const _SharePalette({
    required this.background,
    required this.text,
    required this.mutedText,
    required this.divider,
  });

  final Color background;
  final Color text;
  final Color mutedText;
  final Color divider;

  factory _SharePalette.forBrightness(Brightness brightness) {
    return brightness == Brightness.dark
        ? const _SharePalette(
            background: AppColors.darkBackground,
            text: AppColors.darkText,
            mutedText: AppColors.darkMutedText,
            divider: AppColors.darkBorder,
          )
        : const _SharePalette(
            background: AppColors.background,
            text: AppColors.text,
            mutedText: AppColors.mutedText,
            divider: AppColors.border,
          );
  }
}

abstract final class ShareImageService {
  static const double cardWidth = 1080;
  static const double cardHeight = 1350;
  static const String brand = 'Sala Katoliki';

  static const double _horizontalMargin = 88;
  static const double _firstPageHeaderHeight = 316;
  static const double _continuationHeaderHeight = 174;
  static const double _footerHeight = 152;
  static const double _bodyFontSize = 37;
  static const double _bodyLineHeight = 1.5;
  static const double _paragraphGap = 22;
  static const double _bodyWidth = cardWidth - _horizontalMargin * 2;
  static const double _lineHeight = _bodyFontSize * _bodyLineHeight;

  static TextStyle get _bodyStyle => TextStyle(
    fontSize: _bodyFontSize,
    height: _bodyLineHeight,
  );

  static Future<ui.Image?> loadLogo() async {
    try {
      final data = await rootBundle.load(AssetPaths.appLogo);
      final bytes = Uint8List.sublistView(data);
      final completer = Completer<ui.Image>();
      ui.decodeImageFromList(bytes, completer.complete);
      return completer.future;
    } on Object {
      return null;
    }
  }

  static List<List<String>> paginateLines(
    String body, {
    double maxWidth = _bodyWidth,
    double availableHeight =
        cardHeight - _firstPageHeaderHeight - _footerHeight - 48,
  }) {
    final lines = _layoutLines(body, maxWidth);
    final pages = <List<String>>[];
    var current = <String>[];
    var used = 0.0;

    for (final line in lines) {
      final height = line.isEmpty ? _paragraphGap : _lineHeight;
      if (current.isNotEmpty && used + height > availableHeight) {
        pages.add(current);
        current = <String>[];
        used = 0;
      }
      current.add(line);
      used += height;
    }

    pages.add(current);
    return pages;
  }

  static List<String> _layoutLines(String body, double maxWidth) {
    final result = <String>[];
    final paragraphs = body.replaceAll('\r\n', '\n').split('\n');

    for (var paragraphIndex = 0;
        paragraphIndex < paragraphs.length;
        paragraphIndex++) {
      final paragraph = paragraphs[paragraphIndex].trim();
      if (paragraph.isEmpty) {
        if (result.isNotEmpty && paragraphIndex < paragraphs.length - 1) {
          result.add('');
        }
        continue;
      }

      result.addAll(_wrapParagraph(paragraph, maxWidth));
      if (paragraphIndex < paragraphs.length - 1) {
        result.add('');
      }
    }

    return result;
  }

  static List<String> _wrapParagraph(String paragraph, double maxWidth) {
    final painter = TextPainter(textDirection: TextDirection.ltr);
    final lines = <String>[];

    void setText(String value) {
      painter.text = TextSpan(text: value, style: _bodyStyle);
      painter.layout(maxWidth: maxWidth);
    }

    var line = '';
    for (final word in paragraph.split(RegExp(r'\s+'))) {
      if (word.isEmpty) {
        continue;
      }
      final candidate = line.isEmpty ? word : '$line $word';
      setText(candidate);
      if (painter.width <= maxWidth) {
        line = candidate;
        continue;
      }

      if (line.isNotEmpty) {
        lines.add(line);
        line = '';
      }

      if (_measureWidth(word, painter) <= maxWidth) {
        line = word;
      } else {
        var chunk = '';
        for (final rune in word.runes) {
          final next = chunk + String.fromCharCode(rune);
          if (chunk.isNotEmpty && _measureWidth(next, painter) > maxWidth) {
            lines.add(chunk);
            chunk = String.fromCharCode(rune);
          } else {
            chunk = next;
          }
        }
        line = chunk;
      }
    }

    if (line.isNotEmpty) {
      lines.add(line);
    }
    return lines;
  }

  static double _measureWidth(String text, TextPainter painter) {
    painter.text = TextSpan(text: text, style: _bodyStyle);
    painter.layout(maxWidth: double.infinity);
    return painter.width;
  }

  static Future<List<Uint8List>> renderCards(
    ShareCardContent content, {
    required Brightness brightness,
    ui.Image? logo,
  }) async {
    final palette = _SharePalette.forBrightness(brightness);
    final availableHeight =
        cardHeight - _firstPageHeaderHeight - _footerHeight - 48;
    final pages = paginateLines(
      content.body,
      availableHeight: availableHeight,
    );
    final totalPages = pages.length;
    final rendered = <Uint8List>[];

    for (var pageIndex = 0; pageIndex < totalPages; pageIndex++) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final isFirstPage = pageIndex == 0;
      final headerHeight = isFirstPage
          ? _firstPageHeaderHeight
          : _continuationHeaderHeight;

      _drawBackground(canvas, palette);
      _drawHeader(
        canvas,
        content: content,
        logo: logo,
        isFirstPage: isFirstPage,
        headerHeight: headerHeight,
      );

      var y = headerHeight + 48;
      for (final line in pages[pageIndex]) {
        if (line.isNotEmpty) {
          final painter = TextPainter(
            text: TextSpan(
              text: line,
              style: _bodyStyle.copyWith(color: palette.text),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          painter.paint(canvas, Offset(_horizontalMargin, y));
        }
        y += line.isEmpty ? _paragraphGap : _lineHeight;
      }

      _drawFooter(
        canvas,
        content: content,
        palette: palette,
        pageIndex: pageIndex,
        totalPages: totalPages,
      );

      final picture = recorder.endRecording();
      final image = await picture.toImage(
        cardWidth.toInt(),
        cardHeight.toInt(),
      );
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      rendered.add(byteData!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
    }

    return rendered;
  }

  static void _drawBackground(Canvas canvas, _SharePalette palette) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, cardWidth, cardHeight),
      Paint()..color = palette.background,
    );
  }

  static void _drawHeader(
    Canvas canvas, {
    required ShareCardContent content,
    required ui.Image? logo,
    required bool isFirstPage,
    required double headerHeight,
  }) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, cardWidth, headerHeight),
      Paint()..color = AppColors.navy,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, headerHeight - 8, cardWidth, 8),
      Paint()..color = AppColors.gold,
    );

    final logoSize = isFirstPage ? 88.0 : 64.0;
    final logoLeft = _horizontalMargin;
    final logoTop = isFirstPage ? 44.0 : 40.0;
    _drawLogo(canvas, logo, logoLeft, logoTop, logoSize);

    final brandPainter = TextPainter(
      text: const TextSpan(
        text: brand,
        style: TextStyle(
          color: AppColors.gold,
          fontSize: 25,
          fontWeight: FontWeight.w700,
          letterSpacing: 3.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    brandPainter.paint(
      canvas,
      Offset(
        logoLeft + logoSize + 26,
        logoTop + (logoSize - brandPainter.height) / 2,
      ),
    );

    var textY = isFirstPage ? 160.0 : 124.0;
    if (isFirstPage && content.eyebrow.trim().isNotEmpty) {
      final eyebrowPainter = TextPainter(
        text: TextSpan(
          text: content.eyebrow.trim().toUpperCase(),
          style: const TextStyle(
            color: AppColors.goldSoft,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.6,
          ),
        ),
        textDirection: TextDirection.ltr,
      )
        ..maxLines = 1
        ..ellipsis = '…'
        ..layout(maxWidth: _bodyWidth);
      eyebrowPainter.paint(canvas, Offset(_horizontalMargin, textY));
      textY += 40;
    }

    final titlePainter = TextPainter(
      text: TextSpan(
        text: content.title,
        style: TextStyle(
          color: AppColors.background,
          fontSize: isFirstPage ? 46 : 32,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )
      ..maxLines = isFirstPage ? 3 : 1
      ..ellipsis = '…'
      ..layout(maxWidth: _bodyWidth);
    titlePainter.paint(canvas, Offset(_horizontalMargin, textY));
  }

  static void _drawLogo(
    Canvas canvas,
    ui.Image? logo,
    double left,
    double top,
    double size,
  ) {
    final rect = Rect.fromLTWH(left, top, size, size);
    canvas.drawCircle(
      rect.center,
      size / 2,
      Paint()..color = AppColors.goldSoft,
    );

    if (logo != null) {
      canvas.save();
      canvas.clipRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(size / 2)),
      );
      final inset = size * 0.08;
      final imageRect = Rect.fromLTWH(
        left + inset,
        top + inset,
        size - inset * 2,
        size - inset * 2,
      );
      final src = Rect.fromLTWH(
        0,
        0,
        logo.width.toDouble(),
        logo.height.toDouble(),
      );
      canvas.drawImageRect(
        logo,
        src,
        imageRect,
        Paint()..filterQuality = FilterQuality.medium,
      );
      canvas.restore();
      return;
    }

    final crossPaint = Paint()
      ..color = AppColors.navy
      ..strokeWidth = size * 0.08
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(rect.center.dx, top + size * 0.24),
      Offset(rect.center.dx, top + size * 0.76),
      crossPaint,
    );
    canvas.drawLine(
      Offset(left + size * 0.24, rect.center.dy),
      Offset(left + size * 0.76, rect.center.dy),
      crossPaint,
    );
  }

  static void _drawFooter(
    Canvas canvas, {
    required ShareCardContent content,
    required _SharePalette palette,
    required int pageIndex,
    required int totalPages,
  }) {
    final dividerY = cardHeight - _footerHeight;
    canvas.drawLine(
      Offset(_horizontalMargin, dividerY),
      Offset(cardWidth - _horizontalMargin, dividerY),
      Paint()..color = palette.divider..strokeWidth = 2,
    );

    final footerTop = dividerY + 34;
    final footerStyle = TextStyle(
      color: palette.mutedText,
      fontSize: 25,
      height: 1.35,
    );
    final footerText = [
      if (content.source?.trim().isNotEmpty == true)
        '${content.sourceLabel}: ${content.source!.trim()}',
      brand,
    ].join('  •  ');

    final footerPainter = TextPainter(
      text: TextSpan(text: footerText, style: footerStyle),
      textDirection: TextDirection.ltr,
    )
      ..maxLines = 2
      ..ellipsis = '…'
      ..layout(maxWidth: _bodyWidth - 180);
    footerPainter.paint(canvas, Offset(_horizontalMargin, footerTop));

    final pagePainter = TextPainter(
      text: TextSpan(
        text: '${pageIndex + 1} / $totalPages',
        style: footerStyle.copyWith(
          color: AppColors.gold,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    pagePainter.paint(
      canvas,
      Offset(
        cardWidth - _horizontalMargin - pagePainter.width,
        footerTop,
      ),
    );
  }

  static Future<void> shareText({
    required BuildContext context,
    required String text,
    required String subject,
    String? failureMessage,
    SharePlus? sharePlus,
  }) async {
    try {
      await (sharePlus ?? SharePlus.instance).share(
        ShareParams(text: text, subject: subject),
      );
    } on Object {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failureMessage ?? 'Could not share.')),
      );
    }
  }

  static Future<void> shareImage({
    required BuildContext context,
    required ShareCardContent content,
    required String shareText,
    String? subject,
    String? failureMessage,
    ui.Image? logo,
    SharePlus? sharePlus,
  }) async {
    final brightness = Theme.of(context).brightness;

    try {
      final resolvedLogo = logo ?? await loadLogo();
      final pages = await renderCards(
        content,
        brightness: brightness,
        logo: resolvedLogo,
      );
      final names = [
        for (var i = 0; i < pages.length; i++) 'sala_katoliki_${i + 1}.png',
      ];
      final files = [
        for (var i = 0; i < pages.length; i++)
          XFile.fromData(pages[i], mimeType: 'image/png', name: names[i]),
      ];

      await (sharePlus ?? SharePlus.instance).share(
        ShareParams(
          files: files,
          fileNameOverrides: names,
          text: shareText,
          subject: subject ?? content.title,
        ),
      );
    } on Object {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failureMessage ?? 'Could not share image.')),
      );
    }
  }
}
