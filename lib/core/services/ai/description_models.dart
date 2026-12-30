import 'phone_spec.dart';

enum ModelFamily { qwen, gemma4 }

/// A language model the app can download. All are Apache 2.0 and need no
/// account to download.
class DescriptionModel {
  final String id, name, url;
  final ModelFamily family;
  final int bytes;

  /// Least memory a phone must report. Phones report less than the number on
  /// the box, so these sit below 6, 8 and 12 GB.
  final int minRamBytes;
  const DescriptionModel(
      {required this.id,
      required this.name,
      required this.family,
      required this.url,
      required this.bytes,
      required this.minRamBytes});

  String get fileName => url.split('/').last;
  String get sizeText => '${(bytes / 1e9).toStringAsFixed(1)} GB';
}

const _hf = 'https://huggingface.co/litert-community';

/// Smallest first.
const descriptionModels = [
  DescriptionModel(
      id: 'qwen2.5-1.5b',
      name: 'Qwen 2.5 1.5B',
      family: ModelFamily.qwen,
      url: '$_hf/Qwen2.5-1.5B-Instruct/resolve/'
          '60257f9f1d00ca1f24cc5ce3b829b4139be1ca2b/'
          'Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm',
      bytes: 1597922856,
      minRamBytes: 5200000000),
  DescriptionModel(
      id: 'gemma-4-e2b',
      name: 'Gemma 4 E2B',
      family: ModelFamily.gemma4,
      url: '$_hf/gemma-4-E2B-it-litert-lm/resolve/'
          'c6a1202a829ddd234650c1adaebfa7215c935c8b/gemma-4-E2B-it.litertlm',
      bytes: 2481831936,
      minRamBytes: 7200000000),
  DescriptionModel(
      id: 'gemma-4-e4b',
      name: 'Gemma 4 E4B',
      family: ModelFamily.gemma4,
      url: '$_hf/gemma-4-E4B-it-litert-lm/resolve/'
          'b36a48015f01c40eb6f973fc4dd3b7e67d1f734e/gemma-4-E4B-it.litertlm',
      bytes: 3486040064,
      minRamBytes: 10800000000),
];

/// The models this phone can run, smallest first. The last one is suggested.
List<DescriptionModel> modelsFor(PhoneSpec phone) => [
      if (phone.canRunModels)
        for (final model in descriptionModels)
          if (phone.ramBytes >= model.minRamBytes) model
    ];

/// Room to keep free on top of the model file.
const spareBytes = 500000000;
