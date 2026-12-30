import 'package:flutter_edge_ai/flutter_edge_ai.dart' as ai;
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

import 'description_engine.dart';
import 'description_models.dart';

/// [DescriptionEngine] on Google's LiteRT-LM.
class LiteRtEngine implements DescriptionEngine {
  // Started on first use, so phones that cannot run it never load it.
  Future<void>? _started;
  Future<void> _start() => _started ??= ai.FlutterEdgeAi.initialize(
      inferenceEngines: const [LiteRtLmEngine()]);

  ai.CancelToken? _cancel;

  ai.InferenceInstallationBuilder _install(DescriptionModel model) =>
      ai.FlutterEdgeAi.installModel(
        modelType: switch (model.family) {
          ModelFamily.qwen => ai.ModelType.qwen,
          ModelFamily.gemma4 => ai.ModelType.gemma4,
        },
        fileType: ai.ModelFileType.litertlm,
      ).fromNetwork(model.url, expectedSize: model.bytes);

  @override
  Future<bool> isInstalled(DescriptionModel model) async {
    await _start();
    return ai.FlutterEdgeAi.isModelInstalled(model.fileName);
  }

  @override
  Future<void> download(
      DescriptionModel model, void Function(int percent) onProgress) async {
    await _start();
    final cancel = _cancel = ai.CancelToken();
    try {
      await _install(model)
          .withProgress(onProgress)
          .withCancelToken(cancel)
          .install();
    } catch (e) {
      if (cancel.isCancelled) throw DownloadCancelled();
      rethrow;
    }
  }

  @override
  void cancelDownload() => _cancel?.cancel('Cancelled by the user');

  @override
  Future<void> delete(DescriptionModel model) async {
    await _start();
    await ai.FlutterEdgeAi.uninstallModel(model.fileName);
  }

  @override
  Stream<String> write(DescriptionModel model, String prompt) async* {
    await _start();
    // Installing a file that is already there only makes it the active one.
    await _install(model).install();
    final loaded = await ai.FlutterEdgeAi.getActiveModel(maxTokens: 1024);
    try {
      final chat = await loaded.openChat(temperature: 0.2, topK: 20);
      await chat.addQueryChunk(ai.Message.text(text: prompt, isUser: true));
      final reply = StringBuffer();
      await for (final part in chat.generateChatResponseAsync()) {
        if (part is ai.TextResponse) {
          reply.write(part.token);
          yield reply.toString();
        }
      }
    } finally {
      // The model holds well over a gigabyte of memory.
      await loaded.close();
    }
  }
}
