import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models/job.dart';
import '../../data/models/resume.dart';
import 'jobs_controller.dart';

class JobMatch {
  const JobMatch({required this.resume, required this.score});
  final Resume resume;
  final double score;
}

/// Ranks the whole talent pool against a job's title/description/required
/// skills using the same on-device vector search as free-text Search — turns
/// the "AI Matches" tab from a flat candidate list into relevance-ranked
/// matching. Falls back to embedding the job on the fly if it predates
/// having a stored embedding (e.g. the seeded demo jobs).
final jobMatchesProvider =
    FutureProvider.family<List<JobMatch>, String>((ref, jobId) async {
  final jobsState = ref.watch(jobsControllerProvider);
  final job = jobsState.jobs.cast<JobRole?>().firstWhere(
        (j) => j?.id == jobId,
        orElse: () => null,
      );
  if (job == null) return [];

  ref.watch(libraryRevisionProvider);
  final repo = ref.watch(resumeRepositoryProvider);
  final resumes = await repo.getAllResumes();
  if (resumes.isEmpty) return [];

  var queryVec = job.embedding;
  if (queryVec == null) {
    final embedder = ref.watch(embeddingProviderProvider);
    await embedder.initialize();
    final skills = job.requiredSkills.join(' ');
    queryVec = await embedder.embedText('${job.title} ${job.description} $skills');
  }

  final allEmbeddings = await repo.getAllEmbeddings();
  final byResume = {for (final r in resumes) r.id: r};

  if (allEmbeddings.isEmpty) {
    return [for (final r in resumes) JobMatch(resume: r, score: 0)];
  }

  final engine = ref.watch(vectorSearchEngineProvider);
  final results = await engine.search(
    queryVec,
    allEmbeddings,
    topK: allEmbeddings.length,
    similarityThreshold: 0,
  );

  final bestByResume = <int, double>{};
  for (final r in results) {
    final current = bestByResume[r.resumeId];
    if (current == null || r.similarityScore > current) {
      bestByResume[r.resumeId] = r.similarityScore;
    }
  }

  final matches = <JobMatch>[
    for (final entry in bestByResume.entries)
      if (byResume[entry.key] != null)
        JobMatch(resume: byResume[entry.key]!, score: entry.value),
  ]..sort((a, b) => b.score.compareTo(a.score));

  final ranked = matches.map((m) => m.resume.id).toSet();
  for (final r in resumes) {
    if (!ranked.contains(r.id)) matches.add(JobMatch(resume: r, score: 0));
  }

  return matches;
});
