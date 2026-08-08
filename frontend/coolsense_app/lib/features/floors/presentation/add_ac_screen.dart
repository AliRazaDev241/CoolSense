import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../shared/ui/primitives.dart';
import '../data/ac_api.dart';
import '../data/brand_api.dart';
import '../domain/brand.dart';

/// Pushed from AcDevicesScreen, so floor is already fixed by context —
/// no "Assign Floor" dropdown needed (mockup's AddACScreen has one
/// because it's reachable from elsewhere; ours only ever opens scoped
/// to a floor). "Assign Room" dropped entirely — there's no Room entity
/// anywhere in the data model (Building → Floor → AC only).
class AddAcScreen extends StatefulWidget {
  const AddAcScreen({
    super.key,
    required this.floorId,
    required this.acApi,
    required this.brandApi,
  });

  final int floorId;
  final AcApi acApi;
  final BrandApi brandApi;

  @override
  State<AddAcScreen> createState() => _AddAcScreenState();
}

class _AddAcScreenState extends State<AddAcScreen> {
  final _nameController = TextEditingController();
  final _modelController = TextEditingController();
  bool _saving = false;
  String? _error;

  List<Brand> _brands = [];
  Brand? _selectedBrand;
  bool _loadingBrands = true;
  String? _brandLoadError;

  @override
  void initState() {
    super.initState();
    _loadBrands();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  Future<void> _loadBrands() async {
    setState(() {
      _loadingBrands = true;
      _brandLoadError = null;
    });
    try {
      final brands = await widget.brandApi.fetchBrands();
      setState(() {
        _brands = brands;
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
    final name = _nameController.text.trim();
    final brand = _selectedBrand?.brandName ?? '';
    final model = _modelController.text.trim();

    if (name.isEmpty || brand.isEmpty || model.isEmpty) {
      setState(() => _error = 'Device name, brand, and model are all required');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await widget.acApi.createAc(
        floorId: widget.floorId,
        deviceName: name,
        brand: brand,
        model: model,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      // Catches parsing/model errors etc. so the spinner can never hang
      // forever even if the backend call itself succeeded.
      setState(() => _error = 'Something went wrong: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add AC Device'),
        leading: BackButton(onPressed: () => Navigator.of(context).pop(false)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WireInput(label: 'Device Name', controller: _nameController),
              const SizedBox(height: 16),
              _BrandDropdown(
                brands: _brands,
                selected: _selectedBrand,
                loading: _loadingBrands,
                error: _brandLoadError,
                onChanged: (b) => setState(() => _selectedBrand = b),
                onRetry: _loadBrands,
              ),
              const SizedBox(height: 16),
              WireInput(label: 'Model', controller: _modelController),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              PrimaryBtn(
                label: 'Add Device',
                onPressed: _save,
                loading: _saving,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared brand dropdown widget — used by both AddAcScreen and
/// AcSettingsScreen so the loading/error/select behavior stays
/// consistent between the two entry points.
class _BrandDropdown extends StatelessWidget {
  const _BrandDropdown({
    required this.brands,
    required this.selected,
    required this.loading,
    required this.error,
    required this.onChanged,
    required this.onRetry,
  });

  final List<Brand> brands;
  final Brand? selected;
  final bool loading;
  final String? error;
  final ValueChanged<Brand?> onChanged;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const SizedBox(
        height: 48,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      );
    }
    return DropdownMenu<Brand>(
      initialSelection: selected,
      label: const Text('Brand'),
      expandedInsets: EdgeInsets.zero, // stretch to match WireInput width
      menuHeight: 48.0 * 5, // ~5 items visible, rest scrolls
      onSelected: onChanged,
      dropdownMenuEntries: brands
          .map((b) => DropdownMenuEntry(value: b, label: b.brandName))
          .toList(),
    );
  }
}
