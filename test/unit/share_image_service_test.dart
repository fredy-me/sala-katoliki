import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salakatoliki/core/localization/app_strings.dart';
import 'package:salakatoliki/shared/services/share_image_service.dart';

const _pngSignature = [137, 80, 78, 71, 13, 10, 26, 10];

void main() {
  test('paginateLines keeps short text on one card', () {
    final pages = ShareImageService.paginateLines('Baba yetu, uliye mbinguni.');
    expect(pages, hasLength(1));
    expect(pages.single, contains('Baba yetu, uliye mbinguni.'));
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

  test('renderCards produces valid PNGs for both themes', () async {
    final content = ShareCardContent(
      title: 'Baba Yetu',
      eyebrow: 'Sala za Kawaida',
      body: 'Baba yetu, uliye mbinguni,\njina lako litukuzwe.',
      source: 'Traditional Catholic Prayer',
      sourceLabel: AppStrings.of('en').shareSource,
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

  test('renderCards paginates a long prayer across PNG pages', () async {
    final body = List<String>.generate(90, (i) => 'Mstari wa sala namba $i.')
        .join('\n');
    final cards = await ShareImageService.renderCards(
      ShareCardContent(title: 'Litania', body: body),
      brightness: Brightness.light,
      logo: null,
    );
    expect(cards.length, greaterThan(1));
    for (final card in cards) {
      expect(card.sublist(0, 8), _pngSignature);
    }
  });
}
