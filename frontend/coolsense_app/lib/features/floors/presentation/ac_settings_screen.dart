import 'package:coolsense_app/features/floors/presentation/skeleton_ac_settings_screen.dart';
import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../shared/ui/card.dart';
import '../../dashboard/data/ac_settings_api.dart';
import '../../dashboard/domain/ac_settings.dart';
import '../data/ac_api.dart';
import '../data/brand_api.dart';
import '../domain/ac.dart';
import '../domain/brand.dart';
import '../domain/floor.dart';

/// Pushed route — owns its own Scaffold/AppBar.
///
/// Merges the mockup's separate Edit (pencil → device_name/brand/model)
/// and Settings (swing/eco) flows into one screen per Lucy's call.
/// Settings values come from GET /ACsettings/bulk (dashboard's
/// AcSettingsApi) called with this single AC's id — is_mixed will
/// always be false for a 1-element list, but `.value` can still be
/// null if the AC has no ac_settings row yet (brand-new/never reported).
/// Temperature/Mode/Fan Speed/Swing/Eco Mode are all read-only display
/// here; Save only fires PATCH /ac/{id} for device_name/brand/model.
class AcSettingsScreen extends StatefulWidget {
  const AcSettingsScreen({
    super.key,
    required this.ac,
    required this.floor,
    required this.acApi,
    required this.acSettingsApi,
    required this.brandApi,
  });

  final Ac ac;
  final Floor floor;
  final AcApi acApi;
  final AcSettingsApi acSettingsApi;
  final BrandApi brandApi;

  @override
  State<AcSettingsScreen> createState() => _AcSettingsScreenState();
}

class _AcSettingsScreenState extends State<AcSettingsScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _modelController;

  AcSettings? _settings;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  List<Brand> _brands = [];
  Brand? _selectedBrand;
  bool _loadingBrands = true;
  String? _brandLoadError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.ac.deviceName);
    _modelController = TextEditingController(text: widget.ac.model);
    _loadSettings();
    _loadBrands();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final settings = await widget.acSettingsApi.fetchSettings([widget.ac.id]);
      setState(() {
        _settings = settings;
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

  Future<void> _loadBrands() async {
    setState(() {
      _loadingBrands = true;
      _brandLoadError = null;
    });
    try {
      final brands = await widget.brandApi.fetchBrands();
      // Preselect whatever brand this AC currently has, matched by name
      // since AC.brand is still a plain string (not brand_id) for now.
      Brand? current;
      for (final b in brands) {
        if (b.brandName == widget.ac.brand) {
          current = b;
          break;
        }
      }
      setState(() {
        _brands = brands;
        _selectedBrand = current;
        _loadingBrands = false;
      });
    } on ApiException catch (e) {
      setState(() {
        _brandLoadError = e.message;
        _loadingBrands = false;
      });
    } catch (e) {
      setState(() {
        _brandLoadError = 'Could not load brands: $e';
        _loadingBrands = false;
      });
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });

    final nameChanged = _nameController.text.trim() != widget.ac.deviceName;
    final brandChanged = (_selectedBrand?.brandName ?? '') != widget.ac.brand;
    final modelChanged = _modelController.text.trim() != widget.ac.model;
    final identityChanged = nameChanged || brandChanged || modelChanged;

    try {
      if (identityChanged) {
        await widget.acApi.updateAc(
          widget.ac.id,
          deviceName: nameChanged ? _nameController.text.trim() : null,
          brand: brandChanged ? _selectedBrand?.brandName : null,
          model: modelChanged ? _modelController.text.trim() : null,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _saving = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Something went wrong: $e';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SkeletonAcSettingsScreen();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('AC Settings')),
      body: _error != null && _settings == null
          ? Center(child: Text(_error!))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Device Name',
                        ),
                      ),
                      const SizedBox(height: 12),
                      _loadingBrands
                          ? const SizedBox(
                              height: 48,
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : _brandLoadError != null
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _brandLoadError!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _loadBrands,
                                  child: const Text('Retry'),
                                ),
                              ],
                            )
                          : DropdownMenu<Brand>(
                              initialSelection: _selectedBrand,
                              label: const Text('Brand'),
                              expandedInsets: EdgeInsets.zero,
                              menuHeight: 48.0 * 5,
                              onSelected: (b) =>
                                  setState(() => _selectedBrand = b),
                              dropdownMenuEntries: _brands
                                  .map(
                                    (b) => DropdownMenuEntry(
                                      value: b,
                                      label: b.brandName,
                                    ),
                                  )
                                  .toList(),
                            ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _modelController,
                        decoration: const InputDecoration(labelText: 'Model'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AppCard(
                  child: Column(
                    children: [
                      _InfoRow(label: 'Room', value: widget.floor.floorName),
                      _InfoRow(
                        label: 'Current Temperature',
                        value: _settings?.temperature.value != null
                            ? '${_settings!.temperature.value}°C'
                            : '—',
                      ),
                      _InfoRow(
                        label: 'Mode',
                        value: _settings?.mode.value ?? '—',
                      ),
                      _InfoRow(
                        label: 'Fan Speed',
                        value: _settings?.fanSpeed.value ?? '—',
                      ),
                      _InfoRow(
                        label: 'Swing',
                        value: (_settings?.swingEnabled.value ?? false)
                            ? 'On'
                            : 'Off',
                      ),
                      _InfoRow(
                        label: 'Eco Mode',
                        value: (_settings?.ecoMode.value ?? false)
                            ? 'On'
                            : 'Off',
                      ),
                    ],
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save'),
                ),
              ],
            ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.outline,
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
