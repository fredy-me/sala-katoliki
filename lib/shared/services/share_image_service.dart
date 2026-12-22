import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/asset_paths.dart';
import '../../core/theme/app_colors.dart';
import '../content/reading_markup.dart';
import '../utils/text_split_cache.dart';
import '../widgets/text_style_rules.dart';

enum ShareReadingStyle {
  prayer,
  litany,
  litanyStRita,
  novena,
  novenaAllSaints,
  novenaHolySpirit,
  novenaStRita,
  novenaThanksgiving,
}

class ShareCardContent {
  const ShareCardContent({
    required this.title,
    required this.body,
    this.eyebrow = '',
    this.readingStyle = ShareReadingStyle.prayer,
    this.footerText = ShareImageService.brand,
    this.endLabel = '',
  });

  final String title;
  final String body;
  final String eyebrow;
  final ShareReadingStyle readingStyle;
  final String footerText;
  final String endLabel;
}

enum _ShareRole {
  body,
  invocationBody,
  heading,
  response,
  responseItalic,
  italic,
  invocationPlus,
  panel,
  highlight,
}

enum _ShareDecoration { none, highlight, panelGold, panelOutline }

class _ShareSpan {
  const _ShareSpan(this.text, this.role);

  final String text;
  final _ShareRole role;
}

class _ShareBlock {
  const _ShareBlock(
    this.spans, {
    this.decoration = _ShareDecoration.none,
    this.gapBefore = 0,
  });

  final List<_ShareSpan> spans;
  final _ShareDecoration decoration;
  final double gapBefore;
}

class _ShareLine {
  const _ShareLine(this.spans);

  final List<_ShareSpan> spans;
}

class _ShareLayoutBlock {
  const _ShareLayoutBlock(
    this.lines, {
    this.decoration = _ShareDecoration.none,
    this.gapBefore = 0,
  });

  final List<_ShareLine> lines;
  final _ShareDecoration decoration;
  final double gapBefore;

  bool get isDecorated => decoration != _ShareDecoration.none;

  double get height =>
      lines.length * ShareImageService.lineHeight +
      (isDecorated ? ShareImageService.panelPaddingY * 2 : 0);
}

class _SharePalette {
  const _SharePalette({
    required this.background,
    required this.primary,
    required this.text,
    required this.mutedText,
    required this.divider,
    required this.panelFill,
    required this.panelBorder,
    required this.highlightBorder,
  });

  final Color background;
  final Color primary;
  final Color text;
  final Color mutedText;
  final Color divider;
  final Color panelFill;
  final Color panelBorder;
  final Color highlightBorder;

  factory _SharePalette.forBrightness(Brightness brightness) {
    return brightness == Brightness.dark
        ? const _SharePalette(
            background: AppColors.darkBackground,
            primary: AppColors.gold,
            text: AppColors.darkText,
            mutedText: AppColors.darkMutedText,
            divider: AppColors.darkBorder,
            panelFill: AppColors.darkSurfaceElevated,
            panelBorder: AppColors.darkBorder,
            highlightBorder: Color(0xFF9A7E3C),
          )
        : const _SharePalette(
            background: AppColors.background,
            primary: AppColors.navy,
            text: AppColors.text,
            mutedText: AppColors.mutedText,
            divider: AppColors.border,
            panelFill: AppColors.surfaceWarm,
            panelBorder: AppColors.border,
            highlightBorder: Color(0xFFD8A940),
          );
  }
}

abstract final class ShareImageService {
  static const double cardWidth = 1080;
  static const double cardHeight = 1350;
  static const String brand = 'Sala Katoliki';

  static ShareReadingStyle readingStyleForPrayer(String style) => switch (style) {
    'litany_st_rita' => ShareReadingStyle.litanyStRita,
    'litany' => ShareReadingStyle.litany,
    _ => ShareReadingStyle.prayer,
  };

  static ShareReadingStyle readingStyleForNovena(String style) => switch (style) {
    'st_rita' => ShareReadingStyle.novenaStRita,
    'holy_spirit' => ShareReadingStyle.novenaHolySpirit,
    'all_saints' => ShareReadingStyle.novenaAllSaints,
    _ => ShareReadingStyle.novena,
  };

