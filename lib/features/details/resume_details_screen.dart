import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_x.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/job.dart';
import '../../data/models/resume.dart';
import '../jobs/jobs_controller.dart';
import '../jobs/stage_colors.dart';
import '../shared/match_explanation.dart';
import '../shared/page_scaffold.dart';
import '../shared/shortlist_sheet.dart';
import 'analysis_sheet.dart';
import 'details_controller.dart';
import 'edit_candidate_sheet.dart';

class ResumeDetailsScreen extends ConsumerWidget {
  const ResumeDetailsScreen({
    super.key,
    required this.resumeId,
    this.highlight,
    this.matchType,
    this.matchScore,
  });

  final int resumeId;
  final String? highlight;
  final String? matchType;
  final double? matchScore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(
      detailsControllerProvider((id: resumeId, highlight: highlight)),
    );
    final jobsState = ref.watch(jobsControllerProvider);

    return PageScaffold(
      title: 'Candidate profile',
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: const Icon(Icons.arrow_back),
      ),
      actions: [
        if (state.resume != null)
          IconButton(
            tooltip: 'Edit candidate',
            onPressed: () => showEditCandidateSheet(context, ref, state.resume!),
            icon: const Icon(Icons.edit_outlined),
          ),
      ],
      scrollableBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        transitionBuilder: fadeThroughTransition,
        child: Builder(
          key: ValueKey(state.loading || state.resume == null
              ? 'loading-or-error'
              : 'profile-${state.resume!.id}'),
          builder: (context) {
            if (state.loading) {
              return const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(child: LoadingDots()),
              );
            }
            if (state.error != null || state.resume == null) {
              return EmptyState(
                icon: Icons.person_off_outlined,
                title: 'Profile unavailable',
                message: state.error,
              );
            }
            final candidateId = state.resume!.id.toString();
            final pipelineEntries = [
              for (final link in jobsState.links)
                if (link.candidateId == candidateId)
                  (
                    jobTitle: jobsState.jobs.cast<JobRole?>().firstWhere(
                          (j) => j?.id == link.jobId,
                          orElse: () => null,
                        )?.title ?? 'Unknown job',
                    stage: link.stage,
                  ),
            ];
            return _Profile(
              resume: state.resume!,
              highlight: state.highlight,
              matchType: matchType,
              matchScore: matchScore,
              pipelineEntries: pipelineEntries,
            );
          },
        ),
      ),
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile({
    required this.resume,
    required this.highlight,
    required this.matchType,
    required this.matchScore,
    required this.pipelineEntries,
  });
  final Resume resume;
  final String? highlight;
  final String? matchType;
  final double? matchScore;
  final List<({String jobTitle, String stage})> pipelineEntries;

  @override
  Widget build(BuildContext context) {
    final sections = <Widget>[
      _HeaderCard(resume: resume, pipelineEntries: pipelineEntries),
      if (matchType != null && matchScore != null && (highlight?.isNotEmpty ?? false))
        _WhyThisMatch(
          segmentType: matchType!,
          segmentText: highlight!,
          similarityScore: matchScore!,
        ),
      if (resume.summary.isNotEmpty)
        _Section(
          title: 'Summary',
          child: _Highlighted(text: resume.summary, highlight: highlight),
        ),
      if (resume.skillList.isNotEmpty)
        _Section(
          title: 'Skills',
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final s in resume.skillList)
                AppPill(
                  label: s,
                  color: context.colors.onBrandSubtle,
                  background: context.colors.brandSubtle,
                ),
            ],
          ),
        ),
      if (resume.experience.isNotEmpty)
        _Section(
          title: 'Experience',
          child: _Highlighted(text: resume.experience, highlight: highlight),
        ),
      if (resume.education.isNotEmpty)
        _Section(
          title: 'Education',
          child: _Highlighted(text: resume.education, highlight: highlight),
        ),
      if (resume.certifications.isNotEmpty)
        _Section(
          title: 'Certifications',
          child: _Highlighted(text: resume.certifications, highlight: highlight),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < sections.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.lg),
          StaggeredEntrance(index: i, child: sections[i]),
        ],
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}

