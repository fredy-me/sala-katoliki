import 'package:flutter/material.dart';

import '../../core/localization/app_strings.dart';

class ShareActionButtons extends StatelessWidget {
  const ShareActionButtons({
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: strings.shareText,
          onPressed: onShareText,
          icon: const Icon(Icons.share_outlined),
        ),
        IconButton(
          tooltip: strings.shareImage,
          onPressed: onShareImage,
          icon: const Icon(Icons.image_outlined),
        ),
      ],
    );
  }
}
