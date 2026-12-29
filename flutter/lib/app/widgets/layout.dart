import 'package:local_maxxer/barrel.dart';

/// A scrolling page whose content doesn't get too wide.
class PageList extends StatelessWidget {
  const PageList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: .all(context.spacing.xl),
    child: Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: context.sizes.contentWidth),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: context.spacing.xl,
          children: children,
        ),
      ),
    ),
  );
}

/// A card with a title above it.
class Section extends StatelessWidget {
  const Section({
    super.key,
    required this.title,
    required this.children,
    this.description,
    this.trailing,
  });

  final String title;
  final String? description;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    spacing: context.spacing.s,
    children: [
      Row(
        children: [
          Expanded(child: Text(title, style: context.texts.titleSmall)),
          ?trailing,
        ],
      ),
      if (description case final description?)
        Text(
          description,
          style: context.texts.bodySmall?.copyWith(
            color: context.scheme.onSurfaceVariant,
          ),
        ),
      if (children.isNotEmpty)
        Card(
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const Divider(),
                child,
              ],
            ],
          ),
        ),
    ],
  );
}

/// An input with its name above it.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      spacing: context.spacing.xs,
      children: [
        Text(
          label,
          style: context.texts.bodySmall?.copyWith(
            color: context.scheme.onSurfaceVariant,
          ),
        ),
        child,
      ],
    ),
  );
}

/// What a page shows when it has nothing to list.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon,
    this.action,
  });

  final IconData? icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: .all(context.spacing.xl),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: context.sizes.dialogWidth),
        child: Column(
          spacing: context.spacing.m,
          children: [
            if (icon == null)
              Logo(size: context.sizes.logoL)
            else
              Icon(
                icon,
                size: context.sizes.logoL,
                color: context.scheme.onSurfaceVariant,
              ),
            Text(title, style: context.texts.titleLarge, textAlign: .center),
            Text(
              message,
              textAlign: .center,
              style: context.texts.bodyMedium?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
            ?action,
          ],
        ),
      ),
    ),
  );
}

class SmallSpinner extends StatelessWidget {
  const SmallSpinner({super.key, this.value});

  final double? value;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: context.sizes.spinner,
    child: CircularProgressIndicator(
      value: value,
      strokeWidth: context.sizes.stroke,
    ),
  );
}
