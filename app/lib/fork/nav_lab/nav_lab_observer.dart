// Copyright 2024 dsh-go contributors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

/// Navigation Lab Observer — tracks navigator push/pop/replace/remove for breadcrumbs.

import 'package:flutter/material.dart';

/// Singleton observer for navigation lab breadcrumbs.
class NavLabObserver extends NavigatorObserver {
  static final NavLabObserver _instance = NavLabObserver._internal();
  static NavLabObserver get instance => _instance;

  NavLabObserver._internal();

  final List<String> _breadcrumbs = [];
  int _stackDepth = 0;

  int get currentStackDepth => _stackDepth;
  List<String> get breadcrumbsList => List.unmodifiable(_breadcrumbs);

  String getBreadcrumbs() => _breadcrumbs.join(' > ');

  void clear() {
    _breadcrumbs.clear();
    _stackDepth = 0;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _stackDepth++;
    final name = route.settings.name ?? route.runtimeType.toString();
    _breadcrumbs.add('push:$name');
    _trim();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _stackDepth = (_stackDepth - 1).clamp(0, 100);
    final name = route.settings.name ?? route.runtimeType.toString();
    _breadcrumbs.add('pop:$name');
    _trim();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    _stackDepth = (_stackDepth - 1).clamp(0, 100);
    final name = route.settings.name ?? route.runtimeType.toString();
    _breadcrumbs.add('remove:$name');
    _trim();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    final newName = newRoute?.settings.name ?? newRoute?.runtimeType.toString() ?? 'unknown';
    final oldName = oldRoute?.settings.name ?? oldRoute?.runtimeType.toString() ?? 'unknown';
    _breadcrumbs.add('replace:$oldName->$newName');
    _trim();
  }

  void _trim() {
    // Keep last 50 breadcrumbs
    if (_breadcrumbs.length > 50) {
      _breadcrumbs.removeRange(0, _breadcrumbs.length - 50);
    }
  }
}

/// Provider for the NavLabObserver (Riverpod)
import 'package:flutter_riverpod/flutter_riverpod.dart';

final navLabObserverProvider = Provider<NavLabObserver>((ref) {
  return NavLabObserver.instance;
});