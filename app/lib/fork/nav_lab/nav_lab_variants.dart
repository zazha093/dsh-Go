// Copyright 2024 dsh-go contributors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

/// Navigation Lab Variants — V1 through V11 implementations.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/app_icons.dart';
import '../skills/skill_create_page.dart';
import '../skills/skill_model.dart';
import '../skills/skill_provider.dart';
import '../skills/skill_storage.dart';
import 'nav_lab_page.dart';

/// V1: MaterialPageRoute ธรรมดา (Scaffold เปล่า)
class _V1PlainRoute extends StatelessWidget {
  const _V1PlainRoute();

  @override
  Widget build(BuildContext context) {
    return _TestScaffold(
      title: 'V1: Plain Route',
      description: 'MaterialPageRoute ธรรมดา — Scaffold เปล่า ไม่มีฟอร์ม ไม่มีคีย์บอร์ด',
      onClose: (reason) => Navigator.of(context).pop(reason),
    );
  }
}

/// V2: V1 + TextField โฟกัสอัตโนมัติ (คีย์บอร์ดเปิด)
class _V2WithKeyboard extends StatefulWidget {
  const _V2WithKeyboard();

  @override
  State<_V2WithKeyboard> createState() => _V2WithKeyboardState();
}

class _V2WithKeyboardState extends State<_V2WithKeyboard> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _TestScaffold(
      title: 'V2: With Keyboard',
      description: 'มี TextField โฟกัสอัตโนมัติ — คีย์บอร์ดเปิดอยู่',
      onClose: (reason) => Navigator.of(context).pop(reason),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: _controller,
          focusNode: _focusNode,
          decoration: const InputDecoration(
            labelText: 'ลองพิมพ์แล้วกดปิด',
            border: OutlineInputBorder(),
          ),
        ),
      ),
    );
  }
}

/// V3: V2 + PopScope(canPop: true)
class _V3WithPopScope extends StatefulWidget {
  const _V3WithPopScope();

  @override
  State<_V3WithPopScope> createState() => _V3WithPopScopeState();
}

class _V3WithPopScopeState extends State<_V3WithPopScope> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _popInvoked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _popInvoked = true;
          FocusManager.instance.primaryFocus?.unfocus();
          Navigator.of(context).pop('back-popScope');
        }
      },
      child: _TestScaffold(
        title: 'V3: PopScope(canPop: true)',
        description: 'V2 + PopScope ที่อนุญาตให้ปิดด้วยปุ่มย้อนกลับระบบ',
        onClose: (reason) => Navigator.of(context).pop(reason),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            decoration: const InputDecoration(
              labelText: 'ลองพิมพ์ แล้วกดย้อนกลับระบบ',
              border: OutlineInputBorder(),
            ),
          ),
        ),
      ),
    );
  }
}

/// V4: Navigator.of(context, rootNavigator: true).push
class _V4RootNavigator extends StatefulWidget {
  const _V4RootNavigator();

  @override
  State<_V4RootNavigator> createState() => _V4RootNavigatorState();
}

class _V4RootNavigatorState extends State<_V4RootNavigator> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _TestScaffold(
      title: 'V4: Root Navigator',
      description: 'ใช้ Navigator.of(context, rootNavigator: true).push — เปิดบน root navigator',
      onClose: (reason) => Navigator.of(context, rootNavigator: true).pop(reason),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: _controller,
          focusNode: _focusNode,
          decoration: const InputDecoration(
            labelText: 'ทดสอบ root navigator',
            border: OutlineInputBorder(),
          ),
        ),
      ),
    );
  }
}

/// V5: showGeneralDialog เต็มจอ
class _V5GeneralDialog extends StatelessWidget {
  const _V5GeneralDialog();

  @override
  Widget build(BuildContext context) {
    return _TestScaffold(
      title: 'V5: General Dialog',
      description: 'showGeneralDialog เต็มจอ — ไม่ใช่ route ธรรมดา',
      onClose: (reason) => Navigator.of(context).pop(reason),
    );
  }
}

/// V6: showModalBottomSheet (isScrollControlled)
class _V6BottomSheet extends StatelessWidget {
  const _V6BottomSheet();

  @override
  Widget build(BuildContext context) {
    return _TestScaffold(
      title: 'V6: Bottom Sheet',
      description: 'showModalBottomSheet isScrollControlled — แบบ bottom sheet',
      onClose: (reason) => Navigator.of(context).pop(reason),
    );
  }
}

/// V7: V2 แต่ resizeToAvoidBottomInset: false
class _V7NoResizeInset extends StatefulWidget {
  const _V7NoResizeInset();

  @override
  State<_V7NoResizeInset> createState() => _V7NoResizeInsetState();
}

