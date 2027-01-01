import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../model/field.dart';

/// Everything kept on the phone for one user.
typedef FarmRecords = ({List<Map<String, dynamic>> scans, List<Field> fields});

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

  /// Changes entries in a saved scan's record, such as its field. A null value
  /// removes the entry. Returns false if the scan isn't on this phone.
  Future<bool> updateRecord(
          String userId, String id, Map<String, Object?> changes) =>
      _inTurn(() async {
        final file = await _scanFile(userId, id);
        if (!await file.exists()) return false;
        final scan = await _read(file);
        final record = {...scan['record'] as Map<String, dynamic>, ...changes}
          ..removeWhere((_, value) => value == null);
        final image = scan['image'] as Map<String, dynamic>;
        await _replace(file, {
          ...scan,
          'record': record,
          'image': {...image, 'file_name': p.basename(image['file_name'])},
        });
        _changes.add(null);
        return true;
      });

  // Kept outside `scans/`, where every JSON file is a scan.
  Future<File> _fieldsFile(String userId) async => File(p.join(
      (await _baseDirectory()).path, 'fields', '${p.basename(userId)}.json'));

  /// A user's fields, by name.
  Future<List<Field>> fields(String userId) async {
    final file = await _fieldsFile(userId);
    if (!await file.exists()) return [];
    try {
      return [
        for (final json in jsonDecode(await file.readAsString()) as List)
          Field.fromJson(json as Map<String, dynamic>)
      ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } catch (_) {
      // Keep the damaged file: the next change would otherwise write over it.
      await file.rename('${file.path}.damaged');
      return [];
    }
  }

  /// Adds [field], or replaces the one with the same id.
  Future<void> saveField(String userId, Field field) => _changeFields(
      userId,
      (all) => all
        ..removeWhere((f) => f.id == field.id)
        ..add(field));

  /// Removes a field. Its scans are kept.
  Future<void> deleteField(String userId, String id) =>
      _changeFields(userId, (all) => all..removeWhere((f) => f.id == id));

  Future<void> _changeFields(
          String userId, List<Field> Function(List<Field>) change) =>
      _inTurn(() async {
        final all = change(await fields(userId));
        final file = await _fieldsFile(userId);
        await file.parent.create(recursive: true);
        await _replace(file, [for (final f in all) f.toJson()]);
        _changes.add(null);
      });

  /// Writes a whole file, so a crash can't leave a half-written one.
  Future<void> _replace(File file, Object json) async {
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(jsonEncode(json, toEncodable: _encode),
        flush: true);
    await temp.rename(file.path);
  }

  /// Runs changes one after another, so that none overwrites another.
  Future<T> _inTurn<T>(Future<T> Function() change) {
    final result = _queue.then((_) => change());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _queue = Future.value();

  /// The user's scans and fields now, and again after every change.
  Stream<FarmRecords> watchRecords(String userId) => watch(userId)
      .asyncMap((scans) async => (scans: scans, fields: await fields(userId)));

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
    for (final field in await fields(fromUserId)) {
      await saveField(toUserId, field);
      await deleteField(fromUserId, field.id);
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
