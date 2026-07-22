// features/schedule/domain/assignment.dart

/// Resolved result of AssignPicker — what the schedule actually targets,
/// kept simple since the backend only ever wants a flat ac_ids list.
class Assignment {
  final String label; // display text, e.g. "Ground Floor" or "G1" or "Living Room AC"
  final List<int> acIds;

  const Assignment({required this.label, required this.acIds});

  static const empty = Assignment(label: '', acIds: []);

  bool get isEmpty => acIds.isEmpty;
}