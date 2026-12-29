import 'package:local_maxxer/barrel.dart';

/// A button that opens a menu with [choices].
class ChoiceMenu<T> extends StatelessWidget {
  const ChoiceMenu({
    super.key,
    required this.label,
    required this.choices,
    required this.onSelected,
    this.icon,
    this.tooltip,
    this.isActive = false,
    this.closeOnSelect = true,
  });

  final String label;
  final IconData? icon;
  final String? tooltip;

  /// Highlights the button.
  final bool isActive;
  final bool closeOnSelect;
  final List<ChoiceData<T>> choices;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final choice in choices)
        MenuItemButton(
          closeOnActivate: closeOnSelect,
          leadingIcon: Icon(
            Icons.check,
            size: context.sizes.iconS,
            color: choice.isSelected
                ? context.scheme.primary
                : Colors.transparent,
          ),
          onPressed: () => onSelected(choice.value),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: context.sizes.menuWidth),
            child: Padding(
              padding: .symmetric(vertical: context.spacing.xs),
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Text(choice.label),
                  if (choice.detail case final detail?)
                    Text(
                      detail,
                      style: context.texts.bodySmall?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
    ],
    builder: (context, controller, _) => ActionPill(
      label: label,
      icon: icon,
      tooltip: tooltip,
      isActive: isActive,
      hasMenu: true,
      onPressed: () =>
          controller.isOpen ? controller.close() : controller.open(),
    ),
  );
}

/// A small button for the row under a text field.
class ActionPill extends StatelessWidget {
  const ActionPill({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.tooltip,
    this.isActive = false,
    this.hasMenu = false,
  });

  final String label;
  final IconData? icon;
  final String? tooltip;
  final bool isActive;
  final bool hasMenu;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? context.scheme.onPrimaryContainer
        : context.scheme.onSurfaceVariant;
    final button = TextButton(
      style: TextButton.styleFrom(
        foregroundColor: color,
        backgroundColor: isActive ? context.scheme.primaryContainer : null,
        padding: .symmetric(
          horizontal: context.spacing.s,
          vertical: context.spacing.s,
        ),
        minimumSize: Size.zero,
        textStyle: context.texts.labelMedium,
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: .min,
        spacing: context.spacing.xs,
        children: [
          if (icon != null) Icon(icon, size: context.sizes.iconS),
          Flexible(child: Text(label, overflow: .ellipsis, maxLines: 1)),
          if (hasMenu) Icon(Icons.expand_more, size: context.sizes.iconS),
        ],
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}
