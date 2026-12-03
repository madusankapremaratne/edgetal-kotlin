/// A plain-language explanation of why a candidate surfaced for a search,
/// shown alongside the match percentage so a recruiter sees the reasoning,
/// not just a number — used on the Search screen's result cards and on the
/// Candidate Profile when it's opened from a search result.
String matchExplanation({
  required String segmentType,
  required String segmentText,
  required double similarityScore,
}) {
  final pct = (similarityScore * 100).round();
  final section = segmentType.trim().isEmpty ? 'profile' : segmentType.trim().toLowerCase();
  final confidence = pct >= 75
      ? 'a strong match'
      : pct >= 50
          ? 'a moderate match'
          : 'a loose match';
  final snippet = segmentText.trim();
  final quoted = snippet.length > 140 ? '${snippet.substring(0, 140)}…' : snippet;
  return 'This is $confidence ($pct%) — their $section mentions "$quoted", which closely relates to your search.';
}
