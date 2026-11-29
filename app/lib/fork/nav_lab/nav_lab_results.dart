// Copyright 2024 dsh-go contributors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

/// Navigation Lab Results — device info, build metadata, and result export.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'nav_lab_observer.dart';

/// Collects device and build metadata for the lab report.
class NavLabDeviceInfo {
  final String deviceModel;
  final String androidVersion;
  final String flutterVersion;
  final String buildMode;
  final bool forkSkills;
  final bool enableImpeller;
  final String buildNumber;

  const NavLabDeviceInfo({
    required this.deviceModel,
    required this.androidVersion,
    required this.flutterVersion,
    required this.buildMode,
    required this.forkSkills,
    required this.enableImpeller,
    required this.buildNumber,
  });

  Map<String, String> toMap() => {
    'deviceModel': deviceModel,
    'androidVersion': androidVersion,
    'flutterVersion': flutterVersion,
    'buildMode': buildMode,
    'forkSkills': forkSkills.toString(),
    'enableImpeller': enableImpeller.toString(),
    'buildNumber': buildNumber,
  };

  @override
  String toString() => toMap().entries.map((e) => '${e.key}=${e.value}').join(', ');
}

/// Collects device info from platform channels and build config.
Future<NavLabDeviceInfo> collectDeviceInfo() async {
  String deviceModel = 'unknown';
  String androidVersion = 'unknown';
  bool enableImpeller = false;

  try {
    // Try to get device info from platform channel
    final channel = const MethodChannel('dsh-go/device_info');
    final result = await channel.invokeMethod<Map<dynamic, dynamic>>('getDeviceInfo');
    if (result != null) {
      deviceModel = result['model']?.toString() ?? 'unknown';
      androidVersion = result['androidVersion']?.toString() ?? 'unknown';
      enableImpeller = result['enableImpeller'] == true;
    }
  } catch (_) {
    // Platform channel not available, use defaults
  }

  // Get Flutter version from build config
  String flutterVersion = const String.fromEnvironment('FLUTTER_VERSION', defaultValue: 'unknown');
  String buildMode = kReleaseMode ? 'release' : (kProfileMode ? 'profile' : 'debug');
  String buildNumber = const String.fromEnvironment('BUILD_NUMBER', defaultValue: 'unknown');
  bool forkSkills = const bool.fromEnvironment('FORK_SKILLS', defaultValue: false);

  // Check for Impeller in AndroidManifest meta-data
  // This is a compile-time check; runtime detection would need platform channel
  enableImpeller = const bool.fromEnvironment('ENABLE_IMPELLER', defaultValue: false);

  return NavLabDeviceInfo(
    deviceModel: deviceModel,
    androidVersion: androidVersion,
    flutterVersion: flutterVersion,
    buildMode: buildMode,
    forkSkills: forkSkills,
    enableImpeller: enableImpeller,
    buildNumber: buildNumber,
  );
}

/// Exports all lab results including device info and variant results.
Future<String> exportLabResults() async {
  final prefs = await SharedPreferences.getInstance();
  final deviceInfo = await collectDeviceInfo();

  final buffer = StringBuffer();
  buffer.writeln('=== Navigation Lab Full Report ===');
  buffer.writeln('');
  buffer.writeln('--- Device & Build Info ---');
  buffer.writeln('Device Model: ${deviceInfo.deviceModel}');
  buffer.writeln('Android Version: ${deviceInfo.androidVersion}');
  buffer.writeln('Flutter Version: ${deviceInfo.flutterVersion}');
  buffer.writeln('Build Mode: ${deviceInfo.buildMode}');
  buffer.writeln('Build Number: ${deviceInfo.buildNumber}');
  buffer.writeln('FORK_SKILLS: ${deviceInfo.forkSkills}');
  buffer.writeln('Enable Impeller: ${deviceInfo.enableImpeller}');
  buffer.writeln('');
  buffer.writeln('--- Variant Results ---');
  buffer.writeln('Variant | Status | ClosedBy | StackBefore | StackAfter | CanPop | Breadcrumbs');
  buffer.writeln('--------|--------|----------|-------------|------------|--------|------------');

  for (int i = 1; i <= 11; i++) {
    final key = 'lab:V$i';
    final value = prefs.getString(key);
    if (value != null) {
      final parts = value.split(':');
      if (parts.length >= 2) {
        buffer.writeln(
          'V$i | ${parts[0].padRight(6)} | ${parts[1].padRight(8)} | '
          '${(parts.length > 2 ? parts[2] : '0').padRight(11)} | '
          '${(parts.length > 3 ? parts[3] : '0').padRight(10)} | '
          '${(parts.length > 4 ? parts[4] : 'false').padRight(6)} | '
          '${parts.length > 5 ? parts[5] : ''}',
        );
      }
    } else {
      buffer.writeln('V$i | untested | - | - | - | - | -');
    }
  }

  buffer.writeln('');
  buffer.writeln('--- Navigator Breadcrumbs ---');
  buffer.writeln(NavLabObserver.instance.getBreadcrumbs());

  return buffer.toString();
}

/// Clears all lab results from SharedPreferences.
Future<void> clearLabResults() async {
  final prefs = await SharedPreferences.getInstance();
  for (int i = 1; i <= 11; i++) {
    await prefs.remove('lab:V$i');
  }
  await prefs.remove('lab:results_copy');
  NavLabObserver.instance.clear();
}