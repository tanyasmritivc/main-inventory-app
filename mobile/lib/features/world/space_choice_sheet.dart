import 'package:flutter/material.dart';

import '../../core/appearance_controller.dart';
import '../../core/ui/native_presentation.dart';

/// Each row's result belongs to the caller's snapshot, even for duplicate names.
Future<int?> showSpaceChoices(
  BuildContext context, {
  required String title,
  required List<({int value, String name, String? detail})> choices,
  String? message,
}) async {
  if (usesNativePresentation) {
    final id = await showNativeChoices(
      context,
      title: title,
      message: message,
      textSizeFactor:
          (AppearanceScope.maybeOf(context)?.textSize ?? AppTextSize.standard)
              .factor,
      rows: [
        for (final choice in choices)
          {
            'id': choice.value.toString(),
            'title': choice.name,
            if (choice.detail != null) 'subtitle': choice.detail,
            'symbol': choice.value == -1 ? 'plus' : 'shippingbox',
          },
      ],
    );
    return id == null ? null : int.tryParse(id);
  }
  return showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheet) => ListView(
      shrinkWrap: true,
      children: [
        ListTile(
          title: Text(title),
          subtitle: message == null ? null : Text(message),
        ),
        for (final choice in choices)
          ListTile(
            title: Text(choice.name),
            subtitle: choice.detail == null ? null : Text(choice.detail!),
            onTap: () => Navigator.pop(sheet, choice.value),
          ),
        if (choices.isEmpty)
          TextButton(
            onPressed: () => Navigator.pop(sheet),
            child: const Text('Close'),
          ),
      ],
    ),
  );
}
