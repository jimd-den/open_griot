import 'package:equatable/equatable.dart';

import 'story_action.dart';

/// What the policy decided about one proposed action, and why.
///
/// The reason is carried even when the answer is yes, because the interrogator
/// panel shows the ruling next to the provocations — a guardrail nobody can
/// see is indistinguishable from no guardrail.
class PolicyVerdict extends Equatable {
  const PolicyVerdict({
    required this.action,
    required this.allowed,
    required this.reason,
    this.allowedActions = const [],
    this.deniedActions = const [],
  });

  /// The action that was judged.
  final StoryAction action;

  final bool allowed;

  /// A sentence fit to show a writer, not a stack trace.
  final String reason;

  /// Everything the policy permitted on this run — shown in the rules sheet.
  final List<StoryAction> allowedActions;

  /// Everything it forbade.
  final List<StoryAction> deniedActions;

  bool get denied => !allowed;

  @override
  List<Object?> get props =>
      [action, allowed, reason, allowedActions, deniedActions];
}
