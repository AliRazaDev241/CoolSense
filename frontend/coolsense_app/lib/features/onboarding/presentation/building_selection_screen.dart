import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/building_api.dart';
import '../../auth/domain/auth_provider.dart';
import '../../../core/constants/constants.dart';
import '../../../shared/ui/primitives.dart';
import 'create_building_screen.dart';

/// Matches App.tsx's BuildingSelectionScreen.
///
/// ASSUMPTION: the mockup's TopBar has showBack, but in the real app this
/// screen sits right after login/register with nothing meaningful to go
/// back to (a user can't have zero auth state and still be here). I'm
/// treating "back" as "log out and return to login" — confirm if you
/// wanted something else, or no back button at all.
class BuildingSelectionScreen extends StatefulWidget {
  const BuildingSelectionScreen({super.key});

  @override
  State<BuildingSelectionScreen> createState() =>
      _BuildingSelectionScreenState();
}

class _BuildingSelectionScreenState extends State<BuildingSelectionScreen> {
  bool _showJoinForm = false;
  bool _joining = false;
  String? _joinError;
  final _inviteCodeController = TextEditingController();

  @override
  void dispose() {
    _inviteCodeController.dispose();
    super.dispose();
  }

  Future<void> _handleJoin() async {
    setState(() {
      _joining = true;
      _joinError = null;
    });

    final buildingApi = context.read<BuildingApi>();
    final auth = context.read<AuthProvider>();

    try {
      final membership =
          await buildingApi.joinBuilding(_inviteCodeController.text.trim());
      await auth.markOnboardingComplete();
      await auth.setActiveBuilding(membership.buildingId);
      // AuthGate will rebuild to the dashboard shell automatically once
      // needsOnboarding flips false — nothing else to navigate here.
    } catch (e) {
      setState(() => _joinError = e.toString());
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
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
                    onPressed: () => context.read<AuthProvider>().logout(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const Text(
                    'Welcome',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xl,
                ),
                child: Column(
                  children: [
                    const Text(
                      'Set Up Your Building',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Create a new building or join an existing one to start '
                      'managing your Smart AC devices.',
                      style: TextStyle(fontSize: 14, color: theme.colorScheme.outline),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Create card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: theme.cardTheme.color,
                        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('🏠', style: TextStyle(fontSize: 36)),
                          const SizedBox(height: AppSpacing.sm),
                          const Text(
                            'Create a Building',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Create your own home, apartment, office, or commercial '
                            'building and become its administrator.',
                            style: TextStyle(fontSize: 13, color: theme.colorScheme.outline),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          PrimaryBtn(
                            label: 'Create Building',
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const CreateBuildingScreen(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Join card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: theme.cardTheme.color,
                        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('👥', style: TextStyle(fontSize: 36)),
                          const SizedBox(height: AppSpacing.sm),
                          const Text(
                            'Join a Building',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Already have an invitation? Join an existing building '
                            'using an invite code.',
                            style: TextStyle(fontSize: 13, color: theme.colorScheme.outline),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          PrimaryBtn(
                            label: 'Join Building',
                            onPressed: () => setState(() => _showJoinForm = true),
                          ),
                          if (_showJoinForm) ...[
                            const SizedBox(height: AppSpacing.md),
                            Divider(color: theme.dividerColor),
                            const SizedBox(height: AppSpacing.md),
                            WireInput(
                              label: 'Invitation Code',
                              controller: _inviteCodeController,
                            ),
                            if (_joinError != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                _joinError!,
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            PrimaryBtn(
                              label: 'Continue',
                              loading: _joining,
                              onPressed: _handleJoin,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}