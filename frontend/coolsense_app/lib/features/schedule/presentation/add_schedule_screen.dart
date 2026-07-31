import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/constants.dart';
import '../../../core/constants/enum.dart';
import '../../../shared/ui/top_bar.dart';
import '../../../shared/ui/primitives.dart';
import '../../../shared/ui/day_chip.dart';
import '../../../shared/ui/status_toggle_btn.dart';
import '../../dashboard/data/dashboard_service.dart';
import '../../dashboard/domain/group.dart';
import '../data/schedule_api.dart';
import '../domain/assignment.dart';
import '../domain/schedule.dart';
import 'assign_picker.dart';

const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

// Display label -> AcMode.apiValue, built from the enum so wire values
// never drift from core/constants/enums.dart.
final _modeOptions = {for (final m in AcMode.values) m.apiValue: _titleCase(m.apiValue)};
final _fanOptions = {for (final f in FanSpeed.values) f.apiValue: _titleCase(f.apiValue)};

String _titleCase(String s) => s[0].toUpperCase() + s.substring(1);

class AddScheduleScreen extends StatefulWidget {
  const AddScheduleScreen({
    super.key,
    required this.floorsWithAcs,
    required this.groups,
    this.editingSchedule,
    this.initialAssignLabel,
  });

  final List<FloorWithAcs> floorsWithAcs;
  final List<AcGroup> groups;
  final Schedule? editingSchedule;
  // Best-effort label resolved by the list screen (AssignPicker itself
  // can't reverse-derive a label from ac_ids alone).
  final String? initialAssignLabel;

  @override
  State<AddScheduleScreen> createState() => _AddScheduleScreenState();
}

class _AddScheduleScreenState extends State<AddScheduleScreen> {
  late final _nameController = TextEditingController(text: widget.editingSchedule?.scheduleName ?? '');
  late Assignment _assignment;
  late String _mode;
  late String _fanSpeed;
  late List<bool> _days;
  late TimeOfDay _start;
  late TimeOfDay _end;
  late double _temperature;
  late bool _power;
  late bool _eco;
  late bool _active;
  bool _touched = false;
  bool _saving = false;

  bool get _isEditing => widget.editingSchedule != null;

  @override
  void initState() {
    super.initState();
    final s = widget.editingSchedule;
    _assignment = s != null
        ? Assignment(label: widget.initialAssignLabel ?? '${s.acIds.length} ACs', acIds: s.acIds)
        : Assignment.empty;
    _mode = s?.mode ?? AcMode.cool.apiValue;
    _fanSpeed = s?.fanSpeed ?? FanSpeed.auto.apiValue;
    _days = s?.daysAsBoolList ?? List.filled(7, false);
    _start = s != null ? ScheduleTimeUtils.fromApi(s.startTime) : const TimeOfDay(hour: 8, minute: 0);
    _end = s != null ? ScheduleTimeUtils.fromApi(s.endTime) : const TimeOfDay(hour: 18, minute: 0);
    _temperature = s?.temperature ?? 22.0;
    _power = s?.isPowerOn ?? true;
    _eco = s?.ecoMode ?? false;
    _active = s?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool get _canSave => _nameController.text.trim().isNotEmpty && _assignment.acIds.isNotEmpty;

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(context: context, initialTime: isStart ? _start : _end);
    if (picked == null) return;
    setState(() => isStart ? _start = picked : _end = picked);
  }

