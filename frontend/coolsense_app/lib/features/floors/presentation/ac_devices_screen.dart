import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../shared/ui/card.dart';
import '../../../shared/ui/primitives.dart';
import '../../auth/domain/auth_provider.dart';
import '../data/ac_api.dart';
import '../domain/ac.dart';
import '../domain/floor.dart';
import 'add_ac_screen.dart';

/// Pushed route — owns its Scaffold/TopBar (showBack: true, onAddTap
/// wired directly since this isn't a shell tab, unlike FloorScreen).
///
/// Manager-only: the "+" AppBar action and the per-AC delete ("✕") button
/// are both gated on AuthProvider.isManager — Members can view/settings/
/// remote an AC but cannot register or remove one (per RBAC).
///
/// TODO: `onSettings`/`onRemote` below just show a snackbar placeholder.
/// Wiring these to the real ac_settings/dashboard remote screens needs
/// dashboard_screen.dart's actual constructor — send it and I'll finish
/// this.
class AcDevicesScreen extends StatefulWidget {
  const AcDevicesScreen({super.key, required this.floor, required this.acApi});

  final Floor floor;
  final AcApi acApi;

  @override
  State<AcDevicesScreen> createState() => _AcDevicesScreenState();
}

class _AcDevicesScreenState extends State<AcDevicesScreen> {
  List<Ac> _acs = [];
  bool _loading = true;
  String? _error;
  String _search = '';
  Timer? _debounce;
  int? _deleteTargetId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final acs = await widget.acApi.listAcs(
        widget.floor.id,
        search: _search.isEmpty ? null : _search,
      );
      setState(() {
        _acs = acs;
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

  Future<void> _openAddAc() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            AddAcScreen(floorId: widget.floor.id, acApi: widget.acApi),
      ),
    );
    if (created == true) _load();
  }

  Future<void> _doDelete(int acId) async {
    try {
      await widget.acApi.deleteAc(acId);
      setState(() => _deleteTargetId = null);
      _load();
    } on ApiException catch (e) {
      setState(() => _deleteTargetId = null);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  void _onSettings(Ac ac) {
    // TODO: navigate to per-AC settings once dashboard_service.dart's
    // fetchSettings/applyUpdate wiring for a single AC id is confirmed.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Settings for ${ac.deviceName} — TODO')),
    );
  }

  void _onRemote(Ac ac) {
    // TODO: navigate to dashboard_screen.dart's remote view scoped to [ac.id].
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Remote for ${ac.deviceName} — TODO')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AuthProvider>().isManager;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.floor.floorName),
        actions: [
          if (isManager)
            IconButton(icon: const Icon(Icons.add), onPressed: _openAddAc),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  onChanged: _onSearchChanged,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search, size: 16),
                    hintText: 'Search AC Devices...',
                  ),
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(child: Text(_error!))
                    : _acs.isEmpty
                    ? const Center(
                        child: Text('No AC devices on this floor yet'),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _acs.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, i) => _AcTile(
                            ac: _acs[i],
                            onDelete: isManager
                                ? () => setState(
                                    () => _deleteTargetId = _acs[i].id,
                                  )
                                : null,
                            onSettings: () => _onSettings(_acs[i]),
                            onRemote: () => _onRemote(_acs[i]),
                          ),
                        ),
                      ),
              ),
            ],
          ),
          if (_deleteTargetId != null)
            _DeleteAcSheet(
              deviceName: _acs
                  .firstWhere((a) => a.id == _deleteTargetId)
                  .deviceName,
              onCancel: () => setState(() => _deleteTargetId = null),
              onConfirm: () => _doDelete(_deleteTargetId!),
            ),
        ],
      ),
    );
  }
}

class _AcTile extends StatelessWidget {
  const _AcTile({
    required this.ac,
    required this.onDelete,
    required this.onSettings,
    required this.onRemote,
  });

  final Ac ac;
  final VoidCallback? onDelete; // null = hide delete button (Member)
  final VoidCallback onSettings;
  final VoidCallback onRemote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // A brand-new AC has no ac_settings row yet, so is_power_on/temperature
    // come back null until it reports its first state. Compute once and
    // reuse below instead of null-checking ac.isPowerOn at every call site.
    final hasSettings = ac.isPowerOn != null;
    final isOn = ac.isPowerOn == true;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ac.deviceName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${ac.brand} · ${ac.model}',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: !hasSettings
                        ? theme.colorScheme.outline
                        : (isOn
                              ? theme.colorScheme.onSurface
                              : theme.dividerColor),
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  !hasSettings ? '—' : (isOn ? 'ON' : 'OFF'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                    color: !hasSettings
                        ? theme.colorScheme.outline
                        : (isOn ? null : theme.colorScheme.outline),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.thermostat,
                size: 13,
                color: theme.colorScheme.outline,
              ),
              const SizedBox(width: 6),
              Text(
                ac.temperature != null ? '${ac.temperature}°C' : '—',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (onDelete != null) ...[
                IconButton(
                  icon: const Icon(Icons.close, size: 15),
                  onPressed: onDelete,
                  style: IconButton.styleFrom(
                    side: BorderSide(color: theme.dividerColor, width: 2),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              OutlineBtn(
                label: 'Settings',
                icon: const Icon(Icons.settings, size: 14),
                onPressed: onSettings,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onRemote,
                  icon: const Icon(Icons.podcasts, size: 14),
                  label: const Text(
                    'REMOTE',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DeleteAcSheet extends StatelessWidget {
  const _DeleteAcSheet({
    required this.deviceName,
    required this.onCancel,
    required this.onConfirm,
  });

  final String deviceName;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.4),
        alignment: Alignment.bottomCenter,
        child: SafeArea(
          top: false,
          child: AppCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Remove "$deviceName"?',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'This AC will be permanently removed from this floor.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onCancel,
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onConfirm,
                        child: const Text('Delete'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