class _WhyThisMatch extends StatelessWidget {
  const _WhyThisMatch({
    required this.segmentType,
    required this.segmentText,
    required this.similarityScore,
  });
  final String segmentType;
  final String segmentText;
  final double similarityScore;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: context.colors.brandSubtle,
      borderColor: context.colors.brand.withValues(alpha: 0.3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.insights_outlined, size: 18, color: context.colors.brand),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              matchExplanation(
                segmentType: segmentType,
                segmentText: segmentText,
                similarityScore: similarityScore,
              ),
              style: context.text.bodySmall?.copyWith(color: context.colors.onBrandSubtle),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCard extends ConsumerWidget {
  const _HeaderCard({required this.resume, required this.pipelineEntries});
  final Resume resume;
  final List<({String jobTitle, String stage})> pipelineEntries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Hero(
            tag: 'avatar-${resume.id}',
            child: Monogram(text: resume.initials, seed: resume.fullName, size: 72),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(resume.fullName,
              style: context.text.headlineSmall, textAlign: TextAlign.center),
          if (resume.category.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(resume.category, style: context.text.bodyMedium),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.sm,
            children: [
              if (resume.email.isNotEmpty)
                _ContactBit(icon: Icons.mail_outline, text: resume.email),
              if (resume.phoneNumber.isNotEmpty)
                _ContactBit(icon: Icons.phone_outlined, text: resume.phoneNumber),
            ],
          ),
          if (pipelineEntries.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final entry in pipelineEntries)
                  AppPill(
                    label: '${entry.jobTitle} · ${entry.stage}',
                    color: stageColors[entry.stage],
                    background: (stageColors[entry.stage] ?? context.colors.border)
                        .withValues(alpha: 0.12),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: AppGradientButton(
              onPressed: () => AnalysisSheet.show(context, resume),
              icon: Icons.auto_awesome,
              label: 'Analyse fit with AI',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => showAddToShortlistSheet(context, ref, resume),
                  icon: const Icon(Icons.star_outline, size: 18),
                  label: const Text('Shortlist'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _exportResume(context, resume),
                  icon: const Icon(Icons.ios_share, size: 18),
                  label: const Text('Export'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.shield_outlined,
                  size: 14, color: context.colors.privacy),
              const SizedBox(width: 5),
              Text('Runs on this device',
                  style: context.text.labelSmall
                      ?.copyWith(color: context.colors.privacy)),
            ],
          ),
        ],
      ),
    );
  }

  /// Lets the recruiter pick where to save the export via the OS "Save As"
  /// dialog, rather than writing into the app's private sandbox — a location
  /// they'd have no ordinary way to find or open afterwards.
  Future<void> _exportResume(BuildContext context, Resume resume) async {
    final safeName = resume.fullName
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9_\- ]+'), '')
        .replaceAll(' ', '_');
    final bytes = Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(resume.toJson())),
    );
    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Export ${resume.fullName}',
      fileName: '${safeName}_${resume.id}.json',
      type: FileType.custom,
      allowedExtensions: ['json'],
      bytes: bytes,
    );

    if (!context.mounted || savedPath == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Exported ${resume.fullName}')),
    );
  }
}

class _ContactBit extends StatelessWidget {
  const _ContactBit({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: context.colors.textMuted),
        const SizedBox(width: 5),
        Text(text, style: context.text.bodySmall),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(),
              style: context.text.labelSmall
                  ?.copyWith(color: context.colors.brand, letterSpacing: 0.6)),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

/// Renders [text], tinting the first occurrence of [highlight] (the matched
/// search segment) so reviewers see *why* a candidate surfaced.
class _Highlighted extends StatelessWidget {
  const _Highlighted({required this.text, required this.highlight});
  final String text;
  final String? highlight;

  @override
  Widget build(BuildContext context) {
    final base = context.text.bodyMedium!.copyWith(color: context.colors.textPrimary);
    final h = highlight?.trim() ?? '';
    if (h.isEmpty) return Text(text, style: base);

    final lower = text.toLowerCase();
    final idx = lower.indexOf(h.toLowerCase());
    if (idx < 0) return Text(text, style: base);

    return RichText(
      text: TextSpan(
        style: base,
        children: [
          TextSpan(text: text.substring(0, idx)),
          TextSpan(
            text: text.substring(idx, idx + h.length),
            style: base.copyWith(
              backgroundColor: context.colors.highlightSemantic,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(text: text.substring(idx + h.length)),
        ],
      ),
    );
  }
}
