// Copyright 2024 dsh-go contributors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

/// Navigation Lab — systematic black screen isolation for Personal Skills.
/// Hidden behind FORK_SKILLS. Access via Settings → "ทดสอบการนำทาง" (next to AI summarization test).
///
/// Variants V1–V11 isolate: route type, keyboard, PopScope, navigator, dialog, sheet, insets,
/// real SkillCreatePage (no AI), production SkillCreatePage, control page, inline form.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/l10n.dart';
import '../../state/app_icons.dart';
import '../skills/skill_create_page.dart';
import '../skills/skill_provider.dart';
import '../skills/skill_model.dart';
import '../skills/skill_storage.dart';
import 'nav_lab_variants.dart';
import 'nav_lab_observer.dart';

/// Entry point for the Navigation Lab.
class NavLabPage extends ConsumerStatefulWidget {
  const NavLabPage({super.key});

  @override
  ConsumerState<NavLabPage> createState() => _NavLabPageState();
}

class _NavLabPageState extends ConsumerState<NavLabPage> {
  late final List<_NavLabVariant> _variants;
  final Map<int, _VariantResult> _results = {};

  @override
  void initState() {
    super.initState();
    _variants = _buildVariants();
    _loadResults();
  }

  List<_NavLabVariant> _buildVariants() {
    return [
      _NavLabVariant(
        id: 1,
        title: 'V1',
        description: 'MaterialPageRoute ธรรมดา (Scaffold เปล่า)',
        builder: (context) => const _V1PlainRoute(),
        expectedNavigator: 'push',
      ),
      _NavLabVariant(
        id: 2,
        title: 'V2',
        description: 'V1 + TextField โฟกัสอัตโนมัติ (คีย์บอร์ดเปิด)',
        builder: (context) => const _V2WithKeyboard(),
        expectedNavigator: 'push',
      ),
      _NavLabVariant(
        id: 3,
        title: 'V3',
        description: 'V2 + PopScope(canPop: true)',
        builder: (context) => const _V3WithPopScope(),
        expectedNavigator: 'push',
      ),
      _NavLabVariant(
        id: 4,
        title: 'V4',
        description: 'Navigator.of(context, rootNavigator: true).push',
        builder: (context) => const _V4RootNavigator(),
        expectedNavigator: 'rootNavigator',
      ),
      _NavLabVariant(
        id: 5,
        title: 'V5',
        description: 'showGeneralDialog เต็มจอ',
        builder: (context) => const _V5GeneralDialog(),
        expectedNavigator: 'dialog',
      ),
      _NavLabVariant(
        id: 6,
        title: 'V6',
        description: 'showModalBottomSheet (isScrollControlled)',
        builder: (context) => const _V6BottomSheet(),
        expectedNavigator: 'bottomSheet',
      ),
      _NavLabVariant(
        id: 7,
        title: 'V7',
        description: 'V2 แต่ resizeToAvoidBottomInset: false',
        builder: (context) => const _V7NoResizeInset(),
        expectedNavigator: 'push',
      ),
      _NavLabVariant(
        id: 8,
        title: 'V8',
        description: 'SkillCreatePage จริง (ปิด AI, storage จำลอง)',
        builder: (context) => const _V8SkillCreateNoAI(),
        expectedNavigator: 'push',
      ),
      _NavLabVariant(
        id: 9,
        title: 'V9',
        description: 'SkillCreatePage จริงแบบ production (AI ตามค่าตั้งค่า)',
        builder: (context) => const _V9SkillCreateProduction(),
        expectedNavigator: 'push',
      ),
      _NavLabVariant(
        id: 10,
        title: 'V10',
        description: 'หน้าควบคุมต้นฉบับ (ตั้งค่าย่อย/ติดตั้งปลั๊กอิน)',
        builder: (context) => const _V10ControlPage(),
        expectedNavigator: 'push',
      ),
      _NavLabVariant(
        id: 11,
        title: 'V11',
        description: 'แบบในหน้า (inline) — สลับ widget ด้วย state',
        builder: (context) => const _V11InlineForm(),
        expectedNavigator: 'inline',
      ),
    ];
  }

