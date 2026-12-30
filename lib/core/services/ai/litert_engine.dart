import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart' as ai;
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:path_provider/path_provider.dart';

import 'description_engine.dart';
import 'description_models.dart';
import 'model_download.dart';

/// [DescriptionEngine] on Google's LiteRT-LM.
class LiteRtEngine implements DescriptionEngine {
  // Started on first use, so phones that cannot run it never load it.
  Future<void>? _started;
  Future<void> _start() => _started ??= ai.FlutterEdgeAi.initialize(
      inferenceEngines: const [LiteRtLmEngine()]);

  final _download = ModelDownload();
  static const _phone = MethodChannel('padizdoctor/phone');

  Future<File> _file(DescriptionModel model) async => File(
      '${(await getApplicationSupportDirectory()).path}/models/${model.fileName}');

  @override
  Future<bool> isInstalled(DescriptionModel model) async {
    final file = await _file(model);
    return await file.exists() && await file.length() == model.bytes;
  }

  @override
  Future<int> downloadedBytes(DescriptionModel model) async =>
      ModelDownload.downloadedBytes(await _file(model));

  @override
  Future<void> download(
      DescriptionModel model, void Function(int percent) onProgress) async {
    // A dimmed screen slows or stops the download on many phones.
    await _keepScreenOn(true);
    try {
      await _download.fetch(
          Uri.parse(model.url), await _file(model), model.bytes, onProgress);
    } finally {
      await _keepScreenOn(false);
    }
  }

  Future<void> _keepScreenOn(bool on) async {
    try {
      await _phone.invokeMethod('keepScreenOn', on);
    } on MissingPluginException {
      // Not Android.
    }
  }

  @override
  void cancelDownload() => _download.cancel();

  @override
  Future<void> delete(DescriptionModel model) async {
    await _start();
    if (await ai.FlutterEdgeAi.isModelInstalled(model.fileName)) {
      await ai.FlutterEdgeAi.uninstallModel(model.fileName);
    }
    // The library leaves a file it did not download.
    final file = await _file(model);
    for (final each in [file, ModelDownload.partOf(file)]) {
      if (await each.exists()) await each.delete();
    }
  }

  @override
  Stream<String> write(DescriptionModel model, String prompt) async* {
    await _start();
    // Tells the library where the file is, and makes it the active model.
    await ai.FlutterEdgeAi.installModel(
      modelType: switch (model.family) {
        ModelFamily.qwen => ai.ModelType.qwen,
        ModelFamily.gemma4 => ai.ModelType.gemma4,
      },
      fileType: ai.ModelFileType.litertlm,
    ).fromFile((await _file(model)).path).install();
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
