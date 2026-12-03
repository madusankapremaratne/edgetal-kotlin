import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_x.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/feature_guide_overlay.dart';
import '../../data/models/job_candidate_link.dart';
import '../../data/models/resume.dart';
import '../../domain/guide/in_app_guide_service.dart';
import '../duplicates/duplicates_controller.dart';
import '../jobs/jobs_controller.dart';
import '../jobs/stage_colors.dart';
import '../shared/page_scaffold.dart';
import 'candidates_controller.dart';

class CandidatesScreen extends ConsumerStatefulWidget {
  const CandidatesScreen({super.key});

  @override
  ConsumerState<CandidatesScreen> createState() => _CandidatesScreenState();
}

class _CandidatesScreenState extends ConsumerState<CandidatesScreen> {
  final _filterController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkGuide());
  }

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  Future<void> _checkGuide() async {
    final guide = ref.read(inAppGuideServiceProvider);
    await guide.initialize();
    if (!mounted) return;
    if (!guide.isGuideCompleted(InAppGuideService.keyCandidatesTour)) {
      FeatureGuideOverlay.show(
        context,
        steps: const [
          GuideStep(
            title: 'Natural Language Search',
            description:
                'Type queries like "Senior React Native developer" to search candidate profiles using on-device semantic vector matching.',
            icon: Icons.search,
          ),
          GuideStep(
            title: 'Candidate Match Scores',
            description:
                'Candidates are ranked instantly with visual match percentages reflecting deep skill and experience alignment.',
            icon: Icons.stars,
          ),
          GuideStep(
            title: 'Explainable AI Analysis',
            description:
                'Tap any candidate to generate structured fit breakdowns powered by on-device Gemma LLM.',
            icon: Icons.psychology,
          ),
        ],
        onCompleted: () =>
            guide.markGuideCompleted(InAppGuideService.keyCandidatesTour),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(candidatesControllerProvider);
    final controller = ref.read(candidatesControllerProvider.notifier);
    final jobsState = ref.watch(jobsControllerProvider);
    final duplicateCount = ref.watch(duplicatesControllerProvider).pairs.length;
    // Kicks off the one-time embedder reconciliation (offline → on-device).
    ref.watch(startupReconcileProvider);

    return PageScaffold(
      title: 'Candidates',
      subtitle: 'Your private talent pool — stored only on this device',
      actions: [
        AppGradientButton(
          onPressed: () => context.push('/import'),
          icon: Icons.add,
          label: 'Import',
        ),
      ],
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        transitionBuilder: fadeThroughTransition,
        child: state.loading
            ? const Center(key: ValueKey('loading'), child: LoadingDots())
            : _CandidatesList(
                key: const ValueKey('content'),
                state: state,
                controller: controller,
                jobsState: jobsState,
                duplicateCount: duplicateCount,
                filterController: _filterController,
              ),
      ),
    );
  }
}

class _CandidatesList extends StatelessWidget {
  const _CandidatesList({
    super.key,
    required this.state,
    required this.controller,
    required this.jobsState,
    required this.duplicateCount,
    required this.filterController,
  });

