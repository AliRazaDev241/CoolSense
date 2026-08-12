import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/building_api.dart';
import '../../auth/domain/auth_provider.dart';
import '../../../core/constants/constants.dart';
import '../../../shared/ui/primitives.dart';
import '../../../shared/ui/loading_gate.dart';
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
  final _inviteCodeController = TextEditingController();

  // Join state now lives here (not in the dialog) so the loading state
  // can cover the WHOLE screen instead of being confined to the dialog's
  // small bounds. The dialog closes immediately on submit; this screen
  // does the actual API work and shows LoadingLottie full-screen while it
  // runs — same pattern as CreateBuildingScreen's _loading.
  bool _joining = false;

  @override
  void dispose() {
    _inviteCodeController.dispose();
    super.dispose();
  }

  Future<void> _openJoinDialog() async {
    // Reset any previous input each time the dialog is opened.
    _inviteCodeController.clear();

    final submittedCode = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) =>
          _JoinBuildingDialog(controller: _inviteCodeController),
    );

    if (submittedCode != null && submittedCode.isNotEmpty) {
      await _handleJoin(submittedCode);
    }
  }

  Future<void> _handleJoin(String inviteCode) async {
    setState(() => _joining = true);

    final buildingApi = context.read<BuildingApi>();
    final auth = context.read<AuthProvider>();
    String? error;

    try {
      final membership = await buildingApi.joinBuilding(inviteCode);
      final ok = await auth.completeOnboarding(membership.buildingId);
      if (!ok) {
        error = auth.errorMessage ?? 'Failed to finish setup';
      }
    } catch (e) {
      error = e.toString();
    } finally {
      if (mounted) setState(() => _joining = false);
    }

    if (error != null && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Covers the whole join call chain: POST /building/join followed by
    // AuthProvider.completeOnboarding(). Full-screen, matching
    // CreateBuildingScreen's _loading branch — the dialog itself is
    // already closed by this point.
    return LoadingGate(
      isLoading: _joining,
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
                      onPressed: () => context.read<AuthProvider>().logout(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const Text(
                      'Welcome',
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
                    vertical: AppSpacing.xl,
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Set Up Your Building',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Create a new building or join an existing one to start '
                        'managing your Smart AC devices.',
                        style: TextStyle(
                          fontSize: 14,
                          color: theme.colorScheme.outline,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Create card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: theme.cardTheme.color,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.cardRadius,
                          ),
                          border: Border.all(color: theme.dividerColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('🏠', style: TextStyle(fontSize: 36)),
                            const SizedBox(height: AppSpacing.sm),
                            const Text(
                              'Create a Building',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Create your own home, apartment, office, or commercial '
                              'building and become its administrator.',
                              style: TextStyle(
                                fontSize: 13,
                                color: theme.colorScheme.outline,
                              ),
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
                          borderRadius: BorderRadius.circular(
                            AppSpacing.cardRadius,
                          ),
                          border: Border.all(color: theme.dividerColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('👥', style: TextStyle(fontSize: 36)),
                            const SizedBox(height: AppSpacing.sm),
                            const Text(
                              'Join a Building',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Already have an invitation? Join an existing building '
                              'using an invite code.',
                              style: TextStyle(
                                fontSize: 13,
                                color: theme.colorScheme.outline,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            PrimaryBtn(
                              label: 'Join Building',
                              onPressed: _openJoinDialog,
                            ),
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
      ),
    );
  }
}

/// Modal dialog for joining a building via invite code. Purely a form now
/// — no API calls, no loading state. On CONTINUE it just pops with the
/// entered code via Navigator.pop(context, code); the parent
/// (BuildingSelectionScreen) does the actual join + completeOnboarding
/// call after the dialog is gone, so the loading state can be full-screen
/// instead of confined to this dialog's bounds.
class _JoinBuildingDialog extends StatelessWidget {
  const _JoinBuildingDialog({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      backgroundColor: theme.cardTheme.color ?? theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Join Building',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Enter the invitation code you were given.',
              style: TextStyle(fontSize: 14, color: theme.colorScheme.outline),
            ),
            const SizedBox(height: AppSpacing.md),
            WireInput(
              label: 'Invitation Code',
              controller: controller,
              hintText: 'e.g. headache1',
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: theme.dividerColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.cardRadius,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'CANCEL',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: PrimaryBtn(
                    label: 'CONTINUE',
                    onPressed: () =>
                        Navigator.of(context).pop(controller.text.trim()),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
