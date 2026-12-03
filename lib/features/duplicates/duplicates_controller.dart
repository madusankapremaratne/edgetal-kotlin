import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models/resume.dart';
import '../../data/repository/resume_repository.dart';
import '../../domain/dedup/duplicate_detector.dart';
import '../jobs/jobs_controller.dart';

class DuplicatesState {
  const DuplicatesState({
    this.loading = true,
    this.pairs = const [],
    this.error,
  });

  final bool loading;
  final List<DuplicatePair> pairs;
  final String? error;

  DuplicatesState copyWith({
    bool? loading,
    List<DuplicatePair>? pairs,
    String? error,
  }) {
    return DuplicatesState(
      loading: loading ?? this.loading,
      pairs: pairs ?? this.pairs,
      error: error,
    );
  }
}

class DuplicatesController extends StateNotifier<DuplicatesState> {
  DuplicatesController(this._repo, this._ref) : super(const DuplicatesState()) {
    load();
  }

  final ResumeRepository _repo;
  final Ref _ref;

  Future<void> load() async {
    try {
      final resumes = await _repo.getAllResumes();
      state = state.copyWith(
        loading: false,
        pairs: DuplicateDetector.findDuplicates(resumes),
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  /// Merges [pair] into a single candidate record, keeping [keep] (filling in
  /// any blank fields from the other record) and discarding the other side.
  /// The discarded candidate's job-pipeline history is carried over to [keep].
  Future<void> merge(DuplicatePair pair, Resume keep) async {
    final discard = keep.id == pair.a.id ? pair.b : pair.a;
    await _repo.mergeResumes(keep, discard);
    _ref
        .read(jobsControllerProvider.notifier)
        .repointCandidateId(discard.id.toString(), keep.id.toString());
    _ref.read(libraryRevisionProvider.notifier).state++;
    await load();
  }
}

final duplicatesControllerProvider =
    StateNotifierProvider<DuplicatesController, DuplicatesState>((ref) {
  ref.watch(libraryRevisionProvider);
  return DuplicatesController(ref.watch(resumeRepositoryProvider), ref);
});
