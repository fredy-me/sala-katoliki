import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salakatoliki/core/localization/app_strings.dart';
import 'package:salakatoliki/core/theme/app_theme.dart';
import 'package:salakatoliki/shared/services/share_image_service.dart';
import 'package:salakatoliki/shared/widgets/share_actions.dart';

const _pngSignature = [137, 80, 78, 71, 13, 10, 26, 10];

void main() {
  test('paginateLines keeps short text on one card', () {
    final pages = ShareImageService.paginateLines(
      '[[plain]]Baba yetu, uliye mbinguni.[[/plain]]',
    );
    expect(pages, hasLength(1));
    expect(pages.single.join(' '), contains('Baba yetu, uliye mbinguni.'));
    expect(pages.single.join(), isNot(contains('[[')));
  });

  test('paginateLines splits long text into managed cards', () {
    final body = List<String>.generate(120, (i) => 'Sala ya mstari wa $i.')
        .join('\n');
    final pages = ShareImageService.paginateLines(body);
    expect(pages.length, greaterThan(2));
    for (final page in pages) {
      expect(page, isNotEmpty);
    }
    final rejoined = pages.expand((page) => page).where((s) => s.isNotEmpty);
    expect(rejoined, contains('Sala ya mstari wa 119.'));
  });

  test('paginateReading renders litany and novena markup without raw markers',
      () {
    const litany = '[[heading]]The Litany of the Holy Spirit[[/heading]]\n\n'
        '[[plain]]Lord, have mercy on us.[[/plain]]\n'
        '[[response]]Response: Have mercy on us[[/response]]\n'
        '[[lamb]]Lamb of God, who takes away the sins of the world[[/lamb]]';
    final litanyLines = ShareImageService.paginateReading(
      litany,
      style: ShareReadingStyle.litanyStRita,
    ).expand((page) => page).toList();
    final litanyText = litanyLines.join(' ');
    expect(litanyText, isNot(contains('[[')));
    expect(litanyText, contains('THE LITANY OF THE HOLY SPIRIT'));
    expect(litanyText, contains('Lord, have mercy on us.'));
    expect(litanyText, contains('Response: Have mercy on us'));
    expect(litanyText, contains('Lamb of God, who takes away the sins of the world'));

    const novena = '[[invocation]]In the name of the Father[[/invocation]]\n\n'
        '[[group]][[heading]]**LET US PRAY:[[/heading]]'
        '[[plain]]** O God, hear us.[[/plain]][[/group]]';
    final novenaLines = ShareImageService.paginateReading(
      novena,
      style: ShareReadingStyle.novenaStRita,
    ).expand((page) => page).toList();
    final novenaText = novenaLines.join(' ');
    expect(novenaText, isNot(contains('[[')));
    expect(novenaText, isNot(contains('*')));
    expect(novenaText, contains('+ In the name of the Father'));
    expect(novenaText, contains('LET US PRAY:'));
    expect(novenaText, contains('O God, hear us.'));
  });

  test('renderCards produces valid PNGs for both themes', () async {
    final strings = AppStrings('en');
    final content = ShareCardContent(
      title: 'Baba Yetu',
      eyebrow: 'Sala za Kawaida',
      body: '[[plain]]Baba yetu, uliye mbinguni,\njina lako litukuzwe.[[/plain]]',
      readingStyle: ShareReadingStyle.prayer,
      footerText: strings.shareFooter,
      endLabel: strings.shareEnd,
    );

    for (final brightness in Brightness.values) {
      final cards = await ShareImageService.renderCards(
        content,
        brightness: brightness,
        logo: null,
      );
      expect(cards, hasLength(1));
      expect(cards.single.sublist(0, 8), _pngSignature);
    }
  });

  test('renderCards paginates a long litany across PNG pages', () async {
    final body = List<String>.generate(90, (i) => 'Mstari wa sala namba $i.')
        .join('\n');
    final cards = await ShareImageService.renderCards(
      ShareCardContent(
        title: 'Litania',
        body: body,
        readingStyle: ShareReadingStyle.litanyStRita,
        footerText: AppStrings('sw').shareFooter,
        endLabel: AppStrings('sw').shareEnd,
      ),
      brightness: Brightness.light,
      logo: null,
    );
    expect(cards.length, greaterThan(1));
    for (final card in cards) {
      expect(card.sublist(0, 8), _pngSignature);
    }
  });

  test('bundled prayers and novenas share without raw markup markers', () {
    for (final language in ['en', 'sw']) {
      for (final file in Directory(
        'assets/content/prayers/$language',
      ).listSync().whereType<File>()) {
        for (final item in jsonDecode(file.readAsStringSync()) as List) {
          final text = ShareImageService.paginateReading(
            item['body'] as String,
            style: ShareImageService.readingStyleForPrayer(
              item['style'] as String? ?? 'standard',
            ),
          ).expand((page) => page).join(' ');
          expect(text, isNot(contains('[[')), reason: '${item['id']}');
        }
      }
      for (final file in Directory(
        'assets/content/novenas/$language',
      ).listSync().whereType<File>()) {
        final novena = jsonDecode(file.readAsStringSync())
            as Map<String, dynamic>;
        final isStRita = novena['style'] == 'st_rita';
        final dayStyle = ShareImageService.readingStyleForNovena(
          novena['style'] as String? ?? 'standard',
        );
        for (final day in novena['days'] as List) {
          final text = ShareImageService.paginateReading(
            day['body'] as String,
            style: dayStyle,
          ).expand((page) => page).join(' ');
          expect(text, isNot(contains('[[')), reason: '${novena['id']} day ${day['day']}');
        }
        final closing = novena['closing_prayer'] as Map<String, dynamic>?;
        if (closing != null) {
          final text = ShareImageService.paginateReading(
            closing['body'] as String,
            style: isStRita
                ? ShareReadingStyle.litanyStRita
                : ShareReadingStyle.litany,
          ).expand((page) => page).join(' ');
          expect(text, isNot(contains('[[')), reason: '${novena['id']} closing');
        }
        final thanks = novena['thanksgiving_section'] as Map<String, dynamic>?;
        if (thanks != null) {
          final text = ShareImageService.paginateReading(
            thanks['body'] as String,
            style: isStRita
                ? ShareReadingStyle.novenaThanksgiving
                : ShareReadingStyle.novena,
          ).expand((page) => page).join(' ');
          expect(text, isNot(contains('[[')), reason: '${novena['id']} thanksgiving');
        }
      }
    }
  });

  testWidgets('ShareActionButton opens one bottom sheet with text and image',
      (tester) async {
    final strings = AppStrings('en');
    var textShares = 0;
    var imageShares = 0;

    Future<void> pumpApp() => tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: ShareActionButton(
                strings: strings,
                onShareText: () => textShares++,
                onShareImage: () => imageShares++,
              ),
            ),
          ),
        );

    await pumpApp();
    expect(find.byIcon(Icons.share_outlined), findsOneWidget);
    expect(find.byIcon(Icons.image_outlined), findsNothing);

    await tester.tap(find.byIcon(Icons.share_outlined));
    await tester.pumpAndSettle();
    expect(find.text(strings.shareText), findsOneWidget);
    expect(find.text(strings.shareImage), findsOneWidget);

    await tester.tap(find.text(strings.shareText));
    await tester.pumpAndSettle();
    expect(textShares, 1);
    expect(imageShares, 0);

    await pumpApp();
    await tester.tap(find.byIcon(Icons.share_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.shareImage));
    await tester.pumpAndSettle();
    expect(textShares, 1);
    expect(imageShares, 1);
  });
}
