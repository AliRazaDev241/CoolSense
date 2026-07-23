import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../shared/ui/primitives.dart';
import '../data/ac_api.dart';

/// Pushed from AcDevicesScreen, so floor is already fixed by context —
/// no "Assign Floor" dropdown needed (mockup's AddACScreen has one
/// because it's reachable from elsewhere; ours only ever opens scoped
/// to a floor). "Assign Room" dropped entirely — there's no Room entity
/// anywhere in the data model (Building → Floor → AC only).
class AddAcScreen extends StatefulWidget {
  const AddAcScreen({super.key, required this.floorId, required this.acApi});

  final int floorId;
  final AcApi acApi;

  @override
  State<AddAcScreen> createState() => _AddAcScreenState();
}

class _AddAcScreenState extends State<AddAcScreen> {
  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final brand = _brandController.text.trim();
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
              WireInput(label: 'Brand', controller: _brandController),
              const SizedBox(height: 16),
              WireInput(label: 'Model', controller: _modelController),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 20),
              PrimaryBtn(label: 'Add Device', onPressed: _save, loading: _saving),
            ],
          ),
        ),
      ),
    );
  }
}