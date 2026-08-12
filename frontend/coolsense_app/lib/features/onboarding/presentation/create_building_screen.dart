import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/building_api.dart';
import '../../auth/domain/auth_provider.dart';
import '../../../core/constants/constants.dart';
import '../../../shared/ui/primitives.dart';
import '../../../shared/ui/loading_gate.dart';

class CreateBuildingScreen extends StatefulWidget {
  const CreateBuildingScreen({super.key});

  @override
  State<CreateBuildingScreen> createState() => _CreateBuildingScreenState();
}

class _CreateBuildingScreenState extends State<CreateBuildingScreen> {
  String _type = 'home'; // matches BuildingType.home.apiValue
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _countryController = TextEditingController();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  Future<void> _handleCreate() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final buildingApi = context.read<BuildingApi>();
    final auth = context.read<AuthProvider>();

    try {
      final building = await buildingApi.createBuilding(
        type: _type,
        name: _nameController.text.trim(),
        address: _addressController.text.trim(),
        city: _cityController.text.trim(),
        country: _countryController.text.trim(),
      );
      final ok = await auth.completeOnboarding(building.id);
      if (!ok) {
        setState(() => _error = auth.errorMessage ?? 'Failed to finish setup');
        return;
      }
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Covers the whole create-building call chain: POST /building/create
    // followed by AuthProvider.completeOnboarding() (which itself fetches
    // the role and persists session state) — _loading spans both, since
    // it's only set false in the finally block after everything resolves.
    return LoadingGate(
      isLoading: _loading,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Container(
                height: AppSpacing.topBarHeight,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: theme.dividerColor)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left, size: 24),
                      onPressed: () => Navigator.of(context).pop(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const Text(
                      'Create Building',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Create Your Building',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Fill in your building information to start managing '
                        'Smart AC devices.',
                        style: TextStyle(
                          fontSize: 14,
                          color: theme.colorScheme.outline,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      DropdownInput(
                        label: 'Building Type',
                        value: _type,
                        items: const {'home': 'Home', 'office': 'Office'},
                        onChanged: (v) => setState(() => _type = v),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      WireInput(
                        label: 'Building Name',
                        controller: _nameController,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      WireInput(
                        label: 'Address',
                        controller: _addressController,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      WireInput(label: 'City', controller: _cityController),
                      const SizedBox(height: AppSpacing.md),
                      WireInput(
                        label: 'Country',
                        controller: _countryController,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          _error!,
                          style: TextStyle(
                            color: theme.colorScheme.error,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      PrimaryBtn(
                        label: 'Create Building',
                        loading:
                            false, // full-screen loader above handles it now
                        onPressed: _handleCreate,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ), // closes SafeArea's Scaffold
      ), // closes Scaffold (child: of LoadingGate)
    ); // closes LoadingGate
  }
}
