import 'package:flutter/material.dart';

import '../../core/localization/app_strings.dart';

enum ShareOption { text, image }

class ShareActionButton extends StatelessWidget {
  const ShareActionButton({
    required this.strings,
    required this.onShareText,
    required this.onShareImage,
    super.key,
  });

  final AppStrings strings;
  final VoidCallback onShareText;
  final VoidCallback onShareImage;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: strings.shareTitle,
      onPressed: () => _openSheet(context),
      icon: const Icon(Icons.share_outlined),
    );
  }

  Future<void> _openSheet(BuildContext context) async {
    final choice = await showShareOptionsSheet(context, strings);
    if (!context.mounted || choice == null) {
      return;
    }
    switch (choice) {
      case ShareOption.text:
        onShareText();
      case ShareOption.image:
        onShareImage();
    }
  }
}

Future<ShareOption?> showShareOptionsSheet(
  BuildContext context,
  AppStrings strings,
) {
  final theme = Theme.of(context);
  return showModalBottomSheet<ShareOption>(
    context: context,
    backgroundColor: theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final sheetTheme = Theme.of(sheetContext);
      final labelStyle = sheetTheme.textTheme.bodyLarge?.copyWith(
        color: sheetTheme.colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      );
      final iconColor = sheetTheme.colorScheme.primary;

      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: sheetTheme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  strings.shareTitle,
                  style: sheetTheme.textTheme.titleMedium,
                ),
              ),
            ),
            ListTile(
              leading: Icon(Icons.description_outlined, color: iconColor),
              title: Text(strings.shareText, style: labelStyle),
              onTap: () => Navigator.of(sheetContext).pop(ShareOption.text),
            ),
            ListTile(
              leading: Icon(Icons.image_outlined, color: iconColor),
              title: Text(strings.shareImage, style: labelStyle),
              onTap: () => Navigator.of(sheetContext).pop(ShareOption.image),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}
