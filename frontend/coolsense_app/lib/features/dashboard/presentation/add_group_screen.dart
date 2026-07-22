import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/ui/card.dart';
import '../../../shared/ui/primitives.dart';
import '../domain/dashboard_provider.dart';

/// Screen 3A — Add Group. Pushed from DashboardScreen's "+ Add Group"
/// entry point. Reuses the already-loaded floors/ACs from
/// DashboardProvider rather than fetching again.
class AddGroupScreen extends StatefulWidget {
  const AddGroupScreen({super.key});

  @override
  State<AddGroupScreen> createState() => _AddGroupScreenState();
}

class _AddGroupScreenState extends State<AddGroupScreen> {
  final _nameController = TextEditingController();
  final Set<int> _selected = {};
  final Set<int> _expandedFloorIds = {};
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _toggleAc(int acId) {
    setState(() {
      if (!_selected.add(acId)) _selected.remove(acId);
    });
  }

  void _selectAllInFloor(List<int> acIds) {
    setState(() {
      final allSelected = acIds.every(_selected.contains);
      if (allSelected) {
        _selected.removeAll(acIds);
      } else {
        _selected.addAll(acIds);
      }
    });
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Group name is required');
      return;
    }
    if (_selected.isEmpty) {
      setState(() => _error = 'Select at least one AC');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await context.read<DashboardProvider>().createGroup(name, acIds: _selected.toList());
      // createGroup() on the provider builds acIds from effectiveAcIds
      // (the Dashboard's own selection) — see note below, this needs a
      // provider-level fix before this screen works correctly.
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dash = context.watch<DashboardProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Add Group')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WireInput(label: 'Group Name', controller: _nameController),
            const SizedBox(height: 16),
            const Text(
              'SELECT ACS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            for (final fw in dash.floorsWithAcs)
              _FloorAccordion(
                floorName: fw.floor.floorName,
                acIds: fw.acs.map((a) => a.id).toList(),
                acNames: {for (final a in fw.acs) a.id: a.deviceName},
                expanded: _expandedFloorIds.contains(fw.floor.id),
                onToggleExpanded: () => setState(() {
                  if (!_expandedFloorIds.add(fw.floor.id)) {
                    _expandedFloorIds.remove(fw.floor.id);
                  }
                }),
                selected: _selected,
                onToggleAc: _toggleAc,
                onSelectAll: _selectAllInFloor,
              ),
            if (_selected.isNotEmpty)
              AppCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('ACs Selected'),
                    Text(
                      '${_selected.length} Devices',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 16),
            PrimaryBtn(label: 'Save Group', onPressed: _save, loading: _saving),
          ],
        ),
      ),
    );
  }
}

class _FloorAccordion extends StatelessWidget {
  const _FloorAccordion({
    required this.floorName,
    required this.acIds,
    required this.acNames,
    required this.expanded,
    required this.onToggleExpanded,
    required this.selected,
    required this.onToggleAc,
    required this.onSelectAll,
  });

  final String floorName;
  final List<int> acIds;
  final Map<int, String> acNames;
  final bool expanded;
  final VoidCallback onToggleExpanded;
  final Set<int> selected;
  final ValueChanged<int> onToggleAc;
  final ValueChanged<List<int>> onSelectAll;

  @override
  Widget build(BuildContext context) {
    final allSelected = acIds.isNotEmpty && acIds.every(selected.contains);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: onToggleExpanded,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(floorName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                    Icon(expanded ? Icons.expand_less : Icons.expand_more),
                  ],
                ),
              ),
            ),
            if (expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => onSelectAll(acIds),
                      child: Row(
                        children: [
                          AppCheckbox(checked: allSelected, onToggle: () => onSelectAll(acIds)),
                          const SizedBox(width: 10),
                          const Text('Select All ACs', style: TextStyle(fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final id in acIds)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: () => onToggleAc(id),
                          child: Row(
                            children: [
                              AppCheckbox(checked: selected.contains(id), onToggle: () => onToggleAc(id)),
                              const SizedBox(width: 10),
                              Text(acNames[id] ?? ''),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}