  Future<void> _loadResults() async {
    final prefs = await SharedPreferences.getInstance();
    for (final v in _variants) {
      final key = 'lab:V${v.id}';
      final value = prefs.getString(key);
      if (value != null) {
        final parts = value.split(':');
        if (parts.length >= 2) {
          _results[v.id] = _VariantResult(
            status: parts[0],
            closedBy: parts.length > 1 ? parts[1] : 'unknown',
            stackDepthBefore: int.tryParse(parts.length > 2 ? parts[2] : '0') ?? 0,
            stackDepthAfter: int.tryParse(parts.length > 3 ? parts[3] : '0') ?? 0,
            canPop: parts.length > 4 ? parts[4] == 'true' : false,
            breadcrumbs: parts.length > 5 ? parts[5] : '',
          );
        }
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _copyResults() async {
    final prefs = await SharedPreferences.getInstance();
    final buffer = StringBuffer();
    buffer.writeln('=== Navigation Lab Results ===');
    buffer.writeln('Device: ${_getDeviceInfo()}');
    buffer.writeln('Flutter: ${_getFlutterVersion()}');
    buffer.writeln('FORK_SKILLS: ${const bool.fromEnvironment('FORK_SKILLS')}');
    buffer.writeln('');
    buffer.writeln('Variant | Status | ClosedBy | StackBefore | StackAfter | CanPop | Breadcrumbs');
    buffer.writeln('--------|--------|----------|-------------|------------|--------|------------');
    for (final v in _variants) {
      final r = _results[v.id];
      if (r != null) {
        buffer.writeln(
          '${v.title.padRight(6)} | ${r.status.padRight(6)} | ${r.closedBy.padRight(8)} | '
          '${r.stackDepthBefore.toString().padRight(11)} | ${r.stackDepthAfter.toString().padRight(10)} | '
          '${r.canPop.toString().padRight(6)} | ${r.breadcrumbs}',
        );
      } else {
        buffer.writeln('${v.title.padRight(6)} | untested | - | - | - | - | -');
      }
    }
    final text = buffer.toString();
    await prefs.setString('lab:results_copy', text);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('คัดลอกผลแล้ว — วางได้ที่ไหนก็ได้')),
      );
    }
  }

  String _getDeviceInfo() {
    // In a real app, use device_info_plus. Here we return placeholder.
    return 'Android (see build metadata)';
  }

  String _getFlutterVersion() {
    return const String.fromEnvironment('FLUTTER_VERSION', defaultValue: 'unknown');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text('ห้องทดลองนำทาง (Nav Lab)'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.copy),
            onPressed: _copyResults,
            tooltip: 'คัดลอกผลห้องทดลอง',
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _variants.length,
        separatorBuilder: (_, __) => const Divider(),
        itemBuilder: (context, index) {
          final v = _variants[index];
          final r = _results[v.id];
          final statusColor = r?.status == 'ok'
              ? Colors.green
              : r?.status == 'fail'
                  ? Colors.red
                  : Colors.grey;
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: statusColor.withValues(alpha: 0.2),
              child: Text(v.title, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold)),
            ),
            title: Text(v.title),
            subtitle: Text(v.description),
            trailing: r != null
                ? Chip(
                    label: Text(r.status, style: const TextStyle(fontSize: 12)),
                    backgroundColor: statusColor.withValues(alpha: 0.2),
                    side: BorderSide(color: statusColor),
                  )
                : const Chip(label: Text('untested', style: TextStyle(fontSize: 12))),
            onTap: () => _openVariant(v),
          );
        },
      ),
    );
  }

  Future<void> _openVariant(_NavLabVariant variant) async {
    final prefs = await SharedPreferences.getInstance();
    final navObserver = NavLabObserver.instance;
    final stackDepthBefore = navObserver.currentStackDepth;

    // Mark as pending
    await prefs.setString('lab:V${variant.id}', 'pending::${stackDepthBefore}:0:false:');
    await prefs.flush();

    if (!mounted) return;

    final closedBy = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: variant.builder,
        settings: RouteSettings(name: '/nav_lab/V${variant.id}'),
      ),
    );

    final stackDepthAfter = navObserver.currentStackDepth;
    final canPop = Navigator.of(context).canPop();
    final breadcrumbs = navObserver.getBreadcrumbs();

    String status;
    if (closedBy == null) {
      status = 'fail'; // Popped without result (black screen likely)
    } else if (closedBy.isEmpty) {
      status = 'fail';
    } else {
      status = 'ok';
    }

    final result = _VariantResult(
      status: status,
      closedBy: closedBy ?? 'none',
      stackDepthBefore: stackDepthBefore,
      stackDepthAfter: stackDepthAfter,
      canPop: canPop,
      breadcrumbs: breadcrumbs,
    );

    _results[variant.id] = result;
    await prefs.setString(
      'lab:V${variant.id}',
      '$status:${result.closedBy}:${result.stackDepthBefore}:${result.stackDepthAfter}:${result.canPop}:$breadcrumbs',
    );
    await prefs.flush();

    if (mounted) setState(() {});
  }
}

class _NavLabVariant {
  final int id;
  final String title;
  final String description;
  final Widget Function(BuildContext) builder;
  final String expectedNavigator;

  _NavLabVariant({
    required this.id,
    required this.title,
    required this.description,
    required this.builder,
    required this.expectedNavigator,
  });
}

class _VariantResult {
  final String status; // ok, fail, pending
  final String closedBy; // X, cancel, save, back, none
  final int stackDepthBefore;
  final int stackDepthAfter;
  final bool canPop;
  final String breadcrumbs;

  _VariantResult({
    required this.status,
    required this.closedBy,
    required this.stackDepthBefore,
    required this.stackDepthAfter,
    required this.canPop,
    required this.breadcrumbs,
  });
}