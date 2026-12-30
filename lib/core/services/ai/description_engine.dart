import 'description_models.dart';

/// Runs the language model. The screens only know this, so the engine can be
/// swapped.
abstract class DescriptionEngine {
  Future<bool> isInstalled(DescriptionModel model);

  /// How much of an unfinished download is already on the phone.
  Future<int> downloadedBytes(DescriptionModel model);

  /// Downloads the model, carrying on from an unfinished download. [onProgress]
  /// counts from 0 to 100. Throws [DownloadCancelled] after [cancelDownload].
  Future<void> download(
      DescriptionModel model, void Function(int percent) onProgress);
  void cancelDownload();
  Future<void> delete(DescriptionModel model);

  /// The reply so far, growing as the model writes it.
  Stream<String> write(DescriptionModel model, String prompt);
}

class DownloadCancelled implements Exception {}
