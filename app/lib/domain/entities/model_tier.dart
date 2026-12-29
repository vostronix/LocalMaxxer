const qwenModelId = 'qwen4-35b-a3b';
const deepSeekModelId = 'deepseek-v4.1-flash';
const lfmModelId = 'lfm2.5-8b-a1b';
const imageModelId = 'qwen-image-2.1-turbo';

/// A model and the variant of it that is meant for a tier.
typedef ModelPick = ({String model, String variant});

/// Which models suit an amount of RAM.
final class ModelTier {
  const ModelTier({
    required this.ramGb,
    required this.picks,
    required this.imageVariant,
  });

  final int ramGb;
  final List<ModelPick> picks;
  final String imageVariant;

  static const _deepSeek = (model: deepSeekModelId, variant: 'ud_iq1_s');
  static const _lfm = (model: lfmModelId, variant: 'LiquidAI-Q4_K_M');

  static const all = [
    ModelTier(
      ramGb: 128,
      picks: [(model: qwenModelId, variant: 'q8_0'), _deepSeek, _lfm],
      imageVariant: 'dit-q8',
    ),
    ModelTier(
      ramGb: 64,
      picks: [(model: qwenModelId, variant: 'q8_0'), _deepSeek, _lfm],
      imageVariant: 'dit-q8',
    ),
    ModelTier(
      ramGb: 32,
      picks: [(model: qwenModelId, variant: 'ud_q5_k_m'), _deepSeek, _lfm],
      imageVariant: 'dit-q8',
    ),
    ModelTier(
      ramGb: 24,
      picks: [(model: qwenModelId, variant: 'q4_k_m'), _deepSeek, _lfm],
      imageVariant: 'dit',
    ),
    ModelTier(
      ramGb: 16,
      picks: [(model: qwenModelId, variant: 'ud_iq2_xxs'), _deepSeek, _lfm],
      imageVariant: 'dit',
    ),
    ModelTier(ramGb: 8, picks: [_lfm], imageVariant: 'dit'),
  ];

  /// The tier of a computer with [ramGb]. Firmware hides a bit of the RAM,
  /// so 15.4 GB still counts as 16.
  static ModelTier forRam(double ramGb) =>
      all.firstWhere((tier) => ramGb + 1 >= tier.ramGb, orElse: () => all.last);

  /// The least RAM that [pick] is meant for.
  static int ramNeeded(ModelPick pick) => all
      .where((tier) => tier.picks.contains(pick))
      .map((tier) => tier.ramGb)
      .fold(all.first.ramGb, (least, ram) => ram < least ? ram : least);
}

/// Graphics memory an image model variant needs, in GB.
const imageVariantVram = {'dit': 6, 'dit-q8': 10};
