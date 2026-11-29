// Shared types for skill distillation

import 'package:meta/meta.dart';
import 'package:dsh_client/dsh_client.dart';

import '../skill_model.dart';

/// State for the distillation process
@immutable
class DistillState {
  const DistillState({
    this.status = DistillStatus.idle,
    this.skill,
    this.aiProposedSkill,
    this.error,
    this.errorCode,
    this.progress = 0.0,
  });

  final DistillStatus status;
  final Skill? skill;              // Rule-based draft (instant)
  final Skill? aiProposedSkill;    // AI-validated proposal (async)
  final String? error;             // Human-readable error message
  final AiErrorCode? errorCode;    // Machine-readable error code for UI
  final double progress;

  DistillState copyWith({
    DistillStatus? status,
    Skill? skill,
    Skill? aiProposedSkill,
    String? error,
    AiErrorCode? errorCode,
    double? progress,
  }) {
    return DistillState(
      status: status ?? this.status,
      skill: skill ?? this.skill,
      aiProposedSkill: aiProposedSkill ?? this.aiProposedSkill,
      error: error ?? this.error,
      errorCode: errorCode ?? this.errorCode,
      progress: progress ?? this.progress,
    );
  }
}

enum DistillStatus { idle, running, ready, failed, cancelled }

/// AI Summarization error codes for precise user feedback
enum AiErrorCode {
  clientNull,       // Not connected / no active DshClient
  transportFail,    // DshClient transport error
  timeout,          // 25s timeout reached
  notJson,          // AI response doesn't match schema
  validationFail,   // DraftValidator rejected all fields
  cancelled,        // User cancelled via CancelToken
}

/// Input for distillation
@immutable
class DistillInput {
  const DistillInput({
    required this.userMessage,
    this.aiResponse,
    this.toolCalls,
    this.toolCallsWithArgs,
    required this.sessionTitle,
    this.dshClient, // Optional: for AI summarization
  });

  final String userMessage;
  final String? aiResponse;
  final List<String>? toolCalls;
  final List<ToolCallInfo>? toolCallsWithArgs;
  final String sessionTitle;
  final DshClient? dshClient;
}