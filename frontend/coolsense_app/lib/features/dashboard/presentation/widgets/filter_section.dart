import 'package:flutter/material.dart';

import '../../../../shared/ui/card.dart';
import '../../../../shared/ui/primitives.dart';
import '../../domain/floor_with_acs.dart';
import '../../domain/group.dart';

/// Groups + Floors/ACs filter tree. Matches the mockup's FilterSection:
/// a Groups accordion (with delete-per-group), a Floors accordion whose
/// each floor expands to a checkbox list of its ACs, a select-all/clear-all
/// row, and the "Add Group" entry point.
///
/// onDeleteGroup / onAddGroup are nullable: pass null for non-managers to
/// hide the delete icon and "+ Add Group" button entirely (Member role
/// cannot manage groups per RBAC).
class FilterSection extends StatelessWidget {
  const FilterSection({
    super.key,
    required this.groups,
    required this.selectedGroupIds,
    required this.onToggleGroup,
    required this.onDeleteGroup,
    required this.groupsOpen,
    required this.onGroupsOpenChanged,
    required this.floorsWithAcs,
    required this.expandedFloorIds,
    required this.onToggleFloorExpanded,
    required this.floorsOpen,
    required this.onFloorsOpenChanged,
    required this.selectedAcIds,
    required this.onToggleAc,
    required this.onSelectAllInFloor,
    required this.onClearAll,
    required this.onAddGroup,
    required this.selectedCount,
  });

  final List<AcGroup> groups;
  final Set<int> selectedGroupIds;
  final ValueChanged<int> onToggleGroup;
  final ValueChanged<int>? onDeleteGroup; // null = hide delete icon (Member)
  final bool groupsOpen;
  final ValueChanged<bool> onGroupsOpenChanged;
  final int selectedCount;

  final List<FloorWithAcs> floorsWithAcs;
  final Set<int> expandedFloorIds;
  final ValueChanged<int> onToggleFloorExpanded;
  final bool floorsOpen;
  final ValueChanged<bool> onFloorsOpenChanged;

  final Set<int> selectedAcIds;
  final ValueChanged<int> onToggleAc;
  final ValueChanged<List<int>> onSelectAllInFloor;
  final VoidCallback onClearAll;
  final VoidCallback? onAddGroup; // null = hide "+ Add Group" (Member)

  bool get _hasSelection =>
      selectedGroupIds.isNotEmpty || selectedAcIds.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'FILTERS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.5,
                ),
              ),
              Row(
                children: [
                  if (selectedCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Text(
                        '$selectedCount ${selectedCount == 1 ? 'AC' : 'ACs'} Selected',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                    ),
                  if (_hasSelection)
                    TextButton(
                      onPressed: onClearAll,
                      child: const Text('Clear All'),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),

          // ── Groups accordion ─────────────────────────────
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  onTap: () => onGroupsOpenChanged(!groupsOpen),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Groups',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Icon(
                          groupsOpen ? Icons.expand_less : Icons.expand_more,
                        ),
                      ],
                    ),
                  ),
                ),
                if (groupsOpen)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Column(
                      children: [
                        for (final g in groups)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () => onToggleGroup(g.id),
                                    child: Row(
                                      children: [
                                        AppCheckbox(
                                          checked: selectedGroupIds.contains(
                                            g.id,
                                          ),
                                          onToggle: () => onToggleGroup(g.id),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(g.groupName),
                                      ],
                                    ),
                                  ),
                                ),
                                if (onDeleteGroup != null)
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                    ),
                                    onPressed: () => onDeleteGroup!(g.id),
                                  ),
                              ],
                            ),
                          ),
                        if (groups.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text('No groups yet'),
                          ),
                        if (onAddGroup != null)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: onAddGroup,
                              child: const Text('+ Add Group'),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Floors accordion ─────────────────────────────
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  onTap: () => onFloorsOpenChanged(!floorsOpen),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Floors',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Icon(
                          floorsOpen ? Icons.expand_less : Icons.expand_more,
                        ),
                      ],
                    ),
                  ),
                ),
                if (floorsOpen)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Column(
                      children: [
                        for (final fw in floorsWithAcs)
                          _FloorTile(
                            floorWithAcs: fw,
                            expanded: expandedFloorIds.contains(fw.floor.id),
                            onToggleExpanded: () =>
                                onToggleFloorExpanded(fw.floor.id),
                            selectedAcIds: selectedAcIds,
                            onToggleAc: onToggleAc,
                            onSelectAllInFloor: onSelectAllInFloor,
                          ),
                        if (floorsWithAcs.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text('No floors yet'),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FloorTile extends StatelessWidget {
  const _FloorTile({
    required this.floorWithAcs,
    required this.expanded,
    required this.onToggleExpanded,
    required this.selectedAcIds,
    required this.onToggleAc,
    required this.onSelectAllInFloor,
  });

  final FloorWithAcs floorWithAcs;
  final bool expanded;
  final VoidCallback onToggleExpanded;
  final Set<int> selectedAcIds;
  final ValueChanged<int> onToggleAc;
  final ValueChanged<List<int>> onSelectAllInFloor;

  @override
  Widget build(BuildContext context) {
    final acs = floorWithAcs.acs;
    final acIds = acs.map((a) => a.id).toList();
    final allSelected = acIds.isNotEmpty && acIds.every(selectedAcIds.contains);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: onToggleExpanded,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  floorWithAcs.floor.floorName,
                  style: const TextStyle(fontSize: 15),
                ),
                Icon(
                  expanded ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
        if (expanded) ...[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 4),
            child: InkWell(
              onTap: () => onSelectAllInFloor(acIds),
              child: Row(
                children: [
                  AppCheckbox(
                    checked: allSelected,
                    onToggle: () => onSelectAllInFloor(acIds),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Select All ACs',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
          for (final ac in acs)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: InkWell(
                onTap: () => onToggleAc(ac.id),
                child: Row(
                  children: [
                    AppCheckbox(
                      checked: selectedAcIds.contains(ac.id),
                      onToggle: () => onToggleAc(ac.id),
                    ),
                    const SizedBox(width: 10),
                    Text(ac.deviceName),
                  ],
                ),
              ),
            ),
        ],
        const Divider(height: 20),
      ],
    );
  }
}
