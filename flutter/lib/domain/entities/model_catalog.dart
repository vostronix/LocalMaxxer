import 'package:local_maxxer/barrel.dart';

/// Every model file LocalMaxxer can download, with its size and checksum.
/// Same list as `app/src/main/downloads.ts`.
const List<ModelVariant> modelCatalog = [
  ModelVariant(
    model: 'qwen4-35b-a3b',
    id: 'q4_k_m',
    label: 'Standard 4-bit',
    note: 'Q4_K_M from ggml-org',
    repo: 'ggml-org/Qwen4-35B-A3B-GGUF',
    revision: 'a13293c9b6e09d4a3d767b3f5cad8e0b8491eb11',
    dir: 'ggml-org-Q4_K_M',
    files: [
      ModelFile(
        path: 'Qwen4-35B-A3B-Q4_K_M-00001-of-00003.gguf',
        bytes: 10948032,
        sha256:
            '3541f3a49fa532033534566924d059f408365636fb0bb7e43743e3a1868e972c',
      ),
      ModelFile(
        path: 'Qwen4-35B-A3B-Q4_K_M-00002-of-00003.gguf',
        bytes: 27989660224,
        sha256:
            '5adee87dac6970b651dae0221d822f8ffbe99f3dbd49b9f654c750ae091a0634',
      ),
      ModelFile(
        path: 'Qwen4-35B-A3B-Q4_K_M-00003-of-00003.gguf',
        bytes: 4897230240,
        sha256:
            '70d8ede707bb6c36bdd91c3d728b76378e61a991177cdcc7b65bee70dde5f5e7',
      ),
    ],
  ),
  ModelVariant(
    model: 'qwen4-35b-a3b',
    id: 'ud_iq2_xxs',
    label: 'Compact 2-bit',
    note: 'UD-IQ2_XXS from Unsloth, made for 16 GB RAM',
    repo: 'unsloth/Qwen4-35B-A3B-GGUF',
    revision: '252c8a4e6592fd0e6e9a603f0230eb55eddcbe5c',
    dir: 'unsloth-UD-IQ2_XXS',
    files: [
      ModelFile(
        path: 'UD-IQ2_XXS/Qwen4-35B-A3B-UD-IQ2_XXS-00001-of-00002.gguf',
        bytes: 11876524128,
        sha256:
            'a3279790ac5ed52479275f9d7877f473f98261620541184d51a46d4414e2cc3b',
      ),
      ModelFile(
        path: 'UD-IQ2_XXS/Qwen4-35B-A3B-UD-IQ2_XXS-00002-of-00002.gguf',
        bytes: 11520258240,
        sha256:
            '419b93856e79a6f2338160d98d3b6b75042c57786af92c3010405b7b808dc4b4',
      ),
    ],
  ),
  ModelVariant(
    model: 'qwen4-35b-a3b',
    id: 'ud_q5_k_m',
    label: 'High 5-bit',
    note: 'UD-Q5_K_M from Unsloth, made for 32 GB RAM',
    repo: 'unsloth/Qwen4-35B-A3B-GGUF',
    revision: '3260a77d6f04ad2a5b227b1915b6a1d148140fad',
    dir: 'unsloth-UD-Q5_K_M',
    files: [
      ModelFile(
        path: 'UD-Q5_K_M/Qwen4-35B-A3B-UD-Q5_K_M-00001-of-00002.gguf',
        bytes: 27017822816,
        sha256:
            'c771c1adb2327a9948a272853e727b2e416a2e8f05b1f2dd4dfc73a9cb05db5d',
      ),
      ModelFile(
        path: 'UD-Q5_K_M/Qwen4-35B-A3B-UD-Q5_K_M-00002-of-00002.gguf',
        bytes: 15360344256,
        sha256:
            '936673997e4764f046df6db5b59875c26b2b7cd0dfeb4e369458b02bb9c2f25e',
      ),
    ],
  ),
  ModelVariant(
    model: 'qwen4-35b-a3b',
    id: 'q8_0',
    label: 'Near-lossless 8-bit',
    note: 'Q8_0 from ggml-org, made for 64 GB RAM',
    repo: 'ggml-org/Qwen4-35B-A3B-GGUF',
    revision: 'a13293c9b6e09d4a3d767b3f5cad8e0b8491eb11',
    dir: 'ggml-org-Q8_0',
    files: [
      ModelFile(
        path: 'Qwen4-35B-A3B-Q8_0-00001-of-00003.gguf',
        bytes: 10948032,
        sha256:
            'b03df4acf9c15005f646f0fe5800e08f6612d8e91542037c5efec740752afe97',
      ),
      ModelFile(
        path: 'Qwen4-35B-A3B-Q8_0-00002-of-00003.gguf',
        bytes: 42619392576,
        sha256:
            '3c4409015f3c39342f41797094ba5d0789c4001c8cf5ad0162292f9737146ff7',
      ),
      ModelFile(
        path: 'Qwen4-35B-A3B-Q8_0-00003-of-00003.gguf',
        bytes: 6373625248,
        sha256:
            '1711040e2f336c3772a028c25efd184327278ee07461ae4f2e913da883f15a8d',
      ),
    ],
  ),
  ModelVariant(
    model: 'whisper',
    id: 'base',
    label: 'Whisper Base',
    note: '148 MB · fastest, good for clear speech',
    repo: 'ggerganov/whisper.cpp',
    revision: '5359861c739e955e79d9a303bcbc70fb988958b1',
    dir: 'base',
    files: [
      ModelFile(
        path: 'ggml-base.bin',
        bytes: 147951465,
        sha256:
            '60ed5bc3dd14eea856493d334349b405782ddcaf0028d4b5df4088345fba2efe',
      ),
    ],
  ),
  ModelVariant(
    model: 'whisper',
    id: 'small',
    label: 'Whisper Small',
    note: '488 MB · more accurate, still quick',
    repo: 'ggerganov/whisper.cpp',
    revision: '5359861c739e955e79d9a303bcbc70fb988958b1',
    dir: 'small',
    files: [
      ModelFile(
        path: 'ggml-small.bin',
        bytes: 487601967,
        sha256:
            '1be3a9b2063867b937e64e2ec7483364a79917e157fa98c5d94b5c1fffea987b',
      ),
    ],
  ),
  ModelVariant(
    model: 'whisper',
    id: 'turbo',
    label: 'Whisper Large v3 Turbo',
    note: '574 MB · most accurate, slower on CPU',
    repo: 'ggerganov/whisper.cpp',
    revision: '5359861c739e955e79d9a303bcbc70fb988958b1',
    dir: 'turbo',
    files: [
      ModelFile(
        path: 'ggml-large-v3-turbo-q5_0.bin',
        bytes: 574041195,
        sha256:
            '394221709cd5ad1f40c46e6031ca61bce88931e6e088c188294c6d5a55ffa7e2',
      ),
    ],
  ),
  ModelVariant(
    model: 'lfm2.5-8b-a1b',
    id: 'LiquidAI-Q4_K_M',
    label: 'Q4_K_M · 4-bit',
    note: 'Q4_K_M from LiquidAI · 5.2 GB',
    repo: 'LiquidAI/LFM2.5-8B-A1B-GGUF',
    revision: '49c14831707011e64d70b2ebd8462ba08d608434',
    dir: 'LiquidAI-Q4_K_M',
    files: [
      ModelFile(
        path: 'LFM2.5-8B-A1B-Q4_K_M.gguf',
        bytes: 5155564768,
        sha256:
            '4923ec14f06b968b74d663e5949867d2d9c3bf13a20b8be1a9f9af39989b2bb0',
      ),
    ],
  ),
  ModelVariant(
    model: 'qwen4-35b-a3b',
    id: 'turbo',
    label: 'Turbo drafter',
    note: '790 MB · speculative drafter (DFlash2)',
    repo: 'RadixArk/Qwen4-35B-A3B-Dflash2',
    revision: '162f0a55c9d0649a91eaf7d4514df15f6c5c95c8',
    dir: 'turbo',
    isDrafter: true,
    files: [
      ModelFile(
        path: 'config.json',
        bytes: 2072,
        sha256:
            '62812584d0cb5a1824a8141d7996cd546a97df952fe785a8e6e0c07e96a0801f',
      ),
      ModelFile(
        path: 'model.safetensors',
        bytes: 790326352,
        sha256:
            '50dd263ecee4e8e8ec26c1a7c3d3b9630450305483c35cad2f4b60cb7ad3dc9d',
      ),
    ],
  ),
  ModelVariant(
    model: 'qwen4-35b-a3b',
    id: 'vision',
    label: 'Vision',
    note: '614 MB · lets Qwen 4 see images',
    repo: 'ggml-org/Qwen4-35B-A3B-GGUF',
    revision: 'a13293c9b6e09d4a3d767b3f5cad8e0b8491eb11',
    dir: 'vision',
    isVision: true,
    files: [
      ModelFile(
        path: 'mmproj-Qwen4-35B-A3B-Q8_0.gguf',
        bytes: 614194208,
        sha256:
            'a9a7a9f782a7865bf7df063814d0c7914d4c726979c397f9bcad7bd8a79cc491',
      ),
    ],
  ),
  ModelVariant(
    model: 'qwen-image-2.1-turbo',
    id: 'dit',
    label: 'Image model · 4-bit',
    note: '4.2 GB · Qwen-Image-2.1 Turbo, made for 8 GB graphics cards',
    repo: 'unsloth/Qwen-Image-2.1-Turbo-GGUF',
    revision: 'bd53e520a64472adaff780da0b2f2d7eb1605e30',
    dir: 'dit',
    files: [
      ModelFile(
        path: 'qwen-image-2.1-turbo-Q4_K_M.gguf',
        bytes: 4199565120,
        sha256:
            '8940e8b522af886e0c0f5afddf720e82dd223cb9a43580b5f61c4d740452ac20',
      ),
    ],
  ),
  ModelVariant(
    model: 'qwen-image-2.1-turbo',
    id: 'dit-q8',
    label: 'Image model · 8-bit',
    note: '7.6 GB · Qwen-Image-2.1 Turbo, sharper, for 12 GB graphics cards',
    repo: 'unsloth/Qwen-Image-2.1-Turbo-GGUF',
    revision: 'bd53e520a64472adaff780da0b2f2d7eb1605e30',
    dir: 'dit-q8',
    files: [
      ModelFile(
        path: 'qwen-image-2.1-turbo-Q8_0.gguf',
        bytes: 7640860480,
        sha256:
            '399d2ddc3636f36456e2f5bfa57187da4e38721bc046430317f42a9eab5b1712',
      ),
    ],
  ),
  ModelVariant(
    model: 'qwen-image-2.1-turbo',
    id: 'te',
    label: 'Prompt reader',
    note: '5.0 GB · Qwen3-VL 8B, 4-bit',
    repo: 'unsloth/Qwen3-VL-8B-Instruct-GGUF',
    revision: 'b93a7ee713758252c555be4210c00540df954dc2',
    dir: 'te',
    files: [
      ModelFile(
        path: 'Qwen3-VL-8B-Instruct-Q4_K_M.gguf',
        bytes: 5027785568,
        sha256:
            '108e7ff92b78eefd3db4741885104acba514255c11b617d3c7b197a5f46efe89',
      ),
    ],
  ),
  ModelVariant(
    model: 'qwen-image-2.1-turbo',
    id: 'vae',
    label: 'Image decoder',
    note: '676 MB · turns the result into pixels',
    repo: 'unsloth/Qwen-Image-2.1-FP8',
    revision: 'bb21a8ba7f0371c19ad1f72c82a5e8fc10f39939',
    dir: 'vae',
    files: [
      ModelFile(
        path: 'vae/qwen_image_2.1_vae_bf16.safetensors',
        bytes: 675508656,
        sha256:
            '71879ffd5321e6d10c3c87513e2b474b1252efa7f3dec2969214a9bf06a6dd5c',
      ),
    ],
  ),
  ModelVariant(
    model: 'kokoro',
    id: 'v1',
    label: 'Narrator voices',
    note: '340 MB · US and UK, male and female, for videos',
    repo: 'hexgrad/Kokoro-82M',
    revision: 'f3ff3571791e39611d31c381e3a41a3af07b4987',
    dir: 'v1',
    files: [
      ModelFile(
        path: 'kokoro-v1_0.pth',
        bytes: 327212226,
        sha256:
            '496dba118d1a58f5f3db2efc88dbdc216e0483fc89fe6e47ee1f2c53f18ad1e4',
      ),
      ModelFile(
        path: 'voices/am_michael.pt',
        bytes: 523435,
        sha256:
            '9a443b79a4b22489a5b0ab7c651a0bcd1a30bef675c28333f06971abbd47bd37',
      ),
      ModelFile(
        path: 'voices/af_heart.pt',
        bytes: 523425,
        sha256:
            '0ab5709b8ffab19bfd849cd11d98f75b60af7733253ad0d67b12382a102cb4ff',
      ),
      ModelFile(
        path: 'voices/bm_george.pt',
        bytes: 523430,
        sha256:
            'f1bc812213dc59774769e5c80004b13eeb79bd78130b11b2d7f934542dab811b',
      ),
      ModelFile(
        path: 'voices/bf_emma.pt',
        bytes: 523420,
        sha256:
            'd0a423deabf4a52b4f49318c51742c54e21bb89bbbe9a12141e7758ddb5da701',
      ),
      ModelFile(
        path: 'us_gold.json',
        bytes: 3000469,
        sha256:
            'dc414872a49a28ae6c141463d502fd945f3b2fde040484fdc47d00cc4612686f',
        url: 'https://raw.githubusercontent.com/hexgrad/misaki/fba1236595f2d2bf21d414ba6e57d25256afada3/misaki/data/us_gold.json',
      ),
      ModelFile(
        path: 'us_silver.json',
        bytes: 3099517,
        sha256:
            'de8f67be911bb6c659187b4a65fd966b6a30e56350e0f790d763210b053ac475',
        url: 'https://raw.githubusercontent.com/hexgrad/misaki/fba1236595f2d2bf21d414ba6e57d25256afada3/misaki/data/us_silver.json',
      ),
      ModelFile(
        path: 'gb_gold.json',
        bytes: 2838552,
        sha256:
            '29e62f4b60261c88f7f3c2c7811ca3825978948090b72d2b27d565b729282f71',
        url: 'https://raw.githubusercontent.com/hexgrad/misaki/fba1236595f2d2bf21d414ba6e57d25256afada3/misaki/data/gb_gold.json',
      ),
      ModelFile(
        path: 'gb_silver.json',
        bytes: 3663898,
        sha256:
            '48131e2d92ccc41655f4543e87e0f938e71463eb5a54be7f0693bb712ebb6bce',
        url: 'https://raw.githubusercontent.com/hexgrad/misaki/fba1236595f2d2bf21d414ba6e57d25256afada3/misaki/data/gb_silver.json',
      ),
    ],
  ),
  ModelVariant(
    model: 'deepseek-v4.1-flash',
    id: 'ud_iq1_s',
    label: 'UD-IQ1_S',
    note: 'UD-IQ1_S from Unsloth',
    repo: 'unsloth/DeepSeek-V4.1-Flash-1214-GGUF',
    revision: 'd84dcdef7b153330554f89c54070152486b12b8f',
    dir: 'unsloth-UD-IQ1_S',
    after: 'deepseek',
    spareBytes: 6000000000,
    files: [
      ModelFile(
        path: 'starts.bin',
        bytes: 74201784,
        sha256:
            '25a4240aed4f814383e6d98f2b7b6832f22f7f4d0618924c78e797c77a85ceb3',
        url: 'https://github.com/LocalMaxxer/LocalMaxxer/releases/download/v0.3.0/deepseek-v4.1-flash-starts.bin',
      ),
      ModelFile(
        path: 'standins.bin',
        bytes: 708771840,
        sha256:
            'e6bbd2464a29f26971c7a973a436104425282833c0231edeb4e0a3dbde5f05ce',
        url: 'https://github.com/LocalMaxxer/LocalMaxxer/releases/download/v0.3.0/deepseek-v4.1-flash-standins.bin',
      ),
      ModelFile(
        path: 'drafter.bin',
        bytes: 2139521024,
        sha256:
            'c004f05a7b42c60f64a940122ba08bc460556b40178c2e9c3d5a02f814d5e167',
        url: 'https://github.com/LocalMaxxer/LocalMaxxer/releases/download/v0.3.0/deepseek-v4.1-flash-drafter.bin',
      ),
      ModelFile(
        path: 'UD-IQ1_S/DeepSeek-V4.1-Flash-1214-UD-IQ1_S-00001-of-00005.gguf',
        bytes: 5782365,
        sha256:
            'db57d7c49eae10aeb69c8b15ebfe103716b22e8bebe247de19456f3396f8c6e8',
      ),
      ModelFile(
        path: 'UD-IQ1_S/DeepSeek-V4.1-Flash-1214-UD-IQ1_S-00002-of-00005.gguf',
        bytes: 49120285760,
        sha256:
            'ca57e3c3ff9bb4181b349c55e8da6ccba8ee25fa8ae5366801a3c35d227a95c5',
      ),
      ModelFile(
        path: 'UD-IQ1_S/DeepSeek-V4.1-Flash-1214-UD-IQ1_S-00003-of-00005.gguf',
        bytes: 48899707968,
        sha256:
            'dc2afbeda2a6ffc1fa8a214efd8517c7f0a709885e1ae9cd8357dc29183231ce',
      ),
      ModelFile(
        path: 'UD-IQ1_S/DeepSeek-V4.1-Flash-1214-UD-IQ1_S-00004-of-00005.gguf',
        bytes: 24358546240,
        sha256:
            '389ee98fcaa99d103585c9bd869b8fbf9469b968697466a9b74333a79948481c',
      ),
      ModelFile(
        path: 'UD-IQ1_S/DeepSeek-V4.1-Flash-1214-UD-IQ1_S-00005-of-00005.gguf',
        bytes: 110595290592,
        sha256:
            '64315411878314acf0910127e2c8693ad854d37517953218bf9570ac8bff5371',
      ),
    ],
  ),
];
