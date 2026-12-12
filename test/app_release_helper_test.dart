import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orthodox_app/core/services/app_release_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.orthodox.app/app_info');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    AppReleaseHelper().resetCachedBuildNumberForTest();
  });

  test('fallback currentBuildNumber stays in sync with pubspec.yaml version', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version:\s*\d+\.\d+\.\d+\+(\d+)', multiLine: true)
        .firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec.yaml must declare version: X.Y.Z+BUILD');
    final pubspecBuild = int.parse(match!.group(1)!);
    expect(AppReleaseHelper.currentBuildNumber, pubspecBuild);
  });

  test('getInstalledBuildNumber reads live native PackageManager versionCode', () async {
    AppReleaseHelper().resetCachedBuildNumberForTest();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getAppVersionInfo') {
        return <String, dynamic>{'versionCode': 99, 'versionName': '9.9.9'};
      }
      return null;
    });

    final build = await AppReleaseHelper().getInstalledBuildNumber();
    expect(build, 99);
  });

  test('getInstalledBuildNumber falls back cleanly when native channel unavailable', () async {
    AppReleaseHelper().resetCachedBuildNumberForTest();
    final build = await AppReleaseHelper().getInstalledBuildNumber();
    expect(build, AppReleaseHelper.currentBuildNumber);
  });

  test('shouldShowUpdate handles equal, older, dismissed, and forceUpdate cases', () {
    expect(
      AppReleaseHelper.shouldShowUpdate(
        installedBuildNumber: 44,
        latestVersionCode: 44,
        forceUpdate: true,
        dismissedVersionCode: 0,
      ),
      isFalse,
    );
    expect(
      AppReleaseHelper.shouldShowUpdate(
        installedBuildNumber: 44,
        latestVersionCode: 43,
        forceUpdate: true,
        dismissedVersionCode: 0,
      ),
      isFalse,
    );
    expect(
      AppReleaseHelper.shouldShowUpdate(
        installedBuildNumber: 43,
        latestVersionCode: 44,
        forceUpdate: false,
        dismissedVersionCode: 0,
      ),
      isTrue,
    );
    expect(
      AppReleaseHelper.shouldShowUpdate(
        installedBuildNumber: 43,
        latestVersionCode: 44,
        forceUpdate: false,
        dismissedVersionCode: 44,
      ),
      isFalse,
    );
    expect(
      AppReleaseHelper.shouldShowUpdate(
        installedBuildNumber: 43,
        latestVersionCode: 44,
        forceUpdate: true,
        dismissedVersionCode: 44,
      ),
      isTrue,
    );
  });
}
