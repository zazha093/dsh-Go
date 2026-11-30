// Personal Skills UI — create page (also used for distilling from sessions)

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dsh_client/dsh_client.dart';

import '../l10n/l10n.dart';
import '../state/chat_state.dart' show chatProvider;
import '../state/connection_state.dart';
import '../ui/theme/app_icons.dart' as app_icons;
import 'skill_model.dart';
import 'skill_provider.dart' show kEnablePersonalSkills, forkSkillsAISummarizationControllerProvider, skillsProvider;
import 'skill_distill.dart';
import 'skill_distill_controller.dart';
import 'distill/types.dart';
import '../fork/ai_summarizer.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'widgets/form_field.dart';
import 'widgets/section_title.dart';
import 'widgets/user_inputs_editor.dart';
import 'widgets/kind_selector.dart';
import 'widgets/step_editor.dart';
import 'widgets/parameter_binding_ui.dart';
import 'widgets/dry_run_preview.dart';

/// Internal phase for page lifecycle management.
enum _Phase { editing, saving, closing }

/// Create page for a new skill (or distilling from session, or from selected message(s))
class SkillCreatePage extends ConsumerStatefulWidget {
  const SkillCreatePage({
    super.key,
    this.initialSkill,
    this.sessionId,
    this.sessionTitle,
    this.draftText,
    this.draftTexts,
    this.draftTools,
    this.draftTurn,
    this.draftStep,
  });

  /// Pre-filled skill (for duplication)
  final Skill? initialSkill;

  /// Session to distill from (if distilling)
  final String? sessionId;

  /// Session title (if distilling)
  final String? sessionTitle;

  /// Draft text from selected message (for "Save as Skill from This Message") - legacy
  @Deprecated('Use draftTexts instead')
  final String? draftText;

  /// Draft texts from selected messages (for "Save as Skill from Selected Messages")
  final List<String>? draftTexts;

  /// Tool names from the selected messages' tool calls
  final List<String>? draftTools;

  /// Turn number (for turn-based distillation with full tool call args)
  final int? draftTurn;

  /// Step number (for turn-based distillation with full tool call args)
  final int? draftStep;

  @override
  ConsumerState<SkillCreatePage> createState() => _SkillCreatePageState();
}

