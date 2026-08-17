import 'package:flutter/material.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_theme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_rule.dart';
import '../../../terminal_ui/widgets/tty_section_label.dart';
import '../../domain/entities/open_router_model.dart';
import '../credentials_cubit.dart';

/// OpenRouter's catalogue, free and paid kept apart and each newest first —
/// so a model launched yesterday is never buried under one from two years
/// ago just because they cost the same.
class ModelPicker extends StatelessWidget {
  const ModelPicker({
    super.key,
    required this.state,
    required this.selectedId,
    required this.onSelected,
    required this.onRefresh,
  });

  final CredentialsState state;
  final String selectedId;
  final ValueChanged<String> onSelected;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    if (state.modelsStatus == ModelsStatus.loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: GriotTheme.gap),
        child: Text(
          'READING OPENROUTER.AI/MODELS…',
          style: GriotType.sectionLabel(context).copyWith(color: scheme.inkFaint),
        ),
      );
    }

    if (state.modelsStatus == ModelsStatus.idle) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TtySectionLabel(
          label: 'CATALOGUE',
          actionLabel: 'REFRESH',
          actionColor: scheme.inkDim,
          onAction: onRefresh,
        ),
        const SizedBox(height: GriotTheme.gapTight),
        if (state.models.isNotEmpty) ...[
          if (state.freeModels.isNotEmpty)
            _ModelSection(
              label: 'FREE',
              accent: scheme.resolved,
              models: state.freeModels,
              selectedId: selectedId,
              onSelected: onSelected,
            ),
          if (state.paidModels.isNotEmpty)
            _ModelSection(
              label: 'PAID',
              accent: scheme.highlight,
              models: state.paidModels,
              selectedId: selectedId,
              onSelected: onSelected,
            ),
        ],
      ],
    );
  }
}

class _ModelSection extends StatelessWidget {
  const _ModelSection({
    required this.label,
    required this.accent,
    required this.models,
    required this.selectedId,
    required this.onSelected,
  });

  final String label;
  final Color accent;
  final List<OpenRouterModel> models;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: GriotTheme.gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label · ${models.length}',
            style: GriotType.entryMeta(context).copyWith(color: accent),
          ),
          const SizedBox(height: 6),
          for (final model in models) ...[
            _ModelRow(
              model: model,
              accent: accent,
              selected: model.id == selectedId,
              onTap: () => onSelected(model.id),
            ),
            const TtyRule(),
          ],
        ],
      ),
    );
  }
}

class _ModelRow extends StatelessWidget {
  const _ModelRow({
    required this.model,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final OpenRouterModel model;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        color: selected ? scheme.surface : null,
        child: Row(
          children: [
            Text(
              selected ? '● ' : '○ ',
              style: GriotType.entry(context).copyWith(color: accent),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(model.name, style: GriotType.entry(context)),
                  Text(model.id, style: GriotType.entryMeta(context)),
                ],
              ),
            ),
            Text(_ago(model.createdAt), style: GriotType.entryMeta(context)),
          ],
        ),
      ),
    );
  }

  String _ago(DateTime createdAt) {
    if (createdAt.millisecondsSinceEpoch == 0) return '';
    final days = DateTime.now().toUtc().difference(createdAt).inDays;
    if (days < 1) return 'TODAY';
    if (days < 30) return '${days}D';
    if (days < 365) return '${days ~/ 30}MO';
    return '${days ~/ 365}Y';
  }
}
