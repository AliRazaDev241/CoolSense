import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../shared/ui/primitives.dart';
import '../data/floor_api.dart';

/// Pushed as its own route (not a shell tab) — owns its Scaffold/TopBar,
/// mirrors login_screen.dart/register_screen.dart's structure.
class AddFloorScreen extends StatefulWidget {
  const AddFloorScreen({super.key, required this.buildingId});

  final int buildingId;

  @override
  State<AddFloorScreen> createState() => _AddFloorScreenState();
}

class _AddFloorScreenState extends State<AddFloorScreen> {
  final _nameController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Floor name is required');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final api = FloorApi(context.read<ApiClient>());
      await api.createFloor(buildingId: widget.buildingId, floorName: name);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      // Surfaces "A floor with this name already exists in this building"
      // (400) and any 422 validation message directly — both are
      // already human-readable from the backend.
      setState(() {
        _error = e.message;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Floor'),
        leading: BackButton(onPressed: () => Navigator.of(context).pop(false)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WireInput(label: 'Floor Name', controller: _nameController),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 20),
              PrimaryBtn(label: 'Save Floor', onPressed: _save, loading: _saving),
            ],
          ),
        ),
      ),
    );
  }
}