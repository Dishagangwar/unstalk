import 'package:flutter/material.dart';
import '../native/native_bridge.dart';
import '../theme/app_theme.dart';

/// Explains, in plain words, what the accessibility permission does BEFORE
/// sending the user to Android's settings. (Required for Google Play, and the
/// right thing to do for a privacy-sensitive permission.)
Future<void> showAccessibilityDisclosure(BuildContext context) async {
  final agreed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFFF7F2FF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Allow Unstalk to notice searches?',
        style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
      ),
      content: const Text(
        'Unstalk uses Android’s Accessibility service to watch only '
        'Instagram search. When you type a username from your list, or tap '
        'it in the search results, it shows a gentle pause.\n\n'
        '• It does not read your feed, messages or comments.\n'
        '• It stores and sends nothing from Instagram.\n'
        '• Your list stays on this device.\n\n'
        'Next, find “Unstalk” in Accessibility settings and turn it on.',
        style: TextStyle(color: AppColors.ink, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Not now'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Open settings'),
        ),
      ],
    ),
  );
  if (agreed == true) {
    await NativeBridge.openAccessibilitySettings();
  }
}
