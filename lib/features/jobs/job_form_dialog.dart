import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/job.dart';

/// The fields collected by [showJobFormDialog] — handed back to the caller so
/// it can decide whether to create a new [JobRole] or update an existing one
/// (each needs a different controller call and re-embedding step).
class JobFormResult {
  const JobFormResult({
    required this.title,
    required this.company,
    required this.description,
    required this.requiredSkills,
    required this.location,
    required this.employmentType,
    required this.status,
  });

  final String title;
  final String company;
  final String description;
  final List<String> requiredSkills;
  final String location;
  final String employmentType;
  final String status;
}

/// Shared "add" / "edit" form for a [JobRole] — used by the Jobs list's "New
/// job" action and the Job Detail screen's "Edit" action, so the two stay in
/// sync as the model grows.
Future<JobFormResult?> showJobFormDialog(
  BuildContext context, {
  JobRole? existing,
}) {
  final titleController = TextEditingController(text: existing?.title ?? '');
  final companyController = TextEditingController(text: existing?.company ?? '');
  final descriptionController =
      TextEditingController(text: existing?.description ?? '');
  final skillsController =
      TextEditingController(text: existing?.requiredSkills.join(', ') ?? '');
  final locationController =
      TextEditingController(text: existing?.location ?? 'Remote');
  var employmentType = existing?.employmentType ?? 'Full-Time';
  var status = existing?.status ?? 'Open';

  return showDialog<JobFormResult>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(existing == null ? 'Add New Job Role' : 'Edit Job Role'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Job Title *',
                  hintText: 'e.g. Senior Flutter Engineer',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: companyController,
                decoration: const InputDecoration(
                  labelText: 'Company / Team',
                  hintText: 'e.g. Mobile Engineering Team',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: locationController,
                decoration: const InputDecoration(
                  labelText: 'Location',
                  hintText: 'e.g. Remote or San Francisco, CA',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: employmentType,
                decoration: const InputDecoration(labelText: 'Employment Type'),
                items: const [
                  DropdownMenuItem(value: 'Full-Time', child: Text('Full-Time')),
                  DropdownMenuItem(value: 'Contract', child: Text('Contract')),
                  DropdownMenuItem(value: 'Part-Time', child: Text('Part-Time')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => employmentType = val);
                },
              ),
              if (existing != null) ...[
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'Open', child: Text('Open')),
                    DropdownMenuItem(value: 'Filled', child: Text('Filled')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => status = val);
                  },
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: skillsController,
                decoration: const InputDecoration(
                  labelText: 'Required Competencies (comma separated)',
                  hintText: 'e.g. Flutter, Dart, iOS, MediaPipe',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Job Description & Requirements *',
                  hintText: 'Paste complete role responsibilities and requirements...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppPalette.midnightNavy),
            onPressed: () {
              final title = titleController.text.trim();
              final description = descriptionController.text.trim();
              if (title.isEmpty || description.isEmpty) return;
              final skills = skillsController.text
                  .split(',')
                  .map((s) => s.trim())
                  .where((s) => s.isNotEmpty)
                  .toList();
              Navigator.pop(
                context,
                JobFormResult(
                  title: title,
                  company: companyController.text.trim().isEmpty
                      ? 'Internal Team'
                      : companyController.text.trim(),
                  description: description,
                  requiredSkills: skills,
                  location: locationController.text.trim().isEmpty
                      ? 'Remote'
                      : locationController.text.trim(),
                  employmentType: employmentType,
                  status: status,
                ),
              );
            },
            child: Text(existing == null ? 'Create Job' : 'Save'),
          ),
        ],
      ),
    ),
  );
}
