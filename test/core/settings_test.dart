import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/features/user/screens/my_profile.dart';

void main() {
  test('says how much is stored on the phone', () {
    expect(storedScans(0, 0), 'No scans yet.');
    expect(storedScans(1, 100), '1 scan, under 1 MB. Saved here only.');
    expect(storedScans(7, 9 * 1024 * 1024), '7 scans, 9 MB. Saved here only.');
  });
}
