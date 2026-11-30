import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_x.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/job.dart';
import '../../data/models/job_candidate_link.dart';
import '../../data/models/resume.dart';
import '../candidates/candidates_controller.dart';
import '../shared/page_scaffold.dart';
import 'jobs_controller.dart';
import 'stage_colors.dart';

/// Every candidate currently in a job pipeline, across all jobs — the
/// destination for the Candidates screen's "Shortlisted" stat card.
class ShortlistedScreen extends ConsumerWidget {
  const ShortlistedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobsState = ref.watch(jobsControllerProvider);
    final resumes = ref.watch(candidatesControllerProvider).resumes;
    final resumesById = {for (final r in resumes) r.id.toString(): r};
    final jobsById = {for (final j in jobsState.jobs) j.id: j};

    final entries = jobsState.links
        .where((l) =>
            resumesById.containsKey(l.candidateId) && jobsById.containsKey(l.jobId))
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return PageScaffold(
      title: 'Shortlisted',
      subtitle: 'Every candidate in a job pipeline, across all jobs',
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: const Icon(Icons.arrow_back),
      ),
      scrollableBody: true,
      body: entries.isEmpty
          ? const EmptyState(
              icon: Icons.star_outline,
              title: 'No candidates shortlisted yet',
              message:
                  'Add a candidate to a job pipeline from Search results or a candidate profile.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < entries.length; i++) ...[
                  StaggeredEntrance(
                    index: i,
                    child: _ShortlistRow(
                      link: entries[i],
                      resume: resumesById[entries[i].candidateId]!,
                      job: jobsById[entries[i].jobId]!,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
    );
  }
}

class _ShortlistRow extends StatelessWidget {
  const _ShortlistRow({required this.link, required this.resume, required this.job});
  final JobCandidateLink link;
  final Resume resume;
  final JobRole job;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push('/candidate/${resume.id}'),
      child: Row(
        children: [
          Monogram(text: resume.initials, seed: resume.fullName, size: 40),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(resume.fullName, style: context.text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '${job.title} · ${job.company}',
                  style: context.text.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          AppPill(
            label: link.stage,
            color: stageColors[link.stage],
            background: (stageColors[link.stage] ?? context.colors.border)
                .withValues(alpha: 0.12),
          ),
        ],
      ),
    );
  }
}