class _V7NoResizeInsetState extends State<_V7NoResizeInset> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('V7: No Resize Inset'),
        leading: IconButton(
          icon: const Icon(AppIcons.close),
          onPressed: () => Navigator.of(context).pop('X'),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text('resizeToAvoidBottomInset: false — คีย์บอร์ดไม่ย้าย layout'),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              focusNode: _focusNode,
              decoration: const InputDecoration(
                labelText: 'พิมพ์แล้วกดปิด (layout ไม่ย้าย)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop('cancel'),
                    child: const Text('ยกเลิก'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () async {
                      await Future.delayed(const Duration(milliseconds: 300));
                      if (mounted) Navigator.of(context).pop('save');
                    },
                    child: const Text('บันทึก (รอ 300ms)'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// V8: SkillCreatePage จริง (ปิด AI, storage จำลอง)
class _V8SkillCreateNoAI extends ConsumerWidget {
  const _V8SkillCreateNoAI();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Provide a fake storage that doesn't persist
    return ProviderScope(
      overrides: [
        skillStorageProvider.overrideWith((ref) => _FakeSkillStorage()),
        // Disable AI summarization
        forkSkillsAISummarizationProvider.overrideWith((ref) => false),
      ],
      child: SkillCreatePage(
        initialSkill: null,
        draftTexts: null,
        draftText: null,
      ),
    );
  }
}

/// V9: SkillCreatePage จริงแบบ production (AI ตามค่าตั้งค่า)
class _V9SkillCreateProduction extends ConsumerWidget {
  const _V9SkillCreateProduction();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const SkillCreatePage(
      initialSkill: null,
      draftTexts: null,
      draftText: null,
    );
  }
}

/// V10: หน้าควบคุมต้นฉบับ (ตั้งค่าย่อย/ติดตั้งปลั๊กอิน)
class _V10ControlPage extends StatelessWidget {
  const _V10ControlPage();

  @override
  Widget build(BuildContext context) {
    // Find a real settings page that has a form + save button
    // For now, create a representative page
    return _TestScaffold(
      title: 'V10: Control Page (Original)',
      description: 'หน้าตั้งค่าจริงที่มีฟอร์ม+บันทึก — เปิดแบบเดียวกับ SkillCreatePage',
      onClose: (reason) => Navigator.of(context).pop(reason),
      child: const _ControlPageForm(),
    );
  }
}

/// V11: แบบในหน้า (inline) — สลับ widget ด้วย state
class _V11InlineForm extends StatefulWidget {
  const _V11InlineForm();

  @override
  State<_V11InlineForm> createState() => _V11InlineFormState();
}

class _V11InlineFormState extends State<_V11InlineForm> {
  bool _showForm = true;
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('V11: Inline Form'),
        leading: IconButton(
          icon: const Icon(AppIcons.close),
          onPressed: () {
            if (_showForm) {
              setState(() => _showForm = false);
            } else {
              Navigator.of(context).pop('back-from-list');
            }
          },
        ),
      ),
      body: _showForm
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text('แบบในหน้า (inline) — ไม่ใช้ route'),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      labelText: 'ลองพิมพ์ แล้วกดบันทึก/ยกเลิก',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _showForm = false),
                          child: const Text('ยกเลิก (ซ่อนฟอร์ม)'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            await Future.delayed(const Duration(milliseconds: 300));
                            if (mounted) setState(() => _showForm = false);
                          },
                          child: const Text('บันทึก (ซ่อนฟอร์ม)'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          : Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('ฟอร์มถูกซ่อนแล้ว (inline state)'),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => setState(() => _showForm = true),
                    child: const Text('แสดงฟอร์มอีกครั้ง'),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop('back-from-list'),
                    child: const Text('กลับ (ปิดหน้า)'),
                  ),
                ],
              ),
            ),
    );
  }
}

/// Fake storage for V8 that doesn't persist
class _FakeSkillStorage extends SkillStorage {
  _FakeSkillStorage() : super._internal();

  @override
  Future<void> init() async {
    // No-op
  }

  @override
  Future<void> saveAllSkills(List<Skill> skills) async {
    // No-op - doesn't actually save
  }

  @override
  List<Skill> getAllSkills() => [];
}

/// Reusable test scaffold with standard close buttons
class _TestScaffold extends StatelessWidget {
  final String title;
  final String description;
  final String Function(String) onClose;
  final Widget? child;

  const _TestScaffold({
    required this.title,
    required this.description,
    required this.onClose,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: const Icon(AppIcons.close),
          onPressed: () => onClose('X'),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(description, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            if (child != null) Expanded(child: child!),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => onClose('cancel'),
                    child: const Text('ยกเลิก'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () async {
                      await Future.delayed(const Duration(milliseconds: 300));
                      if (mounted) onClose('save');
                    },
                    child: const Text('บันทึก (รอ 300ms)'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple form for V10 control page
class _ControlPageForm extends StatefulWidget {
  const _ControlPageForm();

  @override
  State<_ControlPageForm> createState() => _ControlPageFormState();
}

class _ControlPageFormState extends State<_ControlPageForm> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text('หน้าตั้งค่าจริง (ตัวอย่าง) — มีฟอร์ม + ปุ่มบันทึก'),
        const SizedBox(height: 16),
        TextField(
          controller: _controller,
          decoration: const InputDecoration(
            labelText: 'การตั้งค่าตัวอย่าง',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop('cancel'),
                child: const Text('ยกเลิก'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () async {
                  await Future.delayed(const Duration(milliseconds: 300));
                  if (mounted) Navigator.of(context).pop('save');
                },
                child: const Text('บันทึก (รอ 300ms)'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}