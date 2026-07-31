import 'package:flutter/material.dart';

import '../../../shared/ui/building_side_bar.dart';
import '../../../shared/ui/top_bar.dart';

/// Technician equivalent of BuildingShell/AdminShell — but technicians
/// have exactly one top-level destination (Floors), not a set of peer
/// tabs, so there's no CoolSenseBottomNav here at all. Everything else
/// technicians can reach (floor detail, devices on a floor, etc.) is
/// nested *under* Floors via normal Navigator.push from within that
/// screen tree, not a sibling tab.
///
/// Pushed sub-screens should use CoolSenseTopBar(showBack: true, onBack:
/// () => Navigator.of(context).pop()) to get a back arrow instead of
/// the hamburger — same pattern the rest of the app already uses.
///
/// This is what AuthGate hands off to when auth.isTechnician is true.
/// Technicians have no building context (see
/// AuthProvider.skipsBuildingContext), same as admins.
class TechnicianShell extends StatelessWidget {
  const TechnicianShell({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CoolSenseTopBar(title: 'Floors'),
      drawer: const BuildingSideBar(),
      body: const _FloorsRoot(),
    );
  }
}

/// Placeholder until features/technician/* (or wherever Floors-for-
/// technicians lives) is built.
class _FloorsRoot extends StatelessWidget {
  const _FloorsRoot();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'Floors — coming soon',
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    );
  }
}
