import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/core/services/ai/description_engine.dart';
import 'package:padizdoctor/core/services/ai/model_download.dart';

void main() {
  final content = List.generate(100000, (i) => i % 251);
  late Directory folder;
  late ServerSocket server;
  late File target;

  /// The range each request asked for.
  final asked = <String?>[];

  /// How many bytes each request gets before the connection drops.
  var chunks = <int>[];

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('download');
    target = File('${folder.path}/models/a.bin');
    asked.clear();
    chunks = [];
    // A plain socket, so a connection can be cut in the middle of the body.
    server = await ServerSocket.bind('127.0.0.1', 0);
    server.listen((socket) async {
      final request = StringBuffer();
      await for (final data in socket) {
        request.write(String.fromCharCodes(data));
        if (request.toString().contains('\r\n\r\n')) break;
      }
      final range = RegExp(r'range: (bytes=(\d+)-)', caseSensitive: false)
          .firstMatch(request.toString());
      asked.add(range?.group(1));
      final from = range == null ? 0 : int.parse(range.group(2)!);
      final send = chunks.isEmpty ? content.length : chunks.removeAt(0);
      socket.write('HTTP/1.1 ${range == null ? 200 : 206} OK\r\n'
          'content-length: ${content.length - from}\r\n'
          'connection: close\r\n\r\n');
      socket.add(content.sublist(from, (from + send).clamp(0, content.length)));
      await socket.flush();
      socket.destroy();
    });
  });

  tearDown(() async {
    await server.close();
    await folder.delete(recursive: true);
  });

  Uri url() => Uri.parse('http://127.0.0.1:${server.port}/a.bin');
  ModelDownload download() => ModelDownload(wait: Duration.zero);

  test('carries on after the connection drops', () async {
    chunks = [30000, 30000];
    final seen = <int>[];
    await download().fetch(url(), target, content.length, seen.add);
    expect(await target.readAsBytes(), content);
    expect(asked, [null, 'bytes=30000-', 'bytes=60000-']);
    // The percentage never goes back.
    expect(seen, [...seen]..sort());
    expect(seen.last, 100);
  });

  test('a later try starts where the last one gave up', () async {
    chunks = [40000, 0, 0, 0, 0, 0];
    await expectLater(download().fetch(url(), target, content.length, (_) {}),
        throwsA(anything));
    expect(await ModelDownload.downloadedBytes(target), 40000);
    asked.clear();
    await download().fetch(url(), target, content.length, (_) {});
    expect(asked, ['bytes=40000-']);
    expect(await target.readAsBytes(), content);
  });

  test('cancel stops and removes the part', () async {
    chunks = [50000, 0, 0, 0, 0, 0];
    final loader = download();
    await expectLater(
        loader.fetch(url(), target, content.length, (percent) {
          if (percent > 0) loader.cancel();
        }),
        throwsA(isA<DownloadCancelled>()));
    expect(await ModelDownload.downloadedBytes(target), 0);
    expect(await target.exists(), isFalse);
  });
}
