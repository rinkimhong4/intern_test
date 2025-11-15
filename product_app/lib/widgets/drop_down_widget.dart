import 'package:flutter/material.dart';

enum MenuAction { previewPdf, printPdf, exportCsv }

class DropDownWidget extends StatelessWidget {
  final Widget icon;
  final Color? backgroundColor;
  final ValueChanged<MenuAction>? onSelected;

  const DropDownWidget({
    super.key,
    this.icon = const Icon(Icons.more_vert),
    this.backgroundColor,
    this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopupMenuButton<MenuAction>(
      icon: icon,
      color: backgroundColor ?? Colors.white,
      onSelected: (value) => onSelected?.call(value),
      itemBuilder: (context) {
        return [
          PopupMenuItem<MenuAction>(
            value: MenuAction.previewPdf,
            child: Row(
              children: [
                Icon(Icons.visibility, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Text('Preview PDF', style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          PopupMenuDivider(),
          PopupMenuItem<MenuAction>(
            value: MenuAction.printPdf,
            child: Row(
              children: [
                Icon(Icons.picture_as_pdf, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Text('Download PDF', style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          PopupMenuDivider(),
          PopupMenuItem<MenuAction>(
            value: MenuAction.exportCsv,
            child: Row(
              children: [
                Icon(Icons.file_copy, color: theme.colorScheme.primary),
                SizedBox(width: 10),
                Text('Export CSV', style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ];
      },
    );
  }
}
