// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';

// import '../../../core/constants/constants.dart';
// import '../../../shared/ui/card.dart';
// import '../../../shared/ui/top_bar_actions.dart';
// import '../../technician/domain/technician_models.dart';
// import '../../technician/domain/technician_provider.dart';
// import 'technician_form_screen.dart';

// class TechnicianListScreen extends StatefulWidget {
//   const TechnicianListScreen({super.key});

//   @override
//   State<TechnicianListScreen> createState() => _TechnicianListScreenState();
// }

// class _TechnicianListScreenState extends State<TechnicianListScreen> {
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       if (!mounted) return;
//       context.read<TopBarActionsController>().setAddAction(_openAddForm);
//       context.read<TechnicianProvider>().loadTechnicians();
//     });
//   }

//   @override
//   void dispose() {
//     context.read<TopBarActionsController>().clear();
//     super.dispose();
//   }

//   void _openAddForm() {
//     Navigator.of(context).push(
//       MaterialPageRoute(
//         builder: (_) => const TechnicianFormScreen(mode: TechnicianFormMode.add),
//       ),
//     );
//   }

//   void _openEditForm(Technician technician) {
//     Navigator.of(context).push(
//       MaterialPageRoute(
//         builder: (_) => TechnicianFormScreen(
//           mode: TechnicianFormMode.edit,
//           initial: technician,
//         ),
//       ),
//     );
//   }

//   Future<void> _confirmDelete(Technician technician) async {
//     final confirmed = await showDialog<bool>(
//       context: context,
//       builder: (dialogContext) => AlertDialog(
//         title: const Text('Delete technician?'),
//         content: Text(
//           'This will permanently remove ${technician.username}\'s account.',
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.of(dialogContext).pop(false),
//             child: const Text('Cancel'),
//           ),
//           TextButton(
//             onPressed: () => Navigator.of(dialogContext).pop(true),
//             child: const Text('Delete'),
//           ),
//         ],
//       ),
//     );

//     if (confirmed != true || !mounted) return;

//     final provider = context.read<TechnicianProvider>();
//     final success = await provider.deleteTechnician(technician.id);
//     if (!mounted) return;
//     if (!success) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text(provider.errorMessage ?? 'Failed to delete technician')),
//       );
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final provider = context.watch<TechnicianProvider>();
//     final technicians = provider.technicians;

//     return RefreshIndicator(
//       onRefresh: provider.loadTechnicians,
//       child: ListView(
//         padding: const EdgeInsets.all(AppSpacing.md),
//         children: [
//           _SearchField(
//             value: provider.query,
//             onChanged: context.read<TechnicianProvider>().setQuery,
//           ),
//           const SizedBox(height: AppSpacing.md),
//           if (provider.isLoading && technicians.isEmpty)
//             const Padding(
//               padding: EdgeInsets.only(top: AppSpacing.xl),
//               child: Center(child: CircularProgressIndicator()),
//             )
//           else if (provider.errorMessage != null && technicians.isEmpty)
//             Padding(
//               padding: const EdgeInsets.only(top: AppSpacing.xl),
//               child: Center(
//                 child: Text(
//                   provider.errorMessage!,
//                   style: TextStyle(color: theme.colorScheme.error),
//                 ),
//               ),
//             )
//           else if (technicians.isEmpty)
//             Padding(
//               padding: const EdgeInsets.only(top: AppSpacing.xl),
//               child: Center(
//                 child: Text(
//                   'No technicians found.',
//                   style: TextStyle(color: theme.hintColor),
//                 ),
//               ),
//             )
//           else
//             ...technicians.map(
//               (t) => Padding(
//                 padding: const EdgeInsets.only(bottom: AppSpacing.sm),
//                 child: _TechnicianRow(
//                   technician: t,
//                   onEdit: () => _openEditForm(t),
//                   onDelete: () => _confirmDelete(t),
//                 ),
//               ),
//             ),
//         ],
//       ),
//     );
//   }
// }

// class _TechnicianRow extends StatelessWidget {
//   const _TechnicianRow({
//     required this.technician,
//     required this.onEdit,
//     required this.onDelete,
//   });

