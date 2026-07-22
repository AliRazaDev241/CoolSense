// features/schedule/presentation/assign_picker.dart
import 'package:flutter/material.dart';

import '../../../core/constants/constants.dart';
import '../../dashboard/data/dashboard_service.dart';
import '../../dashboard/domain/group.dart';
import '../domain/assignment.dart';

/// Matches App.tsx's AssignPicker: tap to open a bottom sheet listing
/// "All ACs", each floor, each group, and each individual AC — pick one,
/// sheet closes, selection resolves to a flat ac_ids list.
class AssignPicker extends StatelessWidget {
  const AssignPicker({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.floorsWithAcs,
    required this.groups,
  });

  final String label;
  final Assignment value;
  final ValueChanged<Assignment> onChanged;
  final List<FloorWithAcs> floorsWithAcs;
  final List<AcGroup> groups;

  Future<void> _open(BuildContext context) async {
    final theme = Theme.of(context);
    final picked = await showModalBottomSheet<Assignment>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final allAcIds = [
          for (final f in floorsWithAcs) for (final ac in f.acs) ac.id,
        ];
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            children: [
              _SectionHeader('All'),
              _Tile(
                title: 'All ACs',
                selected: value.label == 'All ACs',
                onTap: () => Navigator.pop(
                  sheetContext,
                  Assignment(label: 'All ACs', acIds: allAcIds),
                ),
              ),
              if (floorsWithAcs.isNotEmpty) _SectionHeader('Floors'),
              for (final f in floorsWithAcs)
                _Tile(
                  title: f.floor.floorName,
                  subtitle: '${f.acs.length} AC${f.acs.length == 1 ? '' : 's'}',
                  selected: value.label == f.floor.floorName,
                  onTap: () => Navigator.pop(
                    sheetContext,
                    Assignment(
                      label: f.floor.floorName,
                      acIds: f.acs.map((a) => a.id).toList(),
                    ),
                  ),
                ),
              if (groups.isNotEmpty) _SectionHeader('Groups'),
              for (final g in groups)
                _Tile(
                  title: g.groupName,
                  subtitle: '${g.acIds.length} AC${g.acIds.length == 1 ? '' : 's'}',
                  selected: value.label == g.groupName,
                  onTap: () => Navigator.pop(
                    sheetContext,
                    Assignment(label: g.groupName, acIds: g.acIds),
                  ),
                ),
              _SectionHeader('Individual ACs'),
              for (final f in floorsWithAcs)
                for (final ac in f.acs)
                  _Tile(
                    title: ac.deviceName,
                    subtitle: f.floor.floorName,
                    selected: value.label == ac.deviceName,
                    onTap: () => Navigator.pop(
                      sheetContext,
                      Assignment(label: ac.deviceName, acIds: [ac.id]),
                    ),
                  ),
            ],
          ),
        );
      },
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.5,
            color: theme.colorScheme.outline,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: () => _open(context),
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              border: Border.all(color: theme.dividerColor),
              borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value.isEmpty ? 'Select AC or Group' : value.label,
                    style: TextStyle(
                      color: value.isEmpty ? theme.colorScheme.onSurfaceVariant : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                Icon(Icons.expand_more, size: 20, color: theme.colorScheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 4),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.title, this.subtitle, required this.selected, required this.onTap});
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      trailing: selected ? Icon(Icons.check, color: theme.colorScheme.primary) : null,
      onTap: onTap,
    );
  }
}