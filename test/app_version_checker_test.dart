import 'package:flutter_test/flutter_test.dart';
import 'package:srigiri/models/force_update_model.dart';
import 'package:srigiri/utils/app_version_checker.dart';

/// The update screen must appear only when the installed app is OLDER than the server's version.
void main() {
  ForceUpdateModel config(String current, {String min = '1.0.0'}) =>
      ForceUpdateModel.fromJson({'current_version': current, 'min_supported_version': min, 'is_force_update': 1});

  bool requiredFor(String installed, ForceUpdateModel c) {
    AppVersionChecker.currentAppVersion = installed;
    return AppVersionChecker.isUpdateRequired(c);
  }

  test('older app → update required', () {
    expect(requiredFor('1.0.0', config('1.1.0')), isTrue);
    expect(requiredFor('1.1.0', config('1.1.1')), isTrue);
  });

  test('same version → no update screen', () {
    expect(requiredFor('1.1.1', config('1.1.1')), isFalse);
  });

  test('newer app than the server setting → never blocked', () {
    expect(requiredFor('1.1.1', config('1.0.0')), isFalse);
    expect(requiredFor('1.2.0', config('1.1.1')), isFalse);
  });

  test('below min_supported_version → update required', () {
    expect(requiredFor('1.0.5', config('1.0.0', min: '1.1.0')), isTrue);
  });

  test('version could not be read → never blocked', () {
    expect(requiredFor('0.0.0', config('9.9.9')), isFalse);
  });
}
