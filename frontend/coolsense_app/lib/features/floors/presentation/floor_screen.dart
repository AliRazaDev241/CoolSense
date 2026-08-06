import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../shared/ui/card.dart';
import '../../../shared/ui/top_bar_actions.dart';
import '../../auth/domain/auth_provider.dart';
import '../data/ac_api.dart';
import '../data/floor_api.dart';
import '../data/floor_service.dart';
import '../domain/floor.dart';
import '../domain/floor_with_metrics.dart';
import 'ac_devices_screen.dart';
import 'add_floor_screen.dart';
import '../../dashboard/data/ac_settings_api.dart';
import '../data/brand_api.dart';
import 'skeleton_floor_screen.dart';

/// Tab body — lives inside dashboard_shell's persistent Scaffold/TopBar.
/// Registers its own "+" action via TopBarActionsController rather than
/// building its own AppBar (see top_bar_actions.dart).
///
/// Manager-only: the "+" top bar action and the per-floor delete icon are
/// both gated on AuthProvider.isManager — Members can view floors/metrics
/// but cannot create or delete floors (per RBAC).
class FloorScreen extends StatefulWidget {
  const FloorScreen({super.key, required this.buildingId});

  final int buildingId;

  @override
  State<FloorScreen> createState() => _FloorScreenState();
}

class _FloorScreenState extends State<FloorScreen> {
  late final FloorService _floorService;
  late final AcApi _acApi; // passed down to AcDevicesScreen
  late final BrandApi _brandApi; // passed down to AcDevicesScreen

  List<FloorWithMetrics> _floors = [];
  bool _loading = true;
  String? _error;
  String _search = '';
  Timer? _debounce;
  String? _confirmDeleteFloorName;

  @override
  void initState() {
    super.initState();
    final client = context.read<ApiClient>();
    _floorService = FloorService(FloorApi(client));
    _acApi = AcApi(client);
    _brandApi = BrandApi(client);

    // Defer until after first frame so context.read<TopBarActionsController>
    // isn't called during build of the parent.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final isManager = context.read<AuthProvider>().isManager;
      context.read<TopBarActionsController>().setAddAction(
        isManager ? _openAddFloor : null,
      );
    });

    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    context.read<TopBarActionsController>().clear();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final floors = await _floorService.loadFloorsWithMetrics(
        widget.buildingId,
        search: _search.isEmpty ? null : _search,
      );
      setState(() {
        _floors = floors;
        _loading = false;
      });
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Something went wrong: $e';
        _loading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _search = value;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _load);
  }

  Future<void> _openAddFloor() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddFloorScreen(buildingId: widget.buildingId),
      ),
    );
    if (created == true) _load();
  }

  Future<void> _openFloor(Floor floor) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AcDevicesScreen(
          floor: floor,
          acApi: _acApi,
          acSettingsApi: context.read<AcSettingsApi>(),
          brandApi: _brandApi,
        ),
      ),
    );
    _load(); // AC add/delete on that screen can change totals/metrics here
  }

  Future<void> _doDelete(Floor floor) async {
    try {
      await _floorService.deleteFloor(floor.id);
      setState(() => _confirmDeleteFloorName = null);
      _load();
    } on ApiException catch (e) {
      setState(() => _confirmDeleteFloorName = null);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SkeletonFloorScreen();
    }

    final isManager = context.watch<AuthProvider>().isManager;

    final totalAcs = _floors.fold<int>(0, (s, f) => s + f.metrics.totalAcs);
    final totalActive = _floors.fold<int>(0, (s, f) => s + f.metrics.activeAcs);
    final totalIdle = _floors.fold<int>(0, (s, f) => s + f.metrics.idleAcs);
    final tempSamples = _floors
        .where((f) => f.metrics.avgTemperature != null)
        .toList();
    final avgTemp = tempSamples.isEmpty
        ? null
        : tempSamples.fold<double>(0, (s, f) => s + f.metrics.avgTemperature!) /
              tempSamples.length;

    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: TextField(
                onChanged: _onSearchChanged,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search, size: 16),
                  hintText: 'Search Floor...',
                ),
              ),
            ),
            Expanded(
              child: _error != null
                  ? Center(child: Text(_error!))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        children: [
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 1.6,
                            children: [
                              _StatCard(label: 'Total ACs', value: '$totalAcs'),
                              _StatCard(label: 'Active', value: '$totalActive'),
                              _StatCard(label: 'Idle', value: '$totalIdle'),
                              _StatCard(
                                label: 'Avg Temp',
                                value: avgTemp == null
                                    ? '—'
                                    : '${avgTemp.round()}°C',
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          if (_floors.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Center(child: Text('No floors yet')),
                            )
                          else
                            ..._floors.map(
                              (f) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _FloorTile(
                                  data: f,
                                  onTap: () => _openFloor(f.floor),
                                  onDelete: isManager
                                      ? () => setState(
                                          () => _confirmDeleteFloorName =
                                              f.floor.floorName,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
        if (_confirmDeleteFloorName != null)
          _DeleteFloorDialog(
            floorName: _confirmDeleteFloorName!,
            onCancel: () => setState(() => _confirmDeleteFloorName = null),
            onConfirm: () => _doDelete(
              _floors
                  .firstWhere(
                    (f) => f.floor.floorName == _confirmDeleteFloorName,
                  )
                  .floor,
            ),
          ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
              color: theme.colorScheme.outline,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _FloorTile extends StatelessWidget {
  const _FloorTile({
    required this.data,
    required this.onTap,
    required this.onDelete,
  });

  final FloorWithMetrics data;
  final VoidCallback onTap;
  final VoidCallback? onDelete; // null = hide delete icon (Member)

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = data.metrics;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onTap,
                  child: Text(
                    data.floor.floorName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              if (onDelete != null)
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  onPressed: onDelete,
                  color: theme.colorScheme.outline,
                ),
              IconButton(
                icon: const Icon(Icons.chevron_right, size: 20),
                onPressed: onTap,
                color: theme.colorScheme.outline,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Chip('${m.activeAcs}/${m.totalAcs} ON'),
              _Chip(
                m.avgTemperature == null
                    ? '—'
                    : '${m.avgTemperature!.round()}°C',
                icon: Icons.thermostat,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, {this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: theme.colorScheme.outline),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _DeleteFloorDialog extends StatelessWidget {
  const _DeleteFloorDialog({
    required this.floorName,
    required this.onCancel,
    required this.onConfirm,
  });

  final String floorName;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.4),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: AppCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Delete Floor',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Text(
                'Remove $floorName and all its data? This also deletes every AC on it.',
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onCancel,
                      child: const Text('CANCEL'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: onConfirm,
                      child: const Text('DELETE'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
