import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Keeps scans and their photos on the phone, so saving needs no server.
///
/// Each scan is two files under `scans/<userId>/`: `<id>.json` and a photo.
/// Loaded scans use the same field names as the Firestore documents, so the
/// screens can show local and older cloud scans side by side.
class LocalScanStore {
  LocalScanStore({Future<Directory> Function()? baseDirectory})
      : _baseDirectory = baseDirectory ?? getApplicationDocumentsDirectory;

  static final LocalScanStore instance = LocalScanStore();

  final Future<Directory> Function() _baseDirectory;
  final _changes = StreamController<void>.broadcast();

  Future<Directory> _userDir(String userId) async => Directory(
      p.join((await _baseDirectory()).path, 'scans', p.basename(userId)));

  Future<File> _scanFile(String userId, String id) async =>
      File(p.join((await _userDir(userId)).path, '${p.basename(id)}.json'));

  /// Saves one scan. [scan] holds `record`, `image`, `results` and
  /// `suggestions`. The photo is written first, so a saved scan always has one.
  Future<void> save({
    required String userId,
    required String id,
    required Map<String, dynamic> scan,
    required Uint8List photo,
    String photoExtension = 'jpg',
  }) async {
    final file = await _scanFile(userId, id);
    await file.parent.create(recursive: true);
    final photoName = '${p.basename(id)}.${p.basename(photoExtension)}';
    final photoFile = File(p.join(file.parent.path, photoName));
    final temp = File('${file.path}.tmp');
    try {
      await photoFile.writeAsBytes(photo, flush: true);
      // Only the file name is stored: iOS can move the app's folder on update.
      final image = {...scan['image'] as Map, 'file_name': photoName};
      await temp.writeAsString(
        jsonEncode({...scan, 'image': image}, toEncodable: _encode),
        flush: true,
      );
      // Renaming last means a crash can't leave a half-written scan.
      await temp.rename(file.path);
    } catch (_) {
      if (await temp.exists()) await temp.delete();
      if (await photoFile.exists()) await photoFile.delete();
      rethrow;
    }
    _changes.add(null);
  }

  Future<Map<String, dynamic>?> load(String userId, String id) async {
    final file = await _scanFile(userId, id);
    return await file.exists() ? _read(file) : null;
  }

  /// All of a user's scans, newest first. Unreadable files are skipped.
  Future<List<Map<String, dynamic>>> loadAll(String userId) async {
    final dir = await _userDir(userId);
    if (!await dir.exists()) return [];
    final scans = <Map<String, dynamic>>[];
    await for (final entry in dir.list()) {
      if (entry is! File || !entry.path.endsWith('.json')) continue;
      try {
        scans.add(await _read(entry));
      } catch (_) {}
    }
    scans.sort((a, b) => (b['record']['timestamp'] as Timestamp)
        .compareTo(a['record']['timestamp'] as Timestamp));
    return scans;
  }

  /// The space a user's scans and photos take up.
  Future<int> bytes(String userId) async {
    final dir = await _userDir(userId);
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final entry in dir.list()) {
      if (entry is File) total += await entry.length();
    }
    return total;
  }

  /// Emits the user's scans now, and again after every save or delete.
  Stream<List<Map<String, dynamic>>> watch(String userId) {
    late final StreamController<List<Map<String, dynamic>>> controller;
    StreamSubscription<void>? subscription;
    Future<void> emit() async {
      try {
        final scans = await loadAll(userId);
        if (!controller.isClosed) controller.add(scans);
      } catch (e, s) {
        if (!controller.isClosed) controller.addError(e, s);
      }
    }

    controller = StreamController(
      onListen: () {
        subscription = _changes.stream.listen((_) => emit());
        emit();
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }

  /// Deletes a scan and its photo. Returns false if it isn't on this phone.
  Future<bool> delete(String userId, String id) async {
    final file = await _scanFile(userId, id);
    if (!await file.exists()) return false;
    final photoPath = (await _read(file))['image']['file_name'] as String;
    await file.delete();
    final photo = File(photoPath);
    if (await photo.exists()) await photo.delete();
    _changes.add(null);
    return true;
  }

  /// Moves every scan from one user to another, such as a guest's to the
  /// account they just signed in to. Returns how many were moved.
  Future<int> moveAll(String fromUserId, String toUserId) async {
    var moved = 0;
    for (final scan in await loadAll(fromUserId)) {
      final record = scan['record'] as Map<String, dynamic>;
      final image = scan['image'] as Map<String, dynamic>;
      final photo = File(image['file_name'] as String);
      final id = p.basenameWithoutExtension(photo.path);
      if (!await photo.exists()) continue;
      // The old copy goes only after the new one is saved.
      await save(
        userId: toUserId,
        id: id,
        scan: {
          ...scan,
          'record': {...record, 'user_id': toUserId},
        },
        photo: await photo.readAsBytes(),
        photoExtension: p.extension(photo.path).replaceFirst('.', ''),
      );
      await delete(fromUserId, id);
      moved++;
    }
    return moved;
  }

  static Object? _encode(Object? value) => value is Timestamp
      ? {'_timestamp_us': value.microsecondsSinceEpoch}
      : throw JsonUnsupportedObjectError(value);

  Future<Map<String, dynamic>> _read(File file) async {
    final scan = jsonDecode(
      await file.readAsString(),
      reviver: (_, value) => value is Map && value['_timestamp_us'] is int
          ? Timestamp.fromMicrosecondsSinceEpoch(value['_timestamp_us'])
          : value,
    ) as Map<String, dynamic>;
    final image = scan['image'] as Map<String, dynamic>;
    image['file_name'] =
        p.join(file.parent.path, p.basename(image['file_name'] as String));
    return scan;
  }
}
