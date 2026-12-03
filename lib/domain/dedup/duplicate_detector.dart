import '../../data/models/resume.dart';

/// How confident a [DuplicatePair] match is.
enum DuplicateMatchType {
  /// Normalized email or phone number matched exactly.
  exact,

  /// No exact email/phone match, but the full names are highly similar.
  possibleName,
}

/// Two candidates the detector believes may be the same person.
class DuplicatePair {
  const DuplicatePair({required this.a, required this.b, required this.type});

  final Resume a;
  final Resume b;
  final DuplicateMatchType type;
}

/// Finds likely-duplicate candidates in a talent pool.
///
/// Pure logic, no persistence/UI dependencies, so it's cheap to unit test.
class DuplicateDetector {
  /// Strips everything but digits and keeps only the last 9 — enough to
  /// cover a local subscriber number — so "+94 77 123 4567" and
  /// "0771234567" compare equal regardless of country code or leading '0'.
  static String normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    return digits.length > 9 ? digits.substring(digits.length - 9) : digits;
  }

  static String normalizeEmail(String raw) => raw.trim().toLowerCase();

  static String _normalizeName(String raw) =>
      raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Similarity in `[0, 1]` between two full names, based on normalized
  /// Levenshtein edit distance. 1.0 means identical.
  static double nameSimilarity(String a, String b) {
    final na = _normalizeName(a);
    final nb = _normalizeName(b);
    if (na.isEmpty || nb.isEmpty) return 0;
    if (na == nb) return 1;
    final distance = _levenshtein(na, nb);
    final maxLen = na.length > nb.length ? na.length : nb.length;
    return 1 - (distance / maxLen);
  }

  static int _levenshtein(String a, String b) {
    final la = a.length;
    final lb = b.length;
    var prev = List<int>.generate(lb + 1, (j) => j);
    var curr = List<int>.filled(lb + 1, 0);
    for (var i = 1; i <= la; i++) {
      curr[0] = i;
      for (var j = 1; j <= lb; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        curr[j] = [
          curr[j - 1] + 1,
          prev[j] + 1,
          prev[j - 1] + cost,
        ].reduce((x, y) => x < y ? x : y);
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[lb];
  }

  /// Scans [resumes] for likely duplicates.
  ///
  /// Exact email/phone matches are found by bucketing (cheap), then a
  /// name-similarity pass runs only over the records left unmatched by the
  /// exact tier — fine at recruiter-scale pool sizes without needing an index.
  static List<DuplicatePair> findDuplicates(
    List<Resume> resumes, {
    double nameThreshold = 0.85,
  }) {
    final pairs = <DuplicatePair>[];
    final matchedIds = <int>{};

    final byEmail = <String, List<Resume>>{};
    final byPhone = <String, List<Resume>>{};
    for (final r in resumes) {
      final email = normalizeEmail(r.email);
      if (email.isNotEmpty) byEmail.putIfAbsent(email, () => []).add(r);
      final phone = normalizePhone(r.phoneNumber);
      if (phone.isNotEmpty) byPhone.putIfAbsent(phone, () => []).add(r);
    }

    void addExactBucketPairs(Map<String, List<Resume>> buckets) {
      for (final group in buckets.values) {
        if (group.length < 2) continue;
        for (var i = 0; i < group.length; i++) {
          for (var j = i + 1; j < group.length; j++) {
            pairs.add(DuplicatePair(
              a: group[i],
              b: group[j],
              type: DuplicateMatchType.exact,
            ));
            matchedIds..add(group[i].id)..add(group[j].id);
          }
        }
      }
    }

    addExactBucketPairs(byEmail);
    addExactBucketPairs(byPhone);

    final unmatched =
        resumes.where((r) => !matchedIds.contains(r.id)).toList();
    for (var i = 0; i < unmatched.length; i++) {
      for (var j = i + 1; j < unmatched.length; j++) {
        final sim = nameSimilarity(unmatched[i].fullName, unmatched[j].fullName);
        if (sim >= nameThreshold) {
          pairs.add(DuplicatePair(
            a: unmatched[i],
            b: unmatched[j],
            type: DuplicateMatchType.possibleName,
          ));
        }
      }
    }

    return pairs;
  }
}
