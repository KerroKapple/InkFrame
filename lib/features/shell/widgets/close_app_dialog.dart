import 'package:flutter/material.dart';

import '../../../l10n/l10n_x.dart';
import '../../../theme/app_theme.dart';

Future<bool> confirmAppClose(BuildContext? context, int count) async {
  if (context == null || !context.mounted || Navigator.maybeOf(context) == null) {
    return true;
  }
  final answer = await showDialog<bool>(
    context: context,
    barrierColor: context.inkColors.scrim,
    builder: (ctx) => AlertDialog(
      backgroundColor: ctx.inkColors.surface2,
      title: Text(ctx.l10n.closeAppTitle),
      content: Text(ctx.l10n.closeAppWarning(count)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(ctx.l10n.closeAppAnyway),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(ctx.l10n.closeAppKeepOpen),
        ),
      ],
    ),
  );
  return answer == true;
}
