import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_x.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/resume.dart';
import '../../domain/dedup/duplicate_detector.dart';
import '../shared/page_scaffold.dart';
import 'duplicates_controller.dart';

/// Lets the recruiter review likely-duplicate candidate records — matched by
/// exact email/phone or by close name similarity — and merge them.
class DuplicatesScreen extends ConsumerWidget {
  const DuplicatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(duplicatesControllerProvider);
    final controller = ref.read(duplicatesControllerProvider.notifier);

    return PageScaffold(
      title: 'Duplicates',
      subtitle: 'Candidates that may be the same person',
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: const Icon(Icons.arrow_back),
      ),
      scrollableBody: true,
      body: state.loading
          ? const Padding(
              padding: EdgeInsets.only(top: AppSpacing.xxl),
              child: Center(child: LoadingDots()),
            )
          : state.pairs.isEmpty
              ? const EmptyState(
                  icon: Icons.fact_check_outlined,
                  title: 'No duplicates found',
                  message: 'Your talent pool looks clean.',
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < state.pairs.length; i++) ...[
                      StaggeredEntrance(
                        index: i,
                        child: _DuplicatePairCard(
                          pair: state.pairs[i],
                          onMerge: (keep) =>
                              _confirmMerge(context, controller, state.pairs[i], keep),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ),
    );
  }

  Future<void> _confirmMerge(
    BuildContext context,
    DuplicatesController controller,
    DuplicatePair pair,
    Resume keep,
  ) async {
    final discard = keep.id == pair.a.id ? pair.b : pair.a;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.merge_type, color: context.scheme.primary),
        title: const Text('Merge candidates?'),
        content: Text(
          'Keep ${keep.fullName}\'s record, filling in any blank fields from '
          '${discard.fullName}. ${discard.fullName} will be removed, and its '
          'job-pipeline history will move to ${keep.fullName}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Merge'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.merge(pair, keep);
      if (context.mounted) HapticFeedback.mediumImpact();
    }
  }
}

class _DuplicatePairCard extends StatelessWidget {
  const _DuplicatePairCard({required this.pair, required this.onMerge});

  final DuplicatePair pair;
  final ValueChanged<Resume> onMerge;

  @override
  Widget build(BuildContext context) {
    final isExact = pair.type == DuplicateMatchType.exact;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppPill(
            label: isExact ? 'Exact match' : 'Possible match',
            icon: isExact ? Icons.verified : Icons.help_outline,
            color: isExact ? context.colors.privacy : context.colors.warning,
            background: (isExact ? context.colors.privacy : context.colors.warning)
                .withValues(alpha: 0.12),
          ),
          const SizedBox(height: AppSpacing.md),
          _CandidateRow(resume: pair.a, onKeep: () => onMerge(pair.a)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Divider(height: 1),
          ),
          _CandidateRow(resume: pair.b, onKeep: () => onMerge(pair.b)),
        ],
      ),
    );
  }
}

class _CandidateRow extends StatelessWidget {
  const _CandidateRow({required this.resume, required this.onKeep});

  final Resume resume;
  final VoidCallback onKeep;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Monogram(text: resume.initials, seed: resume.fullName, size: 36),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(resume.fullName, style: context.text.titleSmall),
              if (resume.email.isNotEmpty)
                Text(resume.email, style: context.text.bodySmall),
              if (resume.phoneNumber.isNotEmpty)
                Text(resume.phoneNumber, style: context.text.bodySmall),
              if (resume.sourceFile.isNotEmpty)
                Text(
                  resume.sourceFile,
                  style: context.text.bodySmall
                      ?.copyWith(color: context.colors.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        OutlinedButton(
          onPressed: onKeep,
          child: const Text('Keep this'),
        ),
      ],
    );
  }
}
