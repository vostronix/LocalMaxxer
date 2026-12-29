import 'package:local_maxxer/barrel.dart';

/// A model that can be downloaded, with its progress.
@immutable
final class DownloadTileData {
  const DownloadTileData({
    required this.variant,
    required this.title,
    required this.subtitle,
    required this.status,
    this.badge,
    this.warning,
    this.progress,
    this.primaryLabel,
    this.canPause = false,
    this.canDelete = false,
    this.isSelected = false,
  });

  /// Handed back to the callbacks. Not shown.
  final ModelVariant variant;
  final String title;
  final String subtitle;
  final String status;
  final String? badge;
  final String? warning;
  final double? progress;

  /// The label of the main button, or `null` for none.
  final String? primaryLabel;
  final bool canPause;
  final bool canDelete;
  final bool isSelected;
}

class DownloadTile extends StatelessWidget {
  const DownloadTile({
    super.key,
    required this.data,
    required this.onPrimary,
    this.onPause,
    this.onDelete,
  });

  final DownloadTileData data;
  final VoidCallback onPrimary;
  final VoidCallback? onPause;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final muted = context.texts.bodySmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
    );
    return Padding(
      padding: .all(context.spacing.l),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: context.spacing.s,
        children: [
          Row(
            spacing: context.spacing.s,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Wrap(
                      spacing: context.spacing.s,
                      crossAxisAlignment: .center,
                      children: [
                        Text(data.title, style: context.texts.titleSmall),
                        if (data.badge case final badge?)
                          Text(
                            badge,
                            style: context.texts.labelMedium?.copyWith(
                              color: context.colors.accentText,
                            ),
                          ),
                      ],
                    ),
                    Text(data.subtitle, style: muted),
                  ],
                ),
              ),
              if (data.canPause)
                IconButton(icon: const Icon(Icons.pause), onPressed: onPause),
              if (data.canDelete && onDelete != null)
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: AppTexts.delete,
                  onPressed: onDelete,
                ),
              if (data.isSelected)
                Icon(Icons.check_circle, color: context.scheme.primary),
              if (data.primaryLabel case final label?)
                OutlinedButton(onPressed: onPrimary, child: Text(label)),
            ],
          ),
          if (data.progress case final progress?)
            LinearProgressIndicator(value: progress),
          if (data.status.isNotEmpty) Text(data.status, style: muted),
          if (data.warning case final warning?)
            Text(
              warning,
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.warning,
              ),
            ),
        ],
      ),
    );
  }
}