class _SkillCreatePageState extends ConsumerState<SkillCreatePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _goalController = TextEditingController();
  final _stepsController = TextEditingController();
  final _constraintsController = TextEditingController();
  final _toolsController = TextEditingController();

  // New v2 fields
  String _kind = 'workflow';
  List<SkillStep> _executableSteps = [];
  List<SkillParameter> _parameters = [];

  // User inputs editor state
  final List<SkillInput> _userInputs = [];
  final List<GlobalKey<FormState>> _inputFormKeys = [];

  _Phase _phase = _Phase.editing;

  bool _isLoading = false;
  bool _isPopping = false;
  bool _cancelled = false;
  Skill? _distilledSkill;
  String? _distillError;

  // Phase 5: AI proposal and breadcrumbs
  final List<String> _breadcrumbs = [];

  /// Log a breadcrumb event for debugging/tracing
  void _logBreadcrumb(String event, {String? source, int fieldsFromAi = 0, int fieldsFromRules = 0}) {
    final timestamp = DateTime.now().toIso8601String();
    _breadcrumbs.add('[$timestamp] $event${source != null ? ' source=$source' : ''} ai=$fieldsFromAi rules=$fieldsFromRules');
    // Keep only last 50 breadcrumbs
    if (_breadcrumbs.length > 50) _breadcrumbs.removeAt(0);
  }

  /// Copy last 50 breadcrumbs to clipboard (no chat content, no secrets)
  void _copyBreadcrumbsToClipboard(BuildContext context) {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final logs = _breadcrumbs.join('\n');
    Clipboard.setData(ClipboardData(text: logs));
    _logBreadcrumb('logs:copied', source: 'user');
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.skillsAICopyLogsSuccess)),
    );
  }

  /// Test AI Summarization with a simple prompt requesting {"ok":true}
  Future<void> _testAISummarization(WidgetRef ref, BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    _logBreadcrumb('ai:test', source: 'user');
    
    final stopwatch = Stopwatch()..start();
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.skillsAITesting)),
    );

    try {
      // Get DshClient from active connection
      final client = ref.read(activeConnectionProvider).value?.client;
      if (client == null) {
        throw StateError('No active connection');
      }

      final aiSummarizer = AiSummarizer(
        client: client,
        config: AiSummarizerConfig(
          locale: 'en',
        ),
      );

      final result = await aiSummarizer.summarize(
        userMessage: 'Test AI summarization. Reply with JSON: {"ok":true}',
        aiResponse: null,
        toolCallsWithArgs: [],
        sessionTitle: 'AI Test',
      ).timeout(const Duration(seconds: 15), onTimeout: () {
        throw TimeoutException('Test timed out');
      });

      stopwatch.stop();
      _logBreadcrumb('ai:test_ok', source: 'user', fieldsFromAi: _countNonNullFields(result.skill));
      
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('${l10n.skillsAITestSuccess} (${stopwatch.elapsedMilliseconds}ms)'),
          duration: const Duration(seconds: 5),
        ),
      );
    } on TimeoutException {
      stopwatch.stop();
      _logBreadcrumb('ai:test_timeout', source: 'user');
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('${l10n.skillsAITestTimeout} (${stopwatch.elapsedMilliseconds}ms)')),
      );
    } on StateError catch (e) {
      stopwatch.stop();
      _logBreadcrumb('ai:test_client_null', source: 'user');
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('${l10n.skillsAITestClientNull}: ${e.message}')),
      );
    } catch (e) {
      stopwatch.stop();
      _logBreadcrumb('ai:test_error', source: 'user');
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('${l10n.skillsAITestError}: $e')),
      );
    }
  }

  @override
  void initState() {
    super.initState();

    // Phase 5: Listen to controller state changes for breadcrumb logging
    ref.listen<DistillState>(skillDistillControllerProvider, (previous, next) {
      if (previous == null) return;
      
      // AI events
      if (previous.status != DistillStatus.running && next.status == DistillStatus.running) {
        _logBreadcrumb('ai:start', source: 'controller');
      } else if (previous.status == DistillStatus.running && next.status == DistillStatus.ready) {
        if (next.aiProposedSkill != null) {
          _logBreadcrumb('ai:ok', source: 'controller', fieldsFromAi: _countNonNullFields(next.aiProposedSkill!));
        } else {
          _logBreadcrumb('ai:timeout', source: 'controller');
        }
      } else if (previous.status == DistillStatus.running && (next.status == DistillStatus.failed || next.status == DistillStatus.cancelled)) {
        if (next.status == DistillStatus.cancelled) {
          _logBreadcrumb('ai:cancel', source: 'controller');
        } else {
          _logBreadcrumb('ai:invalid', source: 'controller');
        }
      }
    });

    if (widget.initialSkill != null) {
      _fillForm(widget.initialSkill!);
    } else if (widget.draftTexts != null && widget.draftTexts!.isNotEmpty) {
      // Create draft from selected messages (multi-select) - run after first frame to show loading UI
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _createDraftFromText();
      });
    } else if (widget.draftText != null) {
      // Create draft from selected message text (legacy single message) - run after first frame to show loading UI
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _createDraftFromText();
      });
    } else if (widget.sessionId != null) {
      // Auto-start distillation
      _distillFromSession();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _goalController.dispose();
    _stepsController.dispose();
    _constraintsController.dispose();
    _toolsController.dispose();
    super.dispose();
  }

  void _fillForm(Skill skill) {
    _nameController.text = skill.name;
    _descriptionController.text = skill.description;
    _goalController.text = skill.goal;
    _stepsController.text = skill.steps.join('\n');
    _constraintsController.text = skill.constraints.join('\n');
    _toolsController.text = skill.requiredTools.join(', ');
    _userInputs.clear();
    _userInputs.addAll(skill.userInputs);
    _inputFormKeys.clear();
    _inputFormKeys.addAll(List.generate(skill.userInputs.length, (_) => GlobalKey<FormState>()));

    // v2 fields
    _kind = skill.kind;
    _executableSteps = skill.executableSteps ?? [];
    _parameters = skill.parameters ?? [];
  }

  /// Create a draft skill from selected message text(s) using regex-based extraction
  /// Phase 3: Instant rule-based draft + AI badge for background AI summarization
  Future<void> _createDraftFromText() async {
    if (!mounted) return;

    // Capture context-dependent values before await to avoid use_build_context_synchronously lint
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;

    try {
      // Combine multiple texts if provided, fallback to single draftText
      final texts = widget.draftTexts ?? (widget.draftText != null ? [widget.draftText!] : <String>[]);
      final text = texts.join('\n\n---\n\n');
      final tools = widget.draftTools ?? [];

      Skill draftSkill;

      // Phase 3: Get rule-based draft INSTANTLY (synchronous, no compute/spinner)
      if (widget.draftTurn != null && widget.draftStep != null && widget.sessionId != null) {
        // Get full tool call data from transcript (via notifier) - wrap in try-catch
        List<ToolCallInfo> toolCallsWithArgs = [];
        try {
          final chatController = ref.read(chatProvider(widget.sessionId!).notifier);
          toolCallsWithArgs = chatController.transcript.getToolCallsWithArgs(
            widget.draftTurn!,
            widget.draftStep!,
          );
        } catch (e) {
          // Provider not available or session not found - fall back to basic distillation
          toolCallsWithArgs = [];
        }

        // Phase 3: Instant rule-based draft (synchronous) with 25s timeout guard
        draftSkill = await _withTimeout(
          Future.sync(() => SkillDistiller.createFromTurn(
            userMessage: text,
            aiResponse: null,
            toolCallsWithArgs: toolCallsWithArgs,
            sessionTitle: texts.length > 1 ? 'From ${texts.length} messages' : 'From message',
          )),
          const Duration(seconds: 25),
          onTimeout: () => SkillDistiller.createFromMessageText(
            userMessage: text,
            aiResponse: null,
            toolCalls: tools,
            sessionTitle: texts.length > 1 ? 'From ${texts.length} messages' : 'From message',
          ),
        );

        // Phase 4/5: Start AI summarization + validation in background
        if (mounted && !_cancelled) {
          _logBreadcrumb('distill:source', source: 'turn');
          // Get DshClient from active connection
          final client = ref.read(activeConnectionProvider).value?.client;
          final controller = ref.read(skillDistillControllerProvider.notifier);
          controller.distillFromText(DistillInput(
            userMessage: text,
            aiResponse: null,
            toolCallsWithArgs: toolCallsWithArgs,
            sessionTitle: texts.length > 1 ? 'From ${texts.length} messages' : 'From message',
            dshClient: client,
          ));
        }
      } else {
        // Fallback to original message-based distillation (instant rule-based) with 25s timeout guard
        draftSkill = await _withTimeout(
          Future.sync(() => SkillDistiller.createFromMessageText(
            userMessage: text,
            aiResponse: null,
            toolCalls: tools,
            sessionTitle: texts.length > 1 ? 'From ${texts.length} messages' : 'From message',
          )),
          const Duration(seconds: 25),
          onTimeout: () => SkillDistiller.createFromMessageText(
            userMessage: text,
            aiResponse: null,
            toolCalls: tools,
            sessionTitle: texts.length > 1 ? 'From ${texts.length} messages' : 'From message',
          ),
        );

        // Phase 4/5: Start AI summarization + validation in background
        if (mounted && !_cancelled) {
          _logBreadcrumb('distill:source', source: 'message');
          // Get DshClient from active connection
          final client = ref.read(activeConnectionProvider).value?.client;
          final controller = ref.read(skillDistillControllerProvider.notifier);
          controller.distillFromText(DistillInput(
            userMessage: text,
            aiResponse: null,
            toolCalls: tools,
            sessionTitle: texts.length > 1 ? 'From ${texts.length} messages' : 'From message',
            dshClient: client,
          ));
        }
      }

      if (!mounted) return;
      _fillForm(draftSkill);

      // Show a snackbar to indicate draft was created
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.skillsDistillSuccess.replaceFirst('{name}', draftSkill.name))),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Failed to create draft: $e')),
      );
    }
  }

  /// Helper: Run a future with a timeout, returning a fallback on timeout
  Future<T> _withTimeout<T>(
    Future<T> future,
    Duration timeout, {
    required T Function() onTimeout,
  }) async {
    return Future.any([
      future,
      Future.delayed(timeout).then((_) => onTimeout()),
    ]);
  }

  Future<void> _distillFromSession() async {
    if (widget.sessionId == null) return;
    if (!mounted) return;

    // Capture context-dependent values before await to avoid use_build_context_synchronously lint
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;

    _logBreadcrumb('distill:source', source: 'session');

    setState(() {
      _distillError = null;
      _cancelled = false;
    });

    try {
      // TODO: Implement actual distillation from session history
      // For now, create a template based on session
      final client = ref.read(activeConnectionProvider).value?.client;
      if (client == null) {
        throw StateError('No active connection available for distillation');
      }
      
      // 25s timeout for session distillation
      final skill = await _withTimeout(
        SkillDistiller.distillFromSession(
          client: client,
          sessionId: widget.sessionId!,
          sessionTitle: widget.sessionTitle ?? 'Unknown Session',
        ),
        const Duration(seconds: 25),
        onTimeout: () => throw TimeoutException('Session distillation timed out after 25 seconds'),
      );
      
      // Check cancellation after await
      if (!mounted || _cancelled) return;
      
      setState(() {
        _distilledSkill = skill;
        _fillForm(skill);
      });
      if (!mounted || _cancelled) return;
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.skillsDistillSuccess.replaceFirst('{name}', skill.name))),
      );
    } catch (e) {
      if (!mounted) return;
      // Don't show error if cancelled
      if (_cancelled) return;
      setState(() {
        _distillError = e.toString();
      });
    }
  }

  // Phase 3 widget change handlers
  void _onKindChanged(String kind) {
    setState(() {
      _kind = kind;
      // Clear executable steps if switching away from executable
      if (kind != 'executable') {
        _executableSteps = [];
      }
    });
  }

  void _onStepsChanged(List<SkillStep> steps) {
    setState(() {
      _executableSteps = steps;
    });
  }

  void _onParametersChanged(List<SkillParameter> params) {
    setState(() {
      _parameters = params;
    });
  }

  /// Single exit point for all pop paths — prevents double pop during animation.
  Future<void> _safePop<T extends Object?>([T? result]) async {
    if (_isPopping || !mounted) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) return; // Already popping or not top route
    
    // Warn if popping during loading (emergency exit)
    if (_isLoading) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Distillation in progress. Exiting may lose progress.')),
      );
    }
    
    _isPopping = true;
    try {
      FocusManager.instance.primaryFocus?.unfocus();
      // Wait for keyboard animation frame + allow keyboard dismissal to complete (200ms)
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      await Future.delayed(const Duration(milliseconds: 200));
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } finally {
      _isPopping = false;
    }
  }

  /// Single close function for all 8 close paths — uses navigator that opened this page.
  Future<void> _closeOnce() async {
    if (_phase == _Phase.closing || !mounted) return;
    if (_phase == _Phase.saving) {
      // Don't close during saving — let the save complete first
      return;
    }

    final route = ModalRoute.of(context);
    final nav = Navigator.of(context);

    // Safety: only pop if this page is still the current top route
    // Prevents popping wrong page (chat/shell) if context died or dialog/snackbar covering
    if (route == null || !route.isCurrent || !nav.canPop()) {
      _logBreadcrumb('nav:close:aborted', source: 'closeOnce',
          fields: {'route_null': route == null, 'is_current': route?.isCurrent, 'can_pop': nav.canPop()});
      return;
    }

    setState(() => _phase = _Phase.closing);

    _logBreadcrumb('nav:close', source: 'closeOnce', fieldsFromAi: nav.canPop() ? 1 : 0);
    FocusManager.instance.primaryFocus?.unfocus();
    // Wait for keyboard animation frame only (no arbitrary delay)
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    // Re-check after frame: page might have been popped by another path
    final routeAfter = ModalRoute.of(context);
    if (routeAfter == null || !routeAfter.isCurrent || !nav.canPop()) {
      _logBreadcrumb('nav:close:aborted:post_frame', source: 'closeOnce');
      if (mounted) setState(() => _phase = _Phase.editing);
      return;
    }

    nav.pop();
  }

  /// Build loading UI for session distillation with optional error
  Widget _buildLoadingUI(String? error) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              l10n.skillsDistillDescription,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () {
                setState(() => _cancelled = true);
              },
              child: Text(l10n.skillsCancel),
            ),
            if (error != null) ...[
              const SizedBox(height: 16),
              Text(
                error,
                style: theme.textTheme.bodyMedium?.copyWith(color: colors.error),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _distillFromSession,
                child: Text(l10n.skillsDistill), // Retry
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    
    // Compute this before the Column to avoid variable declaration in list literal
    final isMessageDistillation = (widget.draftTexts != null && widget.draftTexts!.isNotEmpty) || widget.draftText != null;

    return PopScope(
      canPop: false, // We handle pop via _closeOnce()
      onPopInvokedWithResult: (didPop, result) async {
        // Always dismiss keyboard before/when popping
        FocusManager.instance.primaryFocus?.unfocus();
        if (!didPop) {
          // System back pressed - use our close logic
          await _closeOnce();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.initialSkill != null
              ? l10n.skillsCreate // Duplicate
              : (widget.sessionId != null &&
                     (widget.draftTexts == null || widget.draftTexts!.isEmpty) &&
                     widget.draftText == null)
                  ? l10n.skillsDistillTitle
                  : l10n.skillsCreate),
          leading: IconButton(
            icon: const Icon(app_icons.AppIcons.close),
            onPressed: () {
              _logBreadcrumb('page:close', source: 'appbar');
              _closeOnce();
            }, // Allow close even during loading (emergency exit)
          ),
          actions: [
            // AI Summarization toggle & tools (Phase 5)
            Consumer(
              builder: (context, ref, _) {
                final aiEnabled = ref.watch(forkSkillsAISummarizationControllerProvider);
                return PopupMenuButton<String>(
                  icon: Icon(
                    app_icons.AppIcons.askAi,
                    color: aiEnabled ? colors.primary : colors.onSurfaceVariant,
                  ),
                  tooltip: l10n.skillsUseAISummarization,
                  onSelected: (value) {
                    switch (value) {
                      case 'enable_ai':
                        ref.read(forkSkillsAISummarizationControllerProvider.notifier).setEnabled(true);
                        _logBreadcrumb('settings:ai_summarization', source: 'appbar', fieldsFromAi: 1);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.skillsAISummarizeSuccess)),
                        );
                        break;
                      case 'disable_ai':
                        ref.read(forkSkillsAISummarizationControllerProvider.notifier).setEnabled(false);
                        _logBreadcrumb('settings:ai_summarization', source: 'appbar', fieldsFromAi: 0);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.skillsAISummarizeError)),
                        );
                        break;
                      case 'test_ai':
                        _testAISummarization(ref, context);
                        break;
                      case 'copy_logs':
                        _copyBreadcrumbsToClipboard(context);
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem<String>(
                      value: 'enable_ai',
                      enabled: !aiEnabled,
                      child: Row(
                        children: [
                          Icon(app_icons.AppIcons.done, size: 18, color: colors.primary),
                          const SizedBox(width: 12),
                          Text(l10n.skillsUseAISummarization),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
                      value: 'disable_ai',
                      enabled: aiEnabled,
                      child: Row(
                        children: [
                          Icon(app_icons.AppIcons.close, size: 18, color: colors.error),
                          const SizedBox(width: 12),
                          Text(l10n.skillsAIDismissDraft),
                        ],
                      ),
                    ),
                    if (kEnablePersonalSkills) ...[
                      const PopupMenuDivider(),
                      PopupMenuItem<String>(
                        value: 'test_ai',
                        child: Row(
                          children: [
                            Icon(app_icons.AppIcons.generateMedia, size: 18, color: colors.secondary),
                            const SizedBox(width: 12),
                            Text(l10n.skillsAITestSummarization),
                          ],
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'copy_logs',
                        child: Row(
                          children: [
                            Icon(app_icons.AppIcons.copy, size: 18, color: colors.secondary),
                            const SizedBox(width: 12),
                            Text(l10n.skillsAICopyLogs),
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Show loading only for PURE session distillation (not message distillation - Phase 3: instant rule-based draft)
                // Message distillation: draftTexts/draftText provided → show form with AI badge immediately
                // Session distillation: only sessionId provided → show full-screen loading
                (widget.sessionId != null && !isMessageDistillation && _distilledSkill == null)
                    ? _buildLoadingUI(_distillError)
                    : _buildFormWithAIBadge(),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            _logBreadcrumb('page:close', source: 'bottom_bar');
                            _closeOnce();
                          }, // Allow cancel even during loading (emergency exit)
                          child: Text(l10n.skillsCancel),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _phase == _Phase.editing ? _saveSkill : null,
                          child: Text(widget.initialSkill != null
                              ? l10n.skillsSave
                              : widget.sessionId != null
                                  ? l10n.skillsDistillSave
                                  : l10n.skillsSave),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildForm() {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kind Selector
        KindSelector(
          selectedKind: _kind,
          onKindChanged: _onKindChanged,
        ),
        const SizedBox(height: 16),

        // Name
        SkillFormField(
          label: l10n.skillsName,
          hint: l10n.skillsNameHint,
          controller: _nameController,
          validator: (v) => v?.trim().isEmpty == true ? l10n.skillsNameHint : null,
        ),
        const SizedBox(height: 16),

        // Description
        SkillFormField(
          label: l10n.skillsDescription,
          hint: l10n.skillsDescriptionHint,
          controller: _descriptionController,
          maxLines: 2,
          validator: (v) => v?.trim().isEmpty == true ? l10n.skillsDescriptionHint : null,
        ),
        const SizedBox(height: 16),

        // Goal
        SkillFormField(
          label: l10n.skillsGoal,
          hint: l10n.skillsGoalHint,
          controller: _goalController,
          maxLines: 2,
          validator: (v) => v?.trim().isEmpty == true ? l10n.skillsGoalHint : null,
        ),
        const SizedBox(height: 16),

        // Steps (text) - shown for knowledge/workflow
        if (_kind != 'executable') ...[
          SkillFormField(
            label: l10n.skillsSteps,
            hint: l10n.skillsStepsHint,
            controller: _stepsController,
            maxLines: 5,
            validator: (v) => v?.trim().isEmpty == true ? l10n.skillsStepsHint : null,
          ),
          const SizedBox(height: 16),
        ],

        // Constraints
        SkillFormField(
          label: l10n.skillsConstraints,
          hint: l10n.skillsConstraintsHint,
          controller: _constraintsController,
          maxLines: 3,
        ),
        const SizedBox(height: 16),

        // Required Tools
        SkillFormField(
          label: l10n.skillsRequiredTools,
          hint: l10n.skillsRequiredToolsHint,
          controller: _toolsController,
        ),
        const SizedBox(height: 16),

        // Executable Steps (for executable kind)
        if (_kind == 'executable') ...[
          StepEditor(
            steps: _executableSteps,
            onStepsChanged: _onStepsChanged,
            parameters: _parameters,
            onParametersChanged: _onParametersChanged,
            kind: _kind,
          ),
          const SizedBox(height: 16),
        ],

        // Parameter Binding (for executable kind)
        if (_kind == 'executable') ...[
          ParameterBindingUI(
            parameters: _parameters,
            onParametersChanged: _onParametersChanged,
          ),
          const SizedBox(height: 16),
        ],

        // User Inputs
        SkillSectionTitle(title: l10n.skillsUserInputs),
        SkillUserInputsEditor(
          userInputs: _userInputs,
          formKeys: _inputFormKeys,
          onChanged: () => setState(() {}),
          onAddInput: () async {
            final newInput = await showAddSkillInputDialog(context);
            if (newInput != null && mounted) {
              setState(() {
                _userInputs.add(newInput);
                _inputFormKeys.add(GlobalKey<FormState>());
              });
            }
          },
          onDeleteInput: (index) => setState(() {
            _userInputs.removeAt(index);
            _inputFormKeys.removeAt(index);
          }),
        ),
        const SizedBox(height: 16),

        // Dry Run Preview (for executable kind)
        if (_kind == 'executable') ...[
          DryRunPreview(
            skill: Skill(
              id: 'draft',
              name: _nameController.text.trim().isEmpty ? 'Draft' : _nameController.text.trim(),
              description: _descriptionController.text.trim(),
              goal: _goalController.text.trim(),
              steps: _kind == 'executable' ? [] : _stepsController.text.split('\n').where((s) => s.trim().isNotEmpty).toList(),
              constraints: _constraintsController.text.split('\n').where((s) => s.trim().isNotEmpty).toList(),
              requiredTools: _toolsController.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
              userInputs: _userInputs,
              createdAt: DateTime.now(),
              category: _inferCategory(),
              kind: _kind,
              schemaVersion: 2,
              executableSteps: _executableSteps,
              parameters: _parameters,
            ),
          ),
          const SizedBox(height: 16),
        ],

        const SizedBox(height: 16),

        // Distilled preview (if available)
        if (_distilledSkill != null) ...[
          SkillSectionTitle(title: l10n.skillsDistillFormula),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Name: ${_distilledSkill!.name}', style: theme.textTheme.bodySmall),
                Text('Goal: ${_distilledSkill!.goal}', style: theme.textTheme.bodySmall),
                Text('Steps: ${_distilledSkill!.steps.length}', style: theme.textTheme.bodySmall),
                Text('Tools: ${_distilledSkill!.requiredTools.join(', ')}', style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  /// Build form with AI summarization badge + AI proposal banner (Phase 3/4/5)
  Widget _buildFormWithAIBadge() {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final distillState = ref.watch(skillDistillControllerProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // AI Summarization Badge (Phase 3/4) - showing while AI is running
        if (distillState.status == DistillStatus.running) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colors.primary.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.skillsAISummarizing,
                    style: theme.textTheme.bodyMedium?.copyWith(color: colors.onPrimaryContainer),
                  ),
                ),
                OutlinedButton(
                  onPressed: () {
                    _logBreadcrumb('ai:cancel', source: 'user');
                    ref.read(skillDistillControllerProvider.notifier).cancel();
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(l10n.skillsCancel),
                ),
              ],
            ),
          ),
        ],
        // AI Proposal Banner (Phase 5) - shows when AI proposes a better draft
        if (distillState.aiProposedSkill != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: colors.secondaryContainer,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colors.secondary.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      app_icons.AppIcons.featured,
                      size: 18,
                      color: colors.secondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.skillsAIProposingDraft,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: colors.onSecondaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (distillState.status == DistillStatus.failed) ...[
                      Text(
                        l10n.skillsAISummarizeError,
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
                      ),
                    ] else if (distillState.error != null) ...[
                      Text(
                        '${l10n.skillsAISummarizeError} [${distillState.errorCode?.name ?? 'unknown'}]: ${distillState.error}',
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
                      ),
                    ] else ...[
                      Text(
                        l10n.skillsAISummarizeSuccess,
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.onSecondaryContainer.withValues(alpha: 0.7)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          _logBreadcrumb('ai:cancel', source: 'user');
                          // Dismiss AI proposal
                          ref.read(skillDistillControllerProvider.notifier).cancel();
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        ),
                        child: Text(l10n.skillsAIDismissDraft),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          _logBreadcrumb('ai:ok', source: 'user', fieldsFromAi: _countNonNullFields(distillState.aiProposedSkill!));
                          // Use AI proposal - fill form with AI proposal but preserve user edits
                          _applyAIProposal(distillState.aiProposedSkill!);
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        ),
                        child: Text(l10n.skillsAIUseDraft),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        // Warning about secrets (moved here to avoid duplicate rendering)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(app_icons.AppIcons.warning, color: Colors.orange),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.skillsSecretsWarning,
                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.orange),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Normal form
        _buildForm(),
      ],
    );
  }

  /// Apply AI proposal to form fields, preserving user edits
  /// Only updates fields that the user hasn't modified (empty or still at initial rule-based value)
  void _applyAIProposal(Skill aiSkill) {
    final l10n = context.l10n;

    // Track which fields user has edited (non-empty and different from initial rule-based draft)
    // We'll use a simple heuristic: if field is empty or matches the current rule-based draft exactly,
    // it's safe to overwrite with AI proposal. Otherwise, user has edited it.

    // For simplicity, we'll check if the current field value is "close" to the rule-based draft
    // by comparing with the current state.skill (rule-based draft)
    final distillState = ref.read(skillDistillControllerProvider);
    final ruleBasedSkill = distillState.skill;

    // Name: only overwrite if empty or matches rule-based
    final currentName = _nameController.text.trim();
    if (currentName.isEmpty || (ruleBasedSkill != null && currentName == ruleBasedSkill.name)) {
      _nameController.text = aiSkill.name;
    }

    // Description: only overwrite if empty or matches rule-based
    final currentDesc = _descriptionController.text.trim();
    if (currentDesc.isEmpty || (ruleBasedSkill != null && currentDesc == ruleBasedSkill.description)) {
      _descriptionController.text = aiSkill.description;
    }

    // Goal: only overwrite if empty or matches rule-based
    final currentGoal = _goalController.text.trim();
    if (currentGoal.isEmpty || (ruleBasedSkill != null && currentGoal == ruleBasedSkill.goal)) {
      _goalController.text = aiSkill.goal;
    }

    // Steps: only overwrite if empty or matches rule-based (for non-executable kinds)
    if (_kind != 'executable') {
      final currentSteps = _stepsController.text.trim();
      final ruleSteps = ruleBasedSkill?.steps.join('\n') ?? '';
      if (currentSteps.isEmpty || currentSteps == ruleSteps) {
        _stepsController.text = aiSkill.steps.join('\n');
      }
    }

    // Constraints: only overwrite if empty or matches rule-based
    final currentConstraints = _constraintsController.text.trim();
    final ruleConstraints = ruleBasedSkill?.constraints.join('\n') ?? '';
    if (currentConstraints.isEmpty || currentConstraints == ruleConstraints) {
      _constraintsController.text = aiSkill.constraints.join('\n');
    }

    // Tools: only overwrite if empty or matches rule-based
    final currentTools = _toolsController.text.trim();
    final ruleTools = ruleBasedSkill?.requiredTools.join(', ') ?? '';
    if (currentTools.isEmpty || currentTools == ruleTools) {
      _toolsController.text = aiSkill.requiredTools.join(', ');
    }

    // User inputs: only add if not already present (by key)
    for (final aiInput in aiSkill.userInputs) {
      final exists = _userInputs.any((u) => u.key == aiInput.key);
      if (!exists) {
        setState(() {
          _userInputs.add(aiInput);
          _inputFormKeys.add(GlobalKey<FormState>());
        });
      }
    }

    // v2 fields
    setState(() {
      _kind = aiSkill.kind;
      _executableSteps = aiSkill.executableSteps ?? [];
      _parameters = aiSkill.parameters ?? [];
    });

    // Dismiss the AI proposal banner
    ref.read(skillDistillControllerProvider.notifier).cancel();

    // Show snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.skillsAISummarizeSuccess)),
    );
  }

  Future<void> _saveSkill() async {
    final l10n = context.l10n;
    if (!_formKey.currentState!.validate()) return;

    // Validate each input form
    for (final formKey in _inputFormKeys) {
      if (formKey.currentState != null && !formKey.currentState!.validate()) {
        return;
      }
    }

    if (!mounted) return;
    if (_phase != _Phase.editing) return;
    setState(() {
      _phase = _Phase.saving;
      _isLoading = true;
    });

    try {
      final skill = Skill(
        id: widget.initialSkill?.id ?? _generateId(),
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        goal: _goalController.text.trim(),
        steps: _kind == 'executable' ? [] : _stepsController.text.split('\n').where((s) => s.trim().isNotEmpty).toList(),
        constraints: _constraintsController.text.split('\n').where((s) => s.trim().isNotEmpty).toList(),
        requiredTools: _toolsController.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
        userInputs: List.from(_userInputs),
        createdAt: widget.initialSkill?.createdAt ?? DateTime.now(),
        updatedAt: widget.initialSkill != null ? DateTime.now() : null,
        category: _inferCategory(),
        sourceSessionId: widget.sessionId,
        sourceSessionTitle: widget.sessionTitle,
        version: widget.initialSkill?.version ?? 1,
        // v2 fields
        kind: _kind,
        schemaVersion: 2,
        executableSteps: _kind == 'executable' ? _executableSteps : null,
        parameters: _kind == 'executable' ? _parameters : null,
        errorHandling: _kind == 'executable' ? SkillErrorHandling() : null,
      );

      if (widget.initialSkill != null) {
        await ref.read(skillsProvider.notifier).updateSkill(skill);
      } else {
        await ref.read(skillsProvider.notifier).createSkill(skill);
      }

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      await _safePop(skill); // Pop with result; caller shows snackbar
      // Show snackbar after pop (messenger is still valid)
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.skillsDistillSuccess.replaceFirst('{name}', skill.name))),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.editing;
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted && _phase == _Phase.saving) {
        setState(() {
          _phase = _Phase.editing;
          _isLoading = false;
        });
      }
    }
  }

  SkillCategory _inferCategory() {
    final tools = _toolsController.text.toLowerCase();
    final name = _nameController.text.toLowerCase();

    if (tools.contains('bash') || tools.contains('edit') || tools.contains('write') || name.contains('code') || name.contains('develop')) {
      return SkillCategory.development;
    }
    if (tools.contains('web_fetch') || tools.contains('web_search') || name.contains('auto') || name.contains('script')) {
      return SkillCategory.automation;
    }
    if (name.contains('analy') || name.contains('report') || name.contains('summar')) {
      return SkillCategory.analysis;
    }
    if (name.contains('product') || name.contains('todo') || name.contains('note') || name.contains('brief')) {
      return SkillCategory.productivity;
    }
    return SkillCategory.other;
  }

  String _generateId() {
    return DateTime.now().millisecondsSinceEpoch.toRadixString(36) +
        (DateTime.now().microsecond % 1000).toRadixString(36);
  }

  /// Count non-null fields in a skill for breadcrumb logging
  int _countNonNullFields(Skill skill) {
    int count = 0;
    if (skill.name.isNotEmpty) count++;
    if (skill.description.isNotEmpty) count++;
    if (skill.goal.isNotEmpty) count++;
    if (skill.steps.isNotEmpty) count++;
    if (skill.constraints.isNotEmpty) count++;
    if (skill.requiredTools.isNotEmpty) count++;
    if (skill.userInputs.isNotEmpty) count++;
    if (skill.executableSteps?.isNotEmpty == true) count++;
    if (skill.parameters?.isNotEmpty == true) count++;
    return count;
  }
}