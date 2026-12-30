import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'description_engine.dart';

/// Downloads one large file and carries on from where it stopped: after a lost
/// connection, a cancelled app or a restart of the phone. Hugging Face answers
/// range requests, so nothing already downloaded is fetched twice.
///
/// The library's own downloader starts again from zero on these files.
class ModelDownload {
  ModelDownload(
      {this.newClient = http.Client.new,
      this.stall = const Duration(seconds: 30),
      this.wait = const Duration(seconds: 3)});

  final http.Client Function() newClient;

  /// Silence after which the connection is taken as lost.
  final Duration stall, wait;

  /// Tries in a row that bring nothing before giving up.
  static const maxEmptyTries = 5;

  http.Client? _client;
  var _cancelled = false;

  /// The unfinished part of [target].
  static File partOf(File target) => File('${target.path}.part');

  static Future<int> downloadedBytes(File target) async {
    final part = partOf(target);
    return await part.exists() ? part.length() : 0;
  }

  /// Fills [target] with the [bytes] long file at [url]. Throws
  /// [DownloadCancelled] after [cancel], which also removes the part.
  Future<void> fetch(Uri url, File target, int bytes,
      void Function(int percent) onProgress) async {
    _cancelled = false;
    final part = partOf(target);
    await target.parent.create(recursive: true);
    var have = await downloadedBytes(target);
    if (have > bytes) {
      await part.delete();
      have = 0;
    }
    var emptyTries = 0;
    while (have < bytes) {
      onProgress(have * 100 ~/ bytes);
      final before = have;
      Object? problem;
      try {
        await _attempt(url, part, have, bytes, onProgress);
      } catch (e) {
        problem = e;
      }
      have = await part.exists() ? await part.length() : 0;
      if (_cancelled) {
        if (await part.exists()) await part.delete();
        throw DownloadCancelled();
      }
      // A full disk will not fix itself.
      if (problem is FileSystemException) throw problem;
      if (have > bytes) {
        await part.delete();
        throw const HttpException('The file is larger than expected');
      }
      emptyTries = have > before ? 0 : emptyTries + 1;
      if (have < bytes) {
        if (emptyTries >= maxEmptyTries) {
          throw problem ?? const HttpException('No data received');
        }
        await Future<void>.delayed(wait);
      }
    }
    await part.rename(target.path);
    onProgress(100);
  }

  Future<void> _attempt(Uri url, File part, int have, int bytes,
      void Function(int percent) onProgress) async {
    final client = _client = newClient();
    RandomAccessFile? out;
    try {
      final request = http.Request('GET', url);
      if (have > 0) request.headers['range'] = 'bytes=$have-';
      final response = await client.send(request).timeout(stall);
      // 200 means the server ignored the range and sends the whole file.
      final resumed = response.statusCode == 206;
      if (!resumed && response.statusCode != 200) {
        throw HttpException('Server answered ${response.statusCode}');
      }
      var received = resumed ? have : 0;
      var shown = -1;
      out = await part.open(mode: resumed ? FileMode.append : FileMode.write);
      await for (final chunk in response.stream.timeout(stall)) {
        if (_cancelled) throw DownloadCancelled();
        await out.writeFrom(chunk);
        received += chunk.length;
        final percent = received * 100 ~/ bytes;
        if (percent != shown && percent < 100) onProgress(shown = percent);
      }
    } finally {
      await out?.close();
      client.close();
    }
  }

  void cancel() {
    _cancelled = true;
    _client?.close();
  }
}
