double _d(Object? v) => (v as num?)?.toDouble() ?? 0;
int _i(Object? v) => (v as num?)?.toInt() ?? 0;
Map<String, Object?> _m(Object? v) =>
    (v as Map?)?.cast<String, Object?>() ?? const {};

/// A graphics card, as probed by the engine.
final class Gpu {
  Gpu.fromJson(Map<String, Object?> json)
    : index = _i(json['index']),
      name = json['name'] as String? ?? '',
      vramGb = _d(json['vram_gb']),
      usableVramGb = _d(json['usable_vram_gb']),
      kernelPath = json['kernel_path'] as String? ?? '',
      backend = json['backend'] as String? ?? '';

  final int index;
  final String name;
  final double vramGb;
  final double usableVramGb;
  final String kernelPath;
  final String backend;
}

/// The hardware of this computer. Keeps the engine's JSON so it can be saved.
final class Hardware {
  Hardware.fromJson(this.json)
    : gpus = [
        for (final gpu in json['gpus'] as List? ?? const [])
          Gpu.fromJson(_m(gpu)),
      ],
      _cpu = _m(json['cpu']),
      _ram = _m(json['ram']);

  final Map<String, Object?> json;
  final List<Gpu> gpus;
  final Map<String, Object?> _cpu;
  final Map<String, Object?> _ram;

  String get cpuName => (_cpu['brand'] as String? ?? '')
      .replaceAll(RegExp(r'\(R\)|\(TM\)|CPU|@.*$'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  int get cpuCores => _i(_cpu['physical_cores']);
  int get performanceCores => _i(_cpu['perf_cores']);
  int get efficiencyCores => _i(_cpu['efficiency_cores']);
  double get l2Mb => _d(_cpu['l2_mb']);
  double get l3Mb => _d(_cpu['l3_mb']);
  String get cpuKernelPath => _cpu['kernel_path'] as String? ?? '';

  double get ramGb => _d(_ram['installed_gb'] ?? _ram['total_gb']);
  double get totalRamGb => _d(_ram['total_gb']);
  String? get ramType => switch (_ram['type']) {
    final String type when type != 'unknown' => type,
    _ => null,
  };
  int get ramSpeed => _i(_ram['speed_mts']);
  int get ramSticks => _i(_ram['sticks']);

  String? get gpuError => json['gpu_error'] as String?;

  Gpu? get primaryGpu {
    final index = json['primary_gpu'];
    if (index == null) return null;
    for (final gpu in gpus) {
      if (gpu.index == index) return gpu;
    }
    return null;
  }

  double get vramGb => primaryGpu?.vramGb ?? 0;
}

/// Measured memory speeds.
final class Benchmark {
  Benchmark.fromJson(this.json)
    : ramGbs = _d(_m(json['ram'])['read_gbs']),
      vramGbs = json['gpu'] == null ? null : _d(_m(json['gpu'])['vram_bw_gbs']),
      uploadGbs = json['gpu'] == null ? null : _d(_m(json['gpu'])['h2d_gbs']);

  final Map<String, Object?> json;
  final double ramGbs;
  final double? vramGbs;
  final double? uploadGbs;
}

/// A chat model the engine knows, with how it fits this computer.
final class ModelInfo {
  ModelInfo.fromJson(Map<String, Object?> json)
    : id = json['id'] as String? ?? '',
      name = json['name'] as String? ?? '',
      shortName = json['short'] as String? ?? json['name'] as String? ?? '',
      blurb = json['blurb'] as String? ?? '',
      runs = json['runs'] != false,
      supportsTools = json['tools'] != false,
      hasVision = json['vision'] == true,
      isBest = json['best'] == true,
      contextMax = (json['context_max'] as num?)?.toInt() ?? 32768,
      packId = _m(json['plan'])['pack'] as String?;

  final String id;
  final String name;
  final String shortName;
  final String blurb;
  final bool runs;
  final bool supportsTools;
  final bool hasVision;
  final bool isBest;

  /// The longest context that fits this computer.
  final int contextMax;

  /// The variant the engine recommends.
  final String? packId;
}

final class PlanWarning {
  PlanWarning.fromJson(Map<String, Object?> json)
    : isWarning = json['level'] == 'warn',
      title = json['title'] as String? ?? '',
      text = json['text'] as String? ?? '';

  final bool isWarning;
  final String title;
  final String text;
}

/// The engine's recommendation for this computer.
final class HardwarePlan {
  HardwarePlan.fromJson(this.json)
    : models = [
        for (final model in json['models'] as List? ?? const [])
          ModelInfo.fromJson(_m(model)),
      ],
      warnings = [
        for (final warning in json['warnings'] as List? ?? const [])
          PlanWarning.fromJson(_m(warning)),
      ],
      gpuClass = _m(json['tier'])['gpu_class'] as String? ?? 'cpu',
      headline = _m(json['tier'])['headline'] as String? ?? '',
      ramBudgetGb = _d(_m(json['budget'])['ram_budget_gb']);

  final Map<String, Object?> json;
  final List<ModelInfo> models;
  final List<PlanWarning> warnings;
  final String gpuClass;
  final String headline;
  final double ramBudgetGb;

  ModelInfo? modelById(String? id) {
    for (final model in models) {
      if (model.id == id) return model;
    }
    return null;
  }

  ModelInfo? get bestModel {
    for (final model in models) {
      if (model.isBest) return model;
    }
    return null;
  }
}