//   final Technician technician;
//   final VoidCallback onEdit;
//   final VoidCallback onDelete;

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     return AppCard(
//       child: Row(
//         children: [
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   technician.username,
//                   style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
//                 ),
//                 const SizedBox(height: 2),
//                 Text(
//                   technician.email,
//                   style: TextStyle(fontSize: 12, color: theme.hintColor),
//                 ),
//               ],
//             ),
//           ),
//           IconButton(
//             icon: const Icon(Icons.edit_outlined, size: 20),
//             onPressed: onEdit,
//             splashRadius: 20,
//           ),
//           IconButton(
//             icon: const Icon(Icons.delete_outline, size: 20),
//             onPressed: onDelete,
//             splashRadius: 20,
//           ),
//         ],
//       ),
//     );
//   }
// }

// class _SearchField extends StatefulWidget {
//   const _SearchField({required this.value, required this.onChanged});

//   final String value;
//   final ValueChanged<String> onChanged;

//   @override
//   State<_SearchField> createState() => _SearchFieldState();
// }

// class _SearchFieldState extends State<_SearchField> {
//   late final TextEditingController _controller =
//       TextEditingController(text: widget.value);

//   @override
//   void didUpdateWidget(covariant _SearchField oldWidget) {
//     super.didUpdateWidget(oldWidget);
//     if (widget.value != _controller.text) {
//       _controller.value = _controller.value.copyWith(
//         text: widget.value,
//         selection: TextSelection.collapsed(offset: widget.value.length),
//       );
//     }
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     return TextField(
//       controller: _controller,
//       onChanged: widget.onChanged,
//       decoration: InputDecoration(
//         hintText: 'Search technician by name',
//         prefixIcon: Icon(Icons.search, size: 18, color: theme.hintColor),
//       ),
//     );
//   }
// }



import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/constants.dart';
import '../../../shared/ui/card.dart';
import '../../../shared/ui/top_bar_actions.dart';
import '../domain/technician_models.dart';
import '../domain/technician_provider.dart';
import 'technician_form_screen.dart';

/// Body for AdminTab.technicians inside AdminShell. Registers its "+"
/// action on the shell's persistent top bar via TopBarActionsController
/// (see shared/ui/top_bar_actions.dart) rather than owning its own
/// AppBar — same pattern the shell expects from every tab body.
class TechnicianListScreen extends StatefulWidget {
  const TechnicianListScreen({super.key});

  @override
  State<TechnicianListScreen> createState() => _TechnicianListScreenState();
}

class _TechnicianListScreenState extends State<TechnicianListScreen> {
  // Captured in didChangeDependencies (safe — widget is still attached
  // there) so dispose() never has to call context.read() itself. Doing
  // that lookup inside dispose() is unsafe: by the time dispose runs the
  // widget may already be deactivated, which throws "Looking up a
  // deactivated widget's ancestor is unsafe."
  TopBarActionsController? _topBarActions;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _topBarActions = context.read<TopBarActionsController>();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TopBarActionsController>().setAddAction(_openAddForm);
      context.read<TechnicianProvider>().loadTechnicians();
    });
  }

  @override
  void dispose() {
    _topBarActions?.clear();
    super.dispose();
  }

  void _openAddForm() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const TechnicianFormScreen(mode: TechnicianFormMode.add),
      ),
    );
  }

  void _openEditForm(Technician technician) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TechnicianFormScreen(
          mode: TechnicianFormMode.edit,
          initial: technician,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Technician technician) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete technician?'),
        content: Text(
          'This will permanently remove ${technician.username}\'s account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final provider = context.read<TechnicianProvider>();
    final success = await provider.deleteTechnician(technician.id);
    if (!mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage ?? 'Failed to delete technician')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<TechnicianProvider>();
    final technicians = provider.technicians;

    return RefreshIndicator(
      onRefresh: provider.loadTechnicians,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _SearchField(
            value: provider.query,
            onChanged: context.read<TechnicianProvider>().setQuery,
          ),
          const SizedBox(height: AppSpacing.md),
          if (provider.isLoading && technicians.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (provider.errorMessage != null && technicians.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xl),
              child: Center(
                child: Text(
                  provider.errorMessage!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            )
          else if (technicians.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xl),
              child: Center(
                child: Text(
                  'No technicians found.',
                  style: TextStyle(color: theme.hintColor),
                ),
              ),
            )
          else
            ...technicians.map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _TechnicianRow(
                  technician: t,
                  onEdit: () => _openEditForm(t),
                  onDelete: () => _confirmDelete(t),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TechnicianRow extends StatelessWidget {
  const _TechnicianRow({
    required this.technician,
    required this.onEdit,
    required this.onDelete,
  });

  final Technician technician;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  technician.username,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  technician.email,
                  style: TextStyle(fontSize: 12, color: theme.hintColor),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: onEdit,
            splashRadius: 20,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: onDelete,
            splashRadius: 20,
          ),
        ],
      ),
    );
  }
}

/// Owns its own controller so typing doesn't get clobbered by provider
/// rebuilds — only syncs from [value] when it changes from *outside*
/// this field (e.g. a future "clear search" action), not on every
/// keystroke it caused itself.
class _SearchField extends StatefulWidget {
  const _SearchField({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant _SearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.value = _controller.value.copyWith(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: 'Search technician by name',
        prefixIcon: Icon(Icons.search, size: 18, color: theme.hintColor),
      ),
    );
  }
}