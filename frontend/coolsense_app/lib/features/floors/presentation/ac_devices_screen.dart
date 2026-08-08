import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../shared/ui/card.dart';
import '../../../shared/ui/primitives.dart';
import '../../auth/domain/auth_provider.dart';
import '../data/ac_api.dart';
import '../../dashboard/data/ac_settings_api.dart';
import '../domain/ac.dart';
import '../domain/floor.dart';
import 'add_ac_screen.dart';
import 'ac_settings_screen.dart';
import '../../dashboard/domain/dashboard_provider.dart';
import '../../../shared/ui/bottom_nav.dart';
import '../../../shared/ui/shell_tab_controller.dart';
import '../data/brand_api.dart';
import 'skeleton_ac_devices_screen.dart';

/// Pushed route — owns its Scaffold/TopBar.
///
/// Gating (Manager or technician only, via AuthProvider.isManager):
/// - "+" AppBar action (add AC)
/// - per-AC delete ("✕")
/// Settings/Remote are visible to everyone but only enabled once
/// ac.isSetupComplete is true; unpaired ACs show an "Enter OTP" button
/// instead, which calls POST /device/link via AcApi.linkDevice.
class AcDevicesScreen extends StatefulWidget {
  const AcDevicesScreen({
    super.key,
    required this.floor,
    required this.acApi,
    required this.acSettingsApi,
    required this.brandApi,
  });

  final Floor floor;
  final AcApi acApi;
  final AcSettingsApi acSettingsApi;
  final BrandApi brandApi;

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
  Ac? _otpTarget;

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
        builder: (_) => AddAcScreen(
          floorId: widget.floor.id,
          acApi: widget.acApi,
          brandApi: widget.brandApi,
        ),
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

  Future<void> _openSettings(Ac ac) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AcSettingsScreen(
          ac: ac,
          floor: widget.floor,
          acApi: widget.acApi,
          acSettingsApi: widget.acSettingsApi,
          brandApi: widget.brandApi,
        ),
      ),
    );
    if (changed == true) _load();
  }

  void _onRemote(Ac ac) {
    context.read<DashboardProvider>().selectOnlyAc(ac.id);
    context.read<ShellTabController>().setTab(AppTab.dashboard);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return SkeletonAcDevicesScreen(floor: widget.floor);
    }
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
                            key: ValueKey(_acs[i].id),
                            ac: _acs[i],
                            onDelete: isManager
                                ? () => setState(
                                    () => _deleteTargetId = _acs[i].id,
                                  )
                                : null,
                            onSettings: () => _openSettings(_acs[i]),
                            onRemote: () => _onRemote(_acs[i]),
                            onPair: () => setState(() => _otpTarget = _acs[i]),
                          ),
                        ),
                      ),
              ),
            ],
          ),
          if (_deleteTargetId != null)
            _DeleteAcSheet(
              key: const ValueKey('deleteAcSheet'),
              deviceName: _acs
                  .firstWhere((a) => a.id == _deleteTargetId)
                  .deviceName,
              onCancel: () => setState(() => _deleteTargetId = null),
              onConfirm: () => _doDelete(_deleteTargetId!),
            ),
          if (_otpTarget != null)
            _PairDeviceSheet(
              key: const ValueKey('pairDeviceSheet'),
              ac: _otpTarget!,
              acApi: widget.acApi,
              onCancel: () => setState(() => _otpTarget = null),
              onPaired: () {
                setState(() => _otpTarget = null);
                _load();
              },
            ),
        ],
      ),
    );
  }
}

class _AcTile extends StatelessWidget {
  const _AcTile({
    super.key,
    required this.ac,
    required this.onDelete,
    required this.onSettings,
    required this.onRemote,
    required this.onPair,
  });

  final Ac ac;
  final VoidCallback? onDelete; // null = hide delete button (Member)
  final VoidCallback onSettings;
  final VoidCallback onRemote;
  final VoidCallback onPair;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
              if (ac.isSetupComplete)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isOn
                          ? theme.colorScheme.onSurface
                          : theme.dividerColor,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isOn ? 'ON' : 'OFF',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.5,
                      color: isOn ? null : theme.colorScheme.outline,
                    ),
                  ),
                ),
            ],
          ),
          if (ac.isSetupComplete) ...[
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
          ],
          const SizedBox(height: 12),
          if (ac.isSetupComplete)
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
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onPair,
                child: const Text('Enter OTP Code'),
              ),
            ),
        ],
      ),
    );
  }
}

class _DeleteAcSheet extends StatelessWidget {
  const _DeleteAcSheet({
    super.key,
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

class _PairDeviceSheet extends StatefulWidget {
  const _PairDeviceSheet({
    super.key,
    required this.ac,
    required this.acApi,
    required this.onCancel,
    required this.onPaired,
  });

  final Ac ac;
  final AcApi acApi;
  final VoidCallback onCancel;
  final VoidCallback onPaired;

  @override
  State<_PairDeviceSheet> createState() => _PairDeviceSheetState();
}

class _PairDeviceSheetState extends State<_PairDeviceSheet> {
  final _controller = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _controller.text.trim();
    if (code.isEmpty) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.acApi.linkDevice(acId: widget.ac.id, inviteCode: code);
      widget.onPaired();
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _submitting = false;
      });
    }
  }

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
                  'Pair "${widget.ac.deviceName}"',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter the OTP displayed on the AC to pair it with this device.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _controller,
                  decoration: const InputDecoration(hintText: 'Enter OTP Code'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _submitting ? null : widget.onCancel,
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Pair Device'),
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
