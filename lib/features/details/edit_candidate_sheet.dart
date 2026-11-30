import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_x.dart';
import '../../data/models/resume.dart';
import 'details_controller.dart';

/// Lets a recruiter correct an imported candidate's details in place —
/// everything stays editable even after the CSV/folder import that created it.
Future<void> showEditCandidateSheet(
  BuildContext context,
  WidgetRef ref,
  Resume resume,
) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (sheetContext) => _EditCandidateSheet(resume: resume, ref: ref),
  );
}

class _EditCandidateSheet extends StatefulWidget {
  const _EditCandidateSheet({required this.resume, required this.ref});
  final Resume resume;
  final WidgetRef ref;

  @override
  State<_EditCandidateSheet> createState() => _EditCandidateSheetState();
}

class _EditCandidateSheetState extends State<_EditCandidateSheet> {
  late final _fullName = TextEditingController(text: widget.resume.fullName);
  late final _email = TextEditingController(text: widget.resume.email);
  late final _phone = TextEditingController(text: widget.resume.phoneNumber);
  late final _category = TextEditingController(text: widget.resume.category);
  late final _summary = TextEditingController(text: widget.resume.summary);
  late final _skills = TextEditingController(text: widget.resume.skills);
  late final _experience = TextEditingController(text: widget.resume.experience);
  late final _education = TextEditingController(text: widget.resume.education);
  late final _certifications =
      TextEditingController(text: widget.resume.certifications);
  bool _saving = false;

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _phone.dispose();
    _category.dispose();
    _summary.dispose();
    _skills.dispose();
    _experience.dispose();
    _education.dispose();
    _certifications.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final updated = widget.resume.copyWith(
      fullName: _fullName.text.trim(),
      email: _email.text.trim(),
      phoneNumber: _phone.text.trim(),
      category: _category.text.trim(),
      summary: _summary.text.trim(),
      skills: _skills.text.trim(),
      experience: _experience.text.trim(),
      education: _education.text.trim(),
      certifications: _certifications.text.trim(),
    );
    await widget.ref
        .read(detailsControllerProvider((id: widget.resume.id, highlight: null))
            .notifier)
        .save(updated);
    if (mounted) Navigator.pop(context);
  }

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
            Text('Edit candidate', style: context.text.titleMedium),
            const SizedBox(height: AppSpacing.lg),
            _field(_fullName, 'Full name'),
            _field(_email, 'Email'),
            _field(_phone, 'Phone'),
            _field(_category, 'Category / role'),
            _field(_summary, 'Summary', maxLines: 3),
            _field(_skills, 'Skills (comma separated)', maxLines: 2),
            _field(_experience, 'Experience', maxLines: 4),
            _field(_education, 'Education', maxLines: 3),
            _field(_certifications, 'Certifications', maxLines: 2),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Saving…' : 'Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController controller, String label, {int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
