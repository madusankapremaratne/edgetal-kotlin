import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_x.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/job.dart';
import '../../data/models/resume.dart';
import '../jobs/jobs_controller.dart';

/// Opens a job picker and adds [resume] to the chosen job's pipeline at the
/// "Shortlisted" stage — the single entry point from Search results and the
/// Candidate Profile into the Jobs pipeline.
Future<void> showAddToShortlistSheet(
  BuildContext context,
  WidgetRef ref,
  Resume resume,
) async {
  final jobs = ref.read(jobsControllerProvider).jobs;

  final picked = await showModalBottomSheet<JobRole>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (sheetContext) => _JobPickerSheet(resume: resume, jobs: jobs),
  );
  if (picked == null || !context.mounted) return;

  ref.read(jobsControllerProvider.notifier).assignCandidateToJob(
        jobId: picked.id,
        candidateId: resume.id.toString(),
        stage: 'Shortlisted',
      );

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('${resume.fullName} shortlisted for ${picked.title}'),
    ),
  );
}

class _JobPickerSheet extends StatelessWidget {
  const _JobPickerSheet({required this.resume, required this.jobs});

  final Resume resume;
  final List<JobRole> jobs;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.borderStrong,
                  borderRadius: AppRadius.chip,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Add to shortlist', style: context.text.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Choose the job to add ${resume.fullName} to',
              style: context.text.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (jobs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text(
                  'No jobs yet. Create one from the Jobs tab first.',
                  style: context.text.bodyMedium,
                ),
              )
            else
              for (var i = 0; i < jobs.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AppCard(
                    onTap: () => Navigator.pop(context, jobs[i]),
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                    child: Row(
                      children: [
                        Icon(Icons.work_outline,
                            size: 18, color: context.colors.textMuted),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(jobs[i].title, style: context.text.bodyMedium),
                              Text(jobs[i].company, style: context.text.bodySmall),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: context.colors.textMuted),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