  static const double _horizontalMargin = 88;
  static const double _firstPageHeaderHeight = 326;
  static const double _continuationHeaderHeight = 176;
  static const double _footerHeight = 168;
  static const double _bodyTopGap = 40;
  static const double _bodyBottomGap = 32;
  static const double bodyFontSize = 37;
  static const double _bodyLineHeight = 1.5;
  static const double lineHeight = bodyFontSize * _bodyLineHeight;
  static const double _lineGap = 12;
  static const double _paragraphGap = 28;
  static const double panelPaddingX = 28;
  static const double panelPaddingY = 18;
  static const double _bodyWidth = cardWidth - _horizontalMargin * 2;
  static const double _firstPageBodyHeight = cardHeight -
      _footerHeight -
      _bodyBottomGap -
      (_firstPageHeaderHeight + _bodyTopGap);
  static const double _continuationBodyHeight = cardHeight -
      _footerHeight -
      _bodyBottomGap -
      (_continuationHeaderHeight + _bodyTopGap);

  static final _SharePalette _measurePalette =
      _SharePalette.forBrightness(Brightness.light);
  static final TextPainter _measurePainter = TextPainter(
    textDirection: TextDirection.ltr,
  );
  static final RegExp _italicPattern = RegExp(r'_(.+?)_');
  static final RegExp _markerPattern = RegExp(r'\[\[/?[a-z_]+\]\]');
  static final RegExp _nonLetterPattern = RegExp(r'[^A-Za-zÀ-ÿ]');
  static final RegExp _hasLetterPattern = RegExp(r'[A-Za-zÀ-ÿ]');

