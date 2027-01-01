import '../../l10n/tr.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/disease_info.dart';
import '../../utils/padi_library.dart';
import 'description_engine.dart';
import 'description_models.dart';
import 'description_prompt.dart';
import 'litert_engine.dart';
import 'phone_spec.dart';

/// The app's one place for AI descriptions: what this phone can run, the
/// model that is downloaded, and what it has written.
class Descriptions extends ChangeNotifier {
  Descriptions(this.engine, {Future<PhoneSpec?> Function()? readPhone})
      : _readPhone = readPhone ?? PhoneSpec.read;

  static Descriptions instance = Descriptions(LiteRtEngine());

  static const _key = 'description_model';

  final DescriptionEngine engine;
  final Future<PhoneSpec?> Function() _readPhone;

  PhoneSpec? phone;

  /// Null until the model is downloaded.
  DescriptionModel? installed;

  var _starting = false;

  /// The model being downloaded, and how far it is.
  DescriptionModel? downloading;
  int percent = 0;
  String? error;

  /// The id under which an answer to a question is written.
  static const answer = 'answer';

  /// The question that [written] holds the answer to.
  String? question;

  /// Text written since the app started, by disease id or [answer].
  final written = <String, String>{};
  String? writing;

  List<DescriptionModel> get choices =>
      phone == null ? const [] : modelsFor(phone!);

  /// The smallest model writes Malay that cannot be understood.
  bool get canExplain =>
      !(appLanguage == AppLanguage.ms && installed?.family == ModelFamily.qwen);

  Future<void>? _loaded;
  Future<void> load() => _loaded ??= _load();

  Future<void> _load() async {
    phone = await _readPhone();
    if (choices.isNotEmpty) {
      try {
        final id = (await SharedPreferences.getInstance()).getString(_key);
        for (final model in choices) {
          if (model.id == id && await engine.isInstalled(model)) {
            installed = model;
          }
        }
      } catch (e) {
        debugPrint('Could not check the description model: $e');
      }
    }
    notifyListeners();
  }

  Future<void> download(DescriptionModel model) async {
    if (downloading != null || _starting) return;
    _starting = true;
    error = null;
    // A new phone reading, as free space changes.
    phone = await _readPhone() ?? phone;
    // What an earlier try left behind does not need room again.
    final needed =
        model.bytes + spareBytes - await engine.downloadedBytes(model);
    if (phone != null && phone!.freeBytes < needed) {
      error = tr('Not enough free space. Free up about {n} GB and try again.',
          {'n': ((needed - phone!.freeBytes) / 1e9).toStringAsFixed(1)});
      _starting = false;
      notifyListeners();
      return;
    }
    _starting = false;
    downloading = model;
    percent = 0;
    notifyListeners();
    try {
      await engine.download(model, (p) {
        percent = p;
        notifyListeners();
      });
      final old = installed;
      installed = model;
      written.clear();
      await (await SharedPreferences.getInstance()).setString(_key, model.id);
      // Only one model is kept, to save space.
      if (old != null && old.id != model.id) await engine.delete(old);
    } on DownloadCancelled {
      // Nothing to report.
    } catch (e) {
      debugPrint('Model download failed: $e');
      error = tr('The download stopped. Check your internet, then tap download '
          'again. It carries on from where it stopped.');
    }
    downloading = null;
    notifyListeners();
  }

  void cancelDownload() => engine.cancelDownload();

  /// Drops what was written, such as after the language changes.
  void forget() {
    written.clear();
    question = null;
    error = null;
    notifyListeners();
  }

  Future<void> delete() async {
    final model = installed;
    if (model == null || writing != null) return;
    error = null;
    try {
      await engine.delete(model);
      installed = null;
      written.clear();
      await (await SharedPreferences.getInstance()).remove(_key);
    } catch (e) {
      debugPrint('Could not delete the model: $e');
      error = tr('Could not delete the model.');
    }
    notifyListeners();
  }

  /// Writes a description of [guide] into [written]. One at a time.
  Future<void> write(DiseaseGuide guide) =>
      _write(guide.id, descriptionPrompt(guide));

  /// Answers [asked] from [pages] into [written], under [answer].
  Future<void> ask(String asked, List<LibraryPage> pages) async {
    if (installed == null || writing != null || pages.isEmpty) return;
    question = asked;
    await _write(answer, questionPrompt(asked, pages));
  }

  Future<void> _write(String id, String prompt) async {
    final model = installed;
    if (model == null || writing != null) return;
    writing = id;
    error = null;
    written.remove(id);
    notifyListeners();
    try {
      final language = appLanguage;
      await for (final text in engine.write(model, prompt)) {
        // The language may be changed while the model is still writing.
        if (language != appLanguage) continue;
        written[id] = text;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Writing with the AI failed: $e');
      written.remove(id);
      error = tr('The AI could not write it. Close other apps and try again.');
    }
    writing = null;
    notifyListeners();
  }
}
