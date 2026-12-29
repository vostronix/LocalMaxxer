import 'package:local_maxxer/barrel.dart';

/// Turns download states into what a [DownloadTile] shows. Used by the
/// models page and the welcome steps.
final class DownloadPresenter {
  const DownloadPresenter(this._app);

  final LocalMaxxerAppState _app;

  double? get _ram => _app.hardware?.ramGb;

  ModelTier? get tier => switch (_ram) {
    final ram? => ModelTier.forRam(ram),
    null => null,
  };

  DownloadTileData? build(ModelVariant variant, {bool showModel = false}) {
    final download = _app.downloads[variant.key];
    if (download == null) return null;
    final isActive =
        variant == _app.activeModel || variant == _app.activeImageVariant;
    final name = AppTexts.modelName(variant.model);
    return DownloadTileData(
      variant: variant,
      title: showModel ? '$name · ${variant.label}' : variant.label,
      subtitle: _subtitle(variant),
      badge: _isRecommended(variant) ? 'Recommended for this PC' : null,
      warning: download.isDone ? null : _warning(variant),
      status: _status(download),
      progress: switch (download.status) {
        .downloading || .checking || .verifying || .paused => download.progress,
        _ => null,
      },
      primaryLabel: switch (download.status) {
        .missing => 'Download',
        .paused => 'Resume',
        .error => 'Try again',
        .done when !variant.isCompanion && !isActive && _canUse(variant) =>
          'Use',
        _ => null,
      },
      canPause: download.status.isRunning && download.status != .preparing,
      canDelete: switch (download.status) {
        .done || .paused || .error => true,
        _ => false,
      },
      isSelected: isActive,
    );
  }

  /// Some notes already name the size.
  String _subtitle(ModelVariant variant) {
    final size = AppTexts.bytes(variant.totalBytes);
    return variant.note.contains(size)
        ? variant.note
        : '${variant.note} · $size';
  }

  bool _canUse(ModelVariant variant) =>
      variant.model != imageModelId || imageVariantVram.containsKey(variant.id);

  bool _isRecommended(ModelVariant variant) {
    final tier = this.tier;
    if (tier == null) return false;
    if (variant.model == imageModelId) return variant.id == tier.imageVariant;
    final best = tier.picks.first;
    return best.model == variant.model && best.variant == variant.id;
  }

  String? _warning(ModelVariant variant) {
    final ram = _ram;
    if (ram == null) return null;
    final vram = _app.hardware?.vramGb ?? 0;
    if (imageVariantVram[variant.id] case final needed?
        when variant.model == imageModelId && vram < needed) {
      return 'Needs a graphics card with $needed GB of memory.';
    }
    if (variant.model == deepSeekModelId && vram < 8) {
      return 'Needs a graphics card with 8 GB of memory.';
    }
    final pick = (model: variant.model, variant: variant.id);
    if (!ModelTier.all.any((tier) => tier.picks.contains(pick))) return null;
    final needed = ModelTier.ramNeeded(pick);
    return ram + 1 < needed
        ? 'Made for $needed GB of memory. This PC has ${ram.round()} GB.'
        : null;
  }

  String _status(DownloadState download) {
    final total = AppTexts.bytes(download.variant.totalBytes);
    final done = '${AppTexts.bytes(download.doneBytes)} of $total';
    return switch (download.status) {
      .missing => '',
      .downloading => [
        done,
        if (download.bytesPerSecond > 0) ...[
          '${AppTexts.bytes(download.bytesPerSecond)}/s',
          '${AppTexts.duration(_timeLeft(download))} left',
        ],
        ?download.note,
      ].join(' · '),
      .checking => 'Checking what is already there',
      .verifying => 'Verifying the files',
      .preparing => 'Preparing the model. This can take a few minutes.',
      .paused => 'Paused · $done',
      .done => 'Downloaded',
      .error => download.error ?? 'The download failed.',
    };
  }

  Duration _timeLeft(DownloadState download) => Duration(
    seconds:
        (download.variant.totalBytes - download.doneBytes) ~/
        download.bytesPerSecond,
  );
}