  final CandidatesState state;
  final CandidatesController controller;
  final JobsState jobsState;
  final int duplicateCount;
  final TextEditingController filterController;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        // Hero Banner (Page 6 Spec)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppPalette.midnightNavy, Color(0xFF1E3A52)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: AppRadius.cardXl,
                boxShadow: AppShadow.floating(AppPalette.midnightNavy),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/logos/icon-white.png',
                        width: 24,
                        height: 24,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'EdgeTal',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Screen smarter. Stay private.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${state.total} candidates ready to search',
                      style: const TextStyle(
                        color: AppPalette.oceanTeal,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // 2x2 Card Grid (Page 7 Spec) — each card is a navigation shortcut.
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        value: '${state.total}',
                        label: 'Candidates',
                        icon: Icons.groups,
                        color: AppPalette.softIceBlue,
                        foreground: AppPalette.midnightNavy,
                        onTap: () {
                          filterController.clear();
                          controller.clearFilters();
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _StatCard(
                        value: '${state.embeddedCount}',
                        label: 'Indexed',
                        icon: Icons.bolt,
                        color: AppPalette.warmGold,
                        foreground: AppPalette.midnightNavy,
                        selected: state.embeddedOnly,
                        onTap: controller.toggleEmbeddedOnly,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        value:
                            '${jobsState.links.map((l) => l.candidateId).toSet().length}',
                        label: 'Shortlisted',
                        icon: Icons.star,
                        color: AppPalette.oceanTeal,
                        foreground: Colors.white,
                        onTap: () => context.push('/shortlisted'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _StatCard(
                        value: '18ms',
                        label: 'Benchmarks',
                        icon: Icons.speed,
                        color: context.scheme.surface,
                        foreground: context.colors.textPrimary,
                        borderColor: context.colors.borderStrong,
                        onTap: () => context.push('/insights'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (duplicateCount > 0)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: AppCard(
                onTap: () => context.push('/duplicates'),
                color: context.colors.warning.withValues(alpha: 0.1),
                borderColor: context.colors.warning.withValues(alpha: 0.4),
                child: Row(
                  children: [
                    Icon(Icons.fact_check_outlined, color: context.colors.warning),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        duplicateCount == 1
                            ? '1 possible duplicate found'
                            : '$duplicateCount possible duplicates found',
                        style: context.text.titleSmall,
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: TextField(
              controller: filterController,
              onChanged: controller.setFilter,
              decoration: const InputDecoration(
                hintText: 'Filter by name, skill or role',
                prefixIcon: Icon(Icons.search, size: 20),
              ),
            ),
          ),
        ),
        if (state.visible.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.folder_open_outlined,
              title: state.resumes.isEmpty ? 'No candidates yet' : 'No matches',
              message: state.resumes.isEmpty
                  ? 'Import a CSV of resumes to start building your private talent pool.'
                  : 'Try a different name, skill or role.',
              action: state.resumes.isEmpty
                  ? AppGradientButton(
                      onPressed: () => context.push('/import'),
                      icon: Icons.upload_file_outlined,
                      label: 'Import resumes',
                    )
                  : null,
            ),
          )
        else
          SliverList.separated(
            itemCount: state.visible.length,
            itemBuilder: (context, i) {
              final resume = state.visible[i];
              return StaggeredEntrance(
                index: i,
                child: _CandidateCard(
                  resume: resume,
                  stage: _latestStage(resume.id),
                  onTap: () => context.push('/candidate/${resume.id}'),
                  onDelete: () => _confirmDelete(context, controller, resume),
                ),
              );
            },
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          ),
      ],
    );
  }

  /// Most-recently-updated pipeline stage for [resumeId] across every job it's
  /// shortlisted for, or null if it isn't in any pipeline.
  String? _latestStage(int resumeId) {
    final candidateId = resumeId.toString();
    JobCandidateLink? latest;
    for (final link in jobsState.links) {
      if (link.candidateId != candidateId) continue;
      if (latest == null || link.updatedAt.isAfter(latest.updatedAt)) {
        latest = link;
      }
    }
    return latest?.stage;
  }

  Future<void> _confirmDelete(
    BuildContext context,
    CandidatesController controller,
    Resume resume,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.delete_outline, color: context.scheme.error),
        title: const Text('Remove candidate?'),
        content: Text(
          'This permanently removes ${resume.fullName} and their vectors from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.scheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.delete(resume.id);
      if (context.mounted) HapticFeedback.mediumImpact();
    }
  }
}

class _CandidateCard extends StatelessWidget {
  const _CandidateCard({
    required this.resume,
    required this.stage,
    required this.onTap,
    required this.onDelete,
  });

  final Resume resume;
  final String? stage;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Hero(
            tag: 'avatar-${resume.id}',
            child: Monogram(text: resume.initials, seed: resume.fullName),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        resume.fullName,
                        style: context.text.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (stage != null) ...[
                      AppPill(
                        label: stage!,
                        color: stageColors[stage],
                        background:
                            (stageColors[stage] ?? context.colors.border)
                                .withValues(alpha: 0.12),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    if (resume.isEmbedded)
                      AppPill(
                        label: 'Indexed',
                        icon: Icons.check_circle_outline,
                        color: context.colors.privacy,
                        background: context.colors.privacySubtle,
                      ),
                  ],
                ),
                if (resume.category.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(resume.category, style: context.text.bodySmall),
                ],
                if (resume.summary.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    resume.summary,
                    style: context.text.bodySmall
                        ?.copyWith(color: context.colors.textSecondary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            onPressed: onDelete,
            icon: Icon(Icons.delete_outline, color: context.colors.textMuted),
          ),
        ],
      ),
    );
  }
}

/// A home stat tile that doubles as a navigation shortcut — tapping it jumps
/// to the relevant screen (or toggles a filter in place).
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
    required this.foreground,
    required this.onTap,
    this.borderColor,
    this.selected = false,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final Color foreground;
  final Color? borderColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: AppRadius.cardXl,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: AppRadius.cardXl,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: color,
            borderRadius: AppRadius.cardXl,
            boxShadow: AppShadow.soft(color),
            border: Border.all(
              color: selected ? foreground : (borderColor ?? Colors.transparent),
              width: selected ? 2 : (borderColor != null ? 1.5 : 0),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    value,
                    style: context.text.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.bold, color: foreground),
                  ),
                  if (selected)
                    Icon(Icons.check_circle, size: 16, color: foreground),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(icon, size: 16, color: foreground),
                  const SizedBox(width: 4),
                  Text(label, style: context.text.labelSmall?.copyWith(color: foreground)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