  static TextStyle _styleFor(_ShareRole role, _SharePalette palette) {
    final base = TextStyle(
      fontSize: bodyFontSize,
      height: _bodyLineHeight,
      color: palette.text,
    );
    return switch (role) {
      _ShareRole.body => base,
      _ShareRole.invocationBody => base.copyWith(fontWeight: FontWeight.w600),
      _ShareRole.heading => base.copyWith(
          color: palette.primary,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      _ShareRole.response => base.copyWith(
          color: palette.primary,
          fontWeight: FontWeight.w800,
        ),
      _ShareRole.responseItalic => base.copyWith(
          color: palette.primary,
          fontStyle: FontStyle.italic,
        ),
      _ShareRole.italic => base.copyWith(fontStyle: FontStyle.italic),
      _ShareRole.invocationPlus => base.copyWith(
          color: palette.primary,
          fontWeight: FontWeight.w800,
        ),
      _ShareRole.panel => base.copyWith(fontWeight: FontWeight.w800),
      _ShareRole.highlight => base.copyWith(fontWeight: FontWeight.w500),
    };
  }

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
    double availableHeight = _firstPageBodyHeight,
  }) {
    return paginateReading(
      body,
      style: ShareReadingStyle.prayer,
      maxWidth: maxWidth,
      availableHeight: availableHeight,
    );
  }

  static List<List<String>> paginateReading(
    String body, {
    ShareReadingStyle style = ShareReadingStyle.prayer,
    double maxWidth = _bodyWidth,
    double availableHeight = _firstPageBodyHeight,
  }) {
    final layouts = _layoutBlocks(_parseBlocks(body, style), maxWidth: maxWidth);
    final pages = _paginateBlocks(
      layouts,
      firstPageHeight: availableHeight,
      continuationPageHeight: availableHeight,
    );
    return [
      for (final page in pages)
        [
          for (final block in page)
            for (final line in block.lines) _plainLine(line.spans),
        ],
    ];
  }

  static Future<List<Uint8List>> renderCards(
    ShareCardContent content, {
    required Brightness brightness,
    ui.Image? logo,
  }) async {
    final palette = _SharePalette.forBrightness(brightness);
    final layouts = _layoutBlocks(
      _parseBlocks(content.body, content.readingStyle),
      maxWidth: _bodyWidth,
    );
    final pages = _paginateBlocks(
      layouts,
      firstPageHeight: _firstPageBodyHeight,
      continuationPageHeight: _continuationBodyHeight,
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
        palette: palette,
        logo: logo,
        isFirstPage: isFirstPage,
        headerHeight: headerHeight,
      );

      var y = headerHeight + _bodyTopGap;
      for (final block in pages[pageIndex]) {
        y += block.gapBefore;
        _drawBlock(canvas, block, y, palette);
        y += block.height;
      }

      _drawFooter(
        canvas,
        content: content,
        palette: palette,
        isLastPage: pageIndex == totalPages - 1,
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

  static List<_ShareBlock> _parseBlocks(String raw, ShareReadingStyle style) {
    final useParagraphs = _isNovenaStyle(style);
    final parts = useParagraphs
        ? TextSplitCache.paragraphs(raw)
        : TextSplitCache.lines(raw);
    final gap = useParagraphs ? _paragraphGap : _lineGap;
    final blocks = <_ShareBlock>[];

    for (final part in parts) {
      for (final block in _parsePart(part, style)) {
        if (block.spans.every((span) => span.text.trim().isEmpty)) {
          continue;
        }
        blocks.add(
          _ShareBlock(
            block.spans,
            decoration: block.decoration,
            gapBefore: blocks.isEmpty ? 0 : gap,
          ),
        );
      }
    }

    return blocks;
  }

  static List<_ShareBlock> _parsePart(String part, ShareReadingStyle style) {
    ReadingNode? declared;
    if (ReadingMarkup.hasMarkers(part)) {
      try {
        declared = ReadingMarkup.block(part);
      } on FormatException {
        declared = null;
      }
    }
    return declared == null
        ? [_blockFromUnmarked(part, style)]
        : _blockFromNode(declared, style);
  }

  static List<_ShareBlock> _blockFromNode(
    ReadingNode node,
    ShareReadingStyle style,
  ) {
    switch (node.kind) {
      case 'group':
        final children = ReadingMarkup.parse(_stripStars(node.content))
            .where((child) => _cleanText(child.content).isNotEmpty)
            .toList(growable: false);
        return [
          for (final child in children) ..._blockFromNode(child, style),
        ];
      case 'rich':
        return [
          _ShareBlock([
            for (final child in ReadingMarkup.parse(_stripStars(node.content)))
              _ShareSpan(
                _cleanText(child.content),
                child.kind == 'italic'
                    ? _ShareRole.italic
                    : _ShareRole.body,
              ),
          ]),
        ];
      case 'heading':
        return [
          _ShareBlock([
            _ShareSpan(_cleanText(node.content).toUpperCase(), _ShareRole.heading),
          ]),
        ];
      case 'italic':
        return [
          _ShareBlock([_ShareSpan(_cleanText(node.content), _ShareRole.italic)]),
        ];
      case 'invocation':
        final value = _cleanText(node.content);
        return [
          _ShareBlock([
            const _ShareSpan('+', _ShareRole.invocationPlus),
            _ShareSpan(' $value', _ShareRole.invocationBody),
          ]),
        ];
      case 'response':
        final role = _usesItalicResponse(style)
            ? _ShareRole.responseItalic
            : _ShareRole.response;
        return [
          _ShareBlock([_ShareSpan(_cleanText(node.content), role)]),
        ];
      case 'highlight':
        return [
          _ShareBlock(
            [_ShareSpan(_cleanText(node.content), _ShareRole.highlight)],
            decoration: _ShareDecoration.highlight,
          ),
        ];
      case 'lamb':
      case 'panel_outline':
        return [
          _ShareBlock(
            [_ShareSpan(_cleanText(node.content), _ShareRole.panel)],
            decoration: _ShareDecoration.panelOutline,
          ),
        ];
      case 'panel_gold':
        return [
          _ShareBlock(
            [_ShareSpan(_cleanText(node.content), _ShareRole.panel)],
            decoration: _ShareDecoration.panelGold,
          ),
        ];
      default:
        return [_blockFromUnmarked(node.content, style)];
    }
  }

  static _ShareBlock _blockFromUnmarked(String value, ShareReadingStyle style) {
    final clean = _cleanText(value);
    final lower = clean.toLowerCase();

    if (_isNovenaStyle(style)) {
      if (startsWithAny(lower, kInvocationPrefixes)) {
        return _ShareBlock([
          const _ShareSpan('+', _ShareRole.invocationPlus),
          _ShareSpan(' $clean', _ShareRole.invocationBody),
        ]);
      }
      if (containsAny(lower, kIntentionPrefixes) ||
          containsAny(lower, kIntentionContainsFragments)) {
        return _ShareBlock([_ShareSpan(clean, _ShareRole.italic)]);
      }
      if (_isNovenaHeading(clean, lower, style)) {
        return _ShareBlock([
          _ShareSpan(clean.toUpperCase(), _ShareRole.heading),
        ]);
      }
      if (style == ShareReadingStyle.novenaStRita &&
          startsWithAny(lower, kStRitaResponsePrefixes)) {
        return _ShareBlock([
          _ShareSpan(clean, _ShareRole.responseItalic),
        ]);
      }
      return _ShareBlock(_withInlineItalics(clean, _ShareRole.body));
    }

    if (_isLitanyStyle(style)) {
      if (startsWithAny(lower, kResponsePrefixes)) {
        return _ShareBlock(
          [_ShareSpan(clean, _ShareRole.panel)],
          decoration: _ShareDecoration.panelGold,
        );
      }
      if (startsWithAny(clean, kLambOfGodPrefixes)) {
        return _ShareBlock(
          [_ShareSpan(clean, _ShareRole.panel)],
          decoration: _ShareDecoration.panelOutline,
        );
      }
      if (style == ShareReadingStyle.litanyStRita &&
          _isStRitaHeading(clean, lower)) {
        return _ShareBlock([
          _ShareSpan(clean.toUpperCase(), _ShareRole.heading),
        ]);
      }
      return _ShareBlock(_withInlineItalics(clean, _ShareRole.body));
    }

    if (startsWithAny(lower, kResponsePrefixes)) {
      return _ShareBlock([_ShareSpan(clean, _ShareRole.response)]);
    }
    if (_isAllCapsHeading(clean)) {
      return _ShareBlock([
        _ShareSpan(clean.toUpperCase(), _ShareRole.heading),
      ]);
    }
    return _ShareBlock(_withInlineItalics(clean, _ShareRole.body));
  }

  static List<_ShareSpan> _withInlineItalics(
    String text,
    _ShareRole baseRole,
  ) {
    final matches = _italicPattern.allMatches(text).toList();
    if (matches.isEmpty) {
      return [_ShareSpan(text, baseRole)];
    }
    final italicRole = baseRole == _ShareRole.body ? _ShareRole.italic : baseRole;
    final spans = <_ShareSpan>[];
    var lastEnd = 0;
    for (final match in matches) {
      if (match.start > lastEnd) {
        spans.add(_ShareSpan(text.substring(lastEnd, match.start), baseRole));
      }
      spans.add(_ShareSpan(match.group(1)!, italicRole));
      lastEnd = match.end;
    }
    if (lastEnd < text.length) {
      spans.add(_ShareSpan(text.substring(lastEnd), baseRole));
    }
    return spans;
  }

  static bool _isNovenaHeading(
    String clean,
    String lower,
    ShareReadingStyle style,
  ) {
    if (equalsAny(lower, kExactHeadingEquals) ||
        equalsAny(lower, kStandaloneHeadingEquals) ||
        startsWithAny(lower, kStandaloneHeadingPrefixes) ||
        equalsAny(lower, kHolySpiritHeadings)) {
      return true;
    }
    if (style == ShareReadingStyle.novenaHolySpirit &&
        equalsAny(lower, kHolySpiritHeadings)) {
      return true;
    }
    return _isAllCapsHeading(clean);
  }

  static bool _isStRitaHeading(String clean, String lower) {
    final lettersOnly = clean.replaceAll(_nonLetterPattern, '');
    return (lettersOnly.isNotEmpty &&
            lettersOnly == lettersOnly.toUpperCase()) ||
        startsWithAny(lower, kLitanyHeadingPrefixes);
  }

  static bool _isAllCapsHeading(String clean) {
    final trimmed = clean.trim();
    if (trimmed.length < 4 || trimmed.length > 48) {
      return false;
    }
    if (!_hasLetterPattern.hasMatch(trimmed)) {
      return false;
    }
    final lettersOnly = trimmed.replaceAll(_nonLetterPattern, '');
    return lettersOnly.isNotEmpty && lettersOnly == lettersOnly.toUpperCase();
  }

  static bool _isNovenaStyle(ShareReadingStyle style) => switch (style) {
    ShareReadingStyle.novena ||
    ShareReadingStyle.novenaAllSaints ||
    ShareReadingStyle.novenaHolySpirit ||
    ShareReadingStyle.novenaStRita ||
    ShareReadingStyle.novenaThanksgiving =>
      true,
    _ => false,
  };

  static bool _isLitanyStyle(ShareReadingStyle style) => switch (style) {
    ShareReadingStyle.litany || ShareReadingStyle.litanyStRita => true,
    _ => false,
  };

  static bool _usesItalicResponse(ShareReadingStyle style) =>
      _isNovenaStyle(style) || style == ShareReadingStyle.litanyStRita;

  static String _stripStars(String value) => value.replaceAll('*', '');

  static String _cleanText(String value) {
    var cleaned = ReadingMarkup.plainText(value)
        .replaceAll('*', '')
        .replaceAll('\r', '')
        .trim();
    if (cleaned.contains('[[')) {
      cleaned = cleaned.replaceAll(_markerPattern, '').trim();
    }
    return cleaned;
  }

  static String _plainLine(List<_ShareSpan> spans) =>
      spans.map((span) => span.text).join();

  static List<_ShareLayoutBlock> _layoutBlocks(
    List<_ShareBlock> blocks, {
    required double maxWidth,
  }) {
    return [
      for (final block in blocks)
        _ShareLayoutBlock(
          _wrapSpans(
            block.spans,
            maxWidth - (block.decoration == _ShareDecoration.none
                ? 0
                : panelPaddingX * 2),
          ),
          decoration: block.decoration,
          gapBefore: block.gapBefore,
        ),
    ];
  }

  static List<_ShareLine> _wrapSpans(
    List<_ShareSpan> spans,
    double maxWidth,
  ) {
    final lines = <_ShareLine>[];
    var current = <_ShareSpan>[];

    for (final span in spans) {
      for (final word in span.text.split(RegExp(r'\s+'))) {
        if (word.isEmpty) {
          continue;
        }
        final candidate = _appendWord(current, word, span.role);
        if (_measureSpans(candidate) <= maxWidth) {
          current = candidate;
          continue;
        }

        if (current.isNotEmpty) {
          lines.add(_ShareLine(current));
          current = <_ShareSpan>[];
        }

        if (_measureSpans([_ShareSpan(word, span.role)]) <= maxWidth) {
          current = [_ShareSpan(word, span.role)];
          continue;
        }

        final chunks = _splitLongWord(word, span.role, maxWidth);
        for (var i = 0; i < chunks.length; i++) {
          final chunk = _ShareSpan(chunks[i], span.role);
          if (i == chunks.length - 1) {
            current = [chunk];
          } else {
            lines.add(_ShareLine([chunk]));
          }
        }
      }
    }

    if (current.isNotEmpty) {
      lines.add(_ShareLine(current));
    }
    if (lines.isEmpty) {
      lines.add(const _ShareLine([_ShareSpan('', _ShareRole.body)]));
    }
    return lines;
  }

  static List<_ShareSpan> _appendWord(
    List<_ShareSpan> current,
    String word,
    _ShareRole role,
  ) {
    if (current.isEmpty) {
      return [_ShareSpan(word, role)];
    }
    final last = current.last;
    return [
      ...current.sublist(0, current.length - 1),
      _ShareSpan('${last.text} ', last.role),
      _ShareSpan(word, role),
    ];
  }

  static List<String> _splitLongWord(
    String word,
    _ShareRole role,
    double maxWidth,
  ) {
    final chunks = <String>[];
    var chunk = '';
    for (final rune in word.runes) {
      final character = String.fromCharCode(rune);
      final candidate = chunk + character;
      if (chunk.isNotEmpty &&
          _measureSpans([_ShareSpan(candidate, role)]) > maxWidth) {
        chunks.add(chunk);
        chunk = character;
      } else {
        chunk = candidate;
      }
    }
    if (chunk.isNotEmpty) {
      chunks.add(chunk);
    }
    return chunks.isEmpty ? [word] : chunks;
  }

  static double _measureSpans(List<_ShareSpan> spans) {
    _measurePainter.text = TextSpan(
      style: TextStyle(fontSize: bodyFontSize, height: _bodyLineHeight),
      children: [
        for (final span in spans)
          TextSpan(text: span.text, style: _styleFor(span.role, _measurePalette)),
      ],
    );
    _measurePainter.layout(maxWidth: double.infinity);
    return _measurePainter.width;
  }

  static List<List<_ShareLayoutBlock>> _paginateBlocks(
    List<_ShareLayoutBlock> blocks, {
    required double firstPageHeight,
    required double continuationPageHeight,
  }) {
    final chunks = [
      for (final block in blocks) ..._splitBlock(block, firstPageHeight),
    ];
    final pages = <List<_ShareLayoutBlock>>[];
    var current = <_ShareLayoutBlock>[];
    var used = 0.0;

    for (final chunk in chunks) {
      final available =
          pages.isEmpty ? firstPageHeight : continuationPageHeight;
      final needed = chunk.gapBefore + chunk.height;
      if (current.isNotEmpty && used + needed > available) {
        pages.add(current);
        final fresh = _ShareLayoutBlock(
          chunk.lines,
          decoration: chunk.decoration,
        );
        current = [fresh];
        used = fresh.height;
        continue;
      }
      current.add(chunk);
      used += needed;
    }

    if (current.isNotEmpty) {
      pages.add(current);
    }
    if (pages.isEmpty) {
      pages.add(<_ShareLayoutBlock>[]);
    }
    return pages;
  }

  static List<_ShareLayoutBlock> _splitBlock(
    _ShareLayoutBlock block,
    double maxHeight,
  ) {
    final padding = block.isDecorated ? panelPaddingY * 2 : 0;
    final rawMaxLines = ((maxHeight - padding) / lineHeight).floor();
    final maxLines = rawMaxLines < 1 ? 1 : rawMaxLines;
    if (block.lines.length <= maxLines) {
      return [block];
    }

    final chunks = <_ShareLayoutBlock>[];
    for (var start = 0; start < block.lines.length; start += maxLines) {
      final end = start + maxLines > block.lines.length
          ? block.lines.length
          : start + maxLines;
      chunks.add(
        _ShareLayoutBlock(
          block.lines.sublist(start, end),
          decoration: block.decoration,
          gapBefore: start == 0 ? block.gapBefore : _lineGap,
        ),
      );
    }
    return chunks;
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
    required _SharePalette palette,
    required ui.Image? logo,
    required bool isFirstPage,
    required double headerHeight,
  }) {
    final panelTop = isFirstPage ? 70.0 : 52.0;
    final panelBottom = cardHeight - _footerHeight - 28;
    final panelRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(50, panelTop, cardWidth - 50, panelBottom),
      const Radius.circular(30),
    );
    canvas.drawRRect(
      panelRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = palette.primary.withValues(alpha: 0.72),
    );

    final logoSize = isFirstPage ? 88.0 : 64.0;
    final logoLeft = (cardWidth - logoSize) / 2;
    final logoTop = isFirstPage ? 26.0 : 22.0;
    _drawLogo(canvas, logo, logoLeft, logoTop, logoSize);

    final brandPainter = TextPainter(
      text: const TextSpan(
        text: brand,
        style: TextStyle(
          color: AppColors.gold,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.8,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    brandPainter.paint(
      canvas,
      Offset(
        (cardWidth - brandPainter.width) / 2,
        logoTop + logoSize + 16,
      ),
    );

    var textY = isFirstPage ? 184.0 : 112.0;
    if (isFirstPage && content.eyebrow.trim().isNotEmpty) {
      final eyebrowPainter = TextPainter(
        text: TextSpan(
          text: _cleanText(content.eyebrow).toUpperCase(),
          style: TextStyle(
            color: palette.primary,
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
      textY += 38;
    }

    final titlePainter = TextPainter(
      text: TextSpan(
        text: content.title,
        style: TextStyle(
          color: palette.text,
          fontSize: isFirstPage ? 44 : 30,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )
      ..maxLines = isFirstPage ? 2 : 1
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

  static void _drawBlock(
    Canvas canvas,
    _ShareLayoutBlock block,
    double y,
    _SharePalette palette,
  ) {
    final padX = block.isDecorated ? panelPaddingX : 0.0;
    final padY = block.isDecorated ? panelPaddingY : 0.0;
    if (block.isDecorated) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(_horizontalMargin, y, _bodyWidth, block.height),
        const Radius.circular(20),
      );
      canvas.drawRRect(rect, Paint()..color = palette.panelFill);
      canvas.drawRRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = block.decoration == _ShareDecoration.panelGold
              ? palette.highlightBorder
              : palette.panelBorder,
      );
    }

    var lineY = y + padY;
    for (final line in block.lines) {
      final painter = TextPainter(
        text: TextSpan(
          style: TextStyle(
            fontSize: bodyFontSize,
            height: _bodyLineHeight,
            color: palette.text,
          ),
          children: [
            for (final span in line.spans)
              TextSpan(
                text: span.text,
                style: _styleFor(span.role, palette),
              ),
          ],
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: _bodyWidth - padX * 2);
      painter.paint(canvas, Offset(_horizontalMargin + padX, lineY));
      lineY += lineHeight;
    }
  }

  static void _drawFooter(
    Canvas canvas, {
    required ShareCardContent content,
    required _SharePalette palette,
    required bool isLastPage,
  }) {
    final dividerY = cardHeight - _footerHeight;
    canvas.drawLine(
      Offset(_horizontalMargin, dividerY),
      Offset(cardWidth - _horizontalMargin, dividerY),
      Paint()..color = palette.divider..strokeWidth = 2,
    );

    final footerTop = dividerY + 42;
    final footerStyle = TextStyle(
      color: palette.mutedText,
      fontSize: 24,
      height: 1.35,
      fontWeight: FontWeight.w500,
    );
    final footerPainter = TextPainter(
      text: TextSpan(text: content.footerText, style: footerStyle),
      textDirection: TextDirection.ltr,
    )
      ..maxLines = 2
      ..ellipsis = '…'
      ..layout(maxWidth: _bodyWidth - 160);
    footerPainter.paint(canvas, Offset(_horizontalMargin, footerTop));

    final indicatorRight = cardWidth - _horizontalMargin;
    if (!isLastPage) {
      _drawSlideArrow(
        canvas,
        center: Offset(indicatorRight - 30, footerTop + footerPainter.height / 2),
        palette: palette,
      );
      return;
    }

    final endLabel = content.endLabel.trim();
    if (endLabel.isEmpty) {
      return;
    }
    final endPainter = TextPainter(
      text: TextSpan(
        text: endLabel,
        style: footerStyle.copyWith(
          color: palette.primary,
          fontSize: 25,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    endPainter.paint(
      canvas,
      Offset(
        indicatorRight - endPainter.width,
        footerTop + (footerPainter.height - endPainter.height) / 2,
      ),
    );
  }

  static void _drawSlideArrow(
    Canvas canvas, {
    required Offset center,
    required _SharePalette palette,
  }) {
    final radius = 26.0;
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = palette.primary.withValues(alpha: 0.12),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = palette.primary,
    );

    final arrowPaint = Paint()
      ..color = palette.primary
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(center.dx - 7, center.dy - 11)
      ..lineTo(center.dx + 6, center.dy)
      ..lineTo(center.dx - 7, center.dy + 11);
    canvas.drawPath(path, arrowPaint);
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