  Future<void> _save() async {
    setState(() => _touched = true);
    if (!_canSave) return;

    setState(() => _saving = true);
    final req = ScheduleWriteRequest(
      acIds: _assignment.acIds,
      scheduleName: _nameController.text.trim(),
      daysOfWeek: [for (var i = 0; i < 7; i++) if (_days[i]) i],
      startTime: ScheduleTimeUtils.toApi(_start),
      endTime: ScheduleTimeUtils.toApi(_end),
      isPowerOn: _power,
      temperature: _temperature,
      fanSpeed: _fanSpeed,
      mode: _mode,
      ecoMode: _eco,
      isActive: _active,
    );

    try {
      final scheduleApi = context.read<ScheduleApi>();
      if (_isEditing) {
        await scheduleApi.updateSchedule(widget.editingSchedule!.id, req);
      } else {
        await scheduleApi.createSchedule(req);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // Future<void> _delete() async {
  //   final id = widget.editingSchedule?.id;
  //   if (id == null) return;
  //   setState(() => _saving = true);
  //   try {
  //     await context.read<ScheduleApi>().deleteSchedule(id);
  //     if (mounted) Navigator.of(context).pop(true);
  //   } catch (e) {
  //     if (mounted) {
  //       ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
  //     }
  //   } finally {
  //     if (mounted) setState(() => _saving = false);
  //   }
  // }

// Future<void> _delete() async {
//   final id = widget.editingSchedule?.id;
//   if (id == null) return;

//   final scheduleName = _nameController.text.trim();

//   setState(() => _saving = true);

//   try {
//     await context.read<ScheduleApi>().deleteSchedule(id);

//     if (!mounted) return;

//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text('Schedule "$scheduleName" deleted successfully.'),
//       ),
//     );

//     Navigator.of(context).pop(true);
//   } catch (e) {
//     // Temporary workaround because backend returns 404 after successful delete
//     if (e.toString().contains("Schedule could not be found")) {
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Schedule "$scheduleName" deleted successfully.'),
//         ),
//       );

//       Navigator.of(context).pop(true);
//       return;
//     }

//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Delete failed: $e')),
//       );
//     }
//   } finally {
//     if (mounted) {
//       setState(() => _saving = false);
//     }
//   }
// }


Future<void> _delete() async {
  final id = widget.editingSchedule?.id;
  if (id == null) return;

  final scheduleName = _nameController.text.trim();

  setState(() => _saving = true);

  try {
    print("Before delete"); // <-- ADD HERE

    await context.read<ScheduleApi>().deleteSchedule(id);

    print("Delete succeeded"); // <-- ADD HERE

    if (!mounted) return;

    // ScaffoldMessenger.of(context).showSnackBar(
    //   SnackBar(
    //     content: Text('Schedule "$scheduleName" deleted successfully.'),
    //   ),
    // );

    // Navigator.of(context).pop(true);
    ScaffoldMessenger.of(context).showSnackBar(
  SnackBar(
    content: Text('Schedule "$scheduleName" deleted successfully.'),
    duration: const Duration(seconds: 2),
  ),
);

// Wait so the user can read the message.
await Future.delayed(const Duration(seconds: 2));

if (mounted) {
  // Navigator.of(context).pop(true);
}

  } catch (e) {
    print("Delete failed: $e"); // <-- ADD HERE

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  } finally {
    if (mounted) {
      setState(() => _saving = false);
    }
  }
}



  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: CoolSenseTopBar(
        title: _isEditing ? 'Edit Schedule' : 'Add Schedule',
        showBack: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WireInput(label: 'Schedule Name', controller: _nameController),
                  if (_touched && _nameController.text.trim().isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('Give the schedule a name.', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
                    ),
                  const SizedBox(height: AppSpacing.lg),

                  AssignPicker(
                    label: 'Assign AC / Group',
                    value: _assignment,
                    onChanged: (a) => setState(() => _assignment = a),
                    floorsWithAcs: widget.floorsWithAcs,
                    groups: widget.groups,
                  ),
                  if (_touched && _assignment.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('Choose what this schedule controls.', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
                    ),
                  const SizedBox(height: AppSpacing.lg),

                  DropdownInput(
                    label: 'Operation Mode',
                    value: _mode,
                    items: _modeOptions,
                    onChanged: (v) => setState(() => _mode = v),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  DropdownInput(
                    label: 'Fan Speed',
                    value: _fanSpeed,
                    items: _fanOptions,
                    onChanged: (v) => setState(() => _fanSpeed = v),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  Text('DAYS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 1.5, color: theme.colorScheme.outline)),
                  const SizedBox(height: 8),
                  Row(children: [
                    for (var i = 0; i < 7; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _days[i] = !_days[i]),
                          child: DayChip(day: _dayLetters[i], active: _days[i]),
                        ),
                      ),
                  ]),
                  const SizedBox(height: AppSpacing.lg),

                  Row(children: [
                    Expanded(child: _TimeField(label: 'Start Time', time: _start, onTap: () => _pickTime(isStart: true))),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: _TimeField(label: 'End Time', time: _end, onTap: () => _pickTime(isStart: false))),
                  ]),
                  const SizedBox(height: AppSpacing.lg),

                  Text('TARGET TEMPERATURE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 1.5, color: theme.colorScheme.outline)),
                  const SizedBox(height: 8),
                  Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    decoration: BoxDecoration(border: Border.all(color: theme.dividerColor), borderRadius: BorderRadius.circular(AppSpacing.buttonRadius)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove),
                          onPressed: () => setState(() => _temperature = (_temperature - AcConstants.temperatureStep).clamp(AcConstants.minTemperature, AcConstants.maxTemperature)),
                        ),
                        Text('${_temperature.toStringAsFixed(_temperature % 1 == 0 ? 0 : 1)}°C', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: () => setState(() => _temperature = (_temperature + AcConstants.temperatureStep).clamp(AcConstants.minTemperature, AcConstants.maxTemperature)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  Text('DEVICE CONTROLS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 1.5, color: theme.colorScheme.outline)),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(border: Border.all(color: theme.dividerColor), borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.all(4),
                    child: Row(children: [
                      StatusToggleBtn(icon: Icons.power_settings_new, label: 'AC Power', on: _power, onToggle: () => setState(() => _power = !_power)),
                      Container(width: 1, height: 36, color: theme.dividerColor),
                      StatusToggleBtn(icon: Icons.eco, label: 'Eco', on: _eco, onToggle: () => setState(() => _eco = !_eco)),
                      Container(width: 1, height: 36, color: theme.dividerColor),
                      StatusToggleBtn(icon: Icons.access_time, label: 'Schedule', on: _active, onToggle: () => setState(() => _active = !_active)),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('The Schedule control turns this automation on or off.', style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurfaceVariant)),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: theme.dividerColor))),
              child: Column(children: [
                PrimaryBtn(
                  label: _isEditing ? 'Save Changes' : 'Create Schedule',
                  onPressed: _save,
                  loading: _saving,
                ),
                if (_isEditing) ...[
                  const SizedBox(height: AppSpacing.sm),
                  // OutlineBtn(label: 'Delete Schedule', onPressed: _saving ? null : _delete),
                  OutlineBtn(
  label: 'Delete Schedule',
  onPressed: _saving
      ? null
      : () {
          print("DELETE BUTTON PRESSED");
          _delete();
        },
),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({required this.label, required this.time, required this.onTap});
  final String label;
  final TimeOfDay time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 1.5, color: theme.colorScheme.outline)),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          child: Container(
            height: AppSpacing.inputHeight,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(border: Border.all(color: theme.dividerColor), borderRadius: BorderRadius.circular(AppSpacing.buttonRadius)),
            child: Row(children: [
              Expanded(child: Text(ScheduleTimeUtils.display(time))),
              Icon(Icons.access_time, size: 18, color: theme.colorScheme.onSurfaceVariant),
            ]),
          ),
        ),
      ],
    );
  }
}