import '../../core/theme/app_palette.dart';

/// Every pipeline stage a candidate can be in for a job, in pipeline order.
/// 'Rejected' is a terminal stage distinct from removing a candidate from the
/// pipeline entirely — it keeps a record of the decision.
const kJobStages = [
  'Shortlisted',
  'Contacted',
  'Interviewing',
  'Offer',
  'Placed',
  'Rejected',
];

/// One accent color per pipeline stage, shared between the Jobs list, the Job
/// Detail screen's AI Matches/Pipeline tabs, and the Candidates screens so a
/// stage reads the same color everywhere.
const stageColors = {
  'Shortlisted': AppPalette.oceanTeal,
  'Contacted': AppPalette.indigo500,
  'Interviewing': AppPalette.warmGold,
  'Offer': AppPalette.vibrantAmber,
  'Placed': AppPalette.privacyEmerald,
  'Rejected': AppPalette.red500,
};
