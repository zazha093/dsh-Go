// Copyright 2024 dsh-go contributors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

/// Navigation Lab Variants — V1 through V11 implementations.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n.dart';
import '../../../state/app_icons.dart';
import '../../../skills/skill_create_page.dart';
import '../../../skills/skill_model.dart';
import '../../../skills/skill_provider.dart';
import '../../../skills/skill_storage.dart';

/// V1: MaterialPageRoute ธรรมดา (Scaffold เปล่า)
class V1PlainRoute extends StatelessWidget {
  const V1PlainRoute({super.key});

  @override
  Widget build(BuildContext context) {
    return TestScaffold(
      title: 'V1: Plain Route',
      description: 'MaterialPageRoute ธรรมดา — Scaffold เปล่า ไม่มีฟอร์ม ไม่มีคีย์บอร์ด',
      onClose: (reason) => Navigator.of(context).pop(reason),
    );
  }
}

/// V2: V1 + TextField โฟกัสอัตโนมัติ (คีย์บอร์ดเปิด)
class V2WithKeyboard extends StatefulWidget {
  const V2WithKeyboard({super.key});

  @override
  State<V2WithKeyboard> createState() => V2WithKeyboardState();
}

class V2WithKeyboardState extends State<V2WithKeyboard> {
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
    return TestScaffold(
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
class V3WithPopScope extends StatefulWidget {
  const V3WithPopScope({super.key});

  @override
  State<V3WithPopScope> createState() => V3WithPopScopeState();
}

class V3WithPopScopeState extends State<V3WithPopScope> {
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
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          FocusManager.instance.primaryFocus?.unfocus();
          Navigator.of(context).pop('back-popScope');
        }
      },
      child: TestScaffold(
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
class V4RootNavigator extends StatefulWidget {
  const V4RootNavigator({super.key});

  @override
  State<V4RootNavigator> createState() => V4RootNavigatorState();
}

class V4RootNavigatorState extends State<V4RootNavigator> {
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
    return TestScaffold(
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
class V5GeneralDialog extends StatelessWidget {
  const V5GeneralDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return TestScaffold(
      title: 'V5: General Dialog',
      description: 'showGeneralDialog เต็มจอ — ไม่ใช่ route ธรรมดา',
      onClose: (reason) => Navigator.of(context).pop(reason),
    );
  }
}

/// V6: showModalBottomSheet (isScrollControlled)
class V6BottomSheet extends StatelessWidget {
  const V6BottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return TestScaffold(
      title: 'V6: Bottom Sheet',
      description: 'showModalBottomSheet isScrollControlled — แบบ bottom sheet',
      onClose: (reason) => Navigator.of(context).pop(reason),
    );
  }
}

/// V7: V2 แต่ resizeToAvoidBottomInset: false
class V7NoResizeInset extends StatefulWidget {
  const V7NoResizeInset({super.key});

  @override
  State<V7NoResizeInset> createState() => V7NoResizeInsetState();
}

class V7NoResizeInsetState extends State<V7NoResizeInset> {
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
class V8SkillCreateNoAI extends ConsumerWidget {
  const V8SkillCreateNoAI({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Provide a fake storage that doesn't persist
    return ProviderScope(
      overrides: [
        skillStorageProvider.overrideWith((ref) => const FakeSkillStorage()),
        // Disable AI summarization
        forkSkillsAISummarizationProvider.overrideWith((ref) => false),
      ],
      child: const SkillCreatePage(
        initialSkill: null,
        draftTexts: null,
        draftText: null,
      ),
    );
  }
}

/// V9: SkillCreatePage จริงแบบ production (AI ตามค่าตั้งค่า)
class V9SkillCreateProduction extends ConsumerWidget {
  const V9SkillCreateProduction({super.key});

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
class V10ControlPage extends StatelessWidget {
  const V10ControlPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Find a real settings page that has a form + save button
    // For now, create a representative page
    return TestScaffold(
      title: 'V10: Control Page (Original)',
      description: 'หน้าตั้งค่าจริงที่มีฟอร์ม+บันทึก — เปิดแบบเดียวกับ SkillCreatePage',
      onClose: (reason) => Navigator.of(context).pop(reason),
      child: const ControlPageForm(),
    );
  }
}

/// V11: แบบในหน้า (inline) — สลับ widget ด้วย state
class V11InlineForm extends StatefulWidget {
  const V11InlineForm({super.key});

  @override
  State<V11InlineForm> createState() => V11InlineFormState();
}

class V11InlineFormState extends State<V11InlineForm> {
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
class FakeSkillStorage extends SkillStorage {
  const FakeSkillStorage();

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
class TestScaffold extends StatelessWidget {
  final String title;
  final String description;
  final void Function(String) onClose;
  final Widget? child;

  const TestScaffold({
    super.key,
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
                      onClose('save');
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
class ControlPageForm extends StatefulWidget {
  const ControlPageForm({super.key});

  @override
  State<ControlPageForm> createState() => ControlPageFormState();
}

class ControlPageFormState extends State<ControlPageForm> {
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