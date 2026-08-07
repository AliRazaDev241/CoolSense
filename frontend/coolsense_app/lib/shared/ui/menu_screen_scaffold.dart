import 'package:flutter/material.dart';

/// Shared full-screen "Menu" chrome for BuildingSideBar and AdminSideBar.
/// Replaces the old sliding Drawer. Fixed header, scrollable middle for
/// role-specific sections, fixed logout footer. Pure chrome — no
/// RBAC/content logic lives here.
class MenuScreenScaffold extends StatelessWidget {
  const MenuScreenScaffold({
    super.key,
    required this.header,
    required this.sections,
    required this.onLogout,
    this.title = 'Menu',
  });

  final Widget header;
  final List<Widget> sections;
  final VoidCallback onLogout;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: theme.dividerColor, width: 1),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 22),
                    onPressed: () => Navigator.of(context).pop(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    splashRadius: 20,
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [header, const SizedBox(height: 28), ...sections],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: theme.dividerColor, width: 1),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onLogout,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE4483C),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.logout, size: 18),
                  label: const Text(
                    'Logout',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fade/overlay transition — used so opening the menu feels like the
/// dimmed overlay in the tsx mockups rather than a standard slide push.
Route<T> menuFadeRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    opaque: true,
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
  );
}

/// Profile block at the top of the menu. `badgeText` is optional so
/// Admin (no per-building role) can omit it or pass a static 'ADMIN'.
class MenuProfileHeader extends StatelessWidget {
  const MenuProfileHeader({
    super.key,
    this.name,
    this.subtitle,
    this.badgeText,
  });

  final String? name;
  final String? subtitle;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        CircleAvatar(
          radius: 34,
          backgroundColor: theme.colorScheme.surfaceContainerHighest,
          child: Icon(Icons.person, size: 30, color: theme.hintColor),
        ),
        const SizedBox(height: 12),
        if (name != null)
          Text(
            name!,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              subtitle!,
              style: TextStyle(fontSize: 12, color: theme.hintColor),
            ),
          ),
        if (badgeText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                badgeText!.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class MenuSection extends StatelessWidget {
  const MenuSection({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: double.infinity,
            color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.4),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class MenuExpandableRow extends StatelessWidget {
  const MenuExpandableRow({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.isOpen,
    required this.onToggle,
    required this.child,
    this.isLast = false,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final bool isOpen;
  final VoidCallback onToggle;
  final Widget child;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        InkWell(
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: iconColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(icon, size: 15, color: iconColor),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                AnimatedRotation(
                  turns: isOpen ? 0.5 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: Icon(
                    Icons.keyboard_arrow_down,
                    size: 18,
                    color: theme.hintColor,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isOpen)
          Padding(padding: const EdgeInsets.only(bottom: 16), child: child),
        if (!isLast) const Divider(height: 1),
      ],
    );
  }
}

/// Static disabled form: no auth endpoint exists yet for editing
/// username or password (nothing in api.md). Built out visually per
/// design, save button disabled, so the follow-up wiring is a
/// find-and-replace once the backend adds the endpoint.
class MenuDisabledForm extends StatelessWidget {
  const MenuDisabledForm({
    super.key,
    required this.fields,
    required this.saveLabel,
    this.obscure = false,
  });

  final List<String> fields;
  final String saveLabel;
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final f in fields) ...[
          TextField(
            enabled: false,
            obscureText: obscure,
            decoration: InputDecoration(
              labelText: f,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        FilledButton(
          onPressed: null, // TODO: no backend endpoint yet — see class doc
          child: Text(saveLabel),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            'Not available yet',
            style: TextStyle(fontSize: 11, color: theme.hintColor),
          ),
        ),
      ],
    );
  }
}

/// Notification toggle row. Pass [onChanged] to make it live (real
/// switch, normal icon color, tappable) — used now that
/// GET/PATCH /notifications/preferences exists. Leave [onChanged] null
/// for a display-only/disabled row (greyed out, ignores taps) — kept
/// for any future toggle that doesn't have a backend yet, same pattern
/// this row itself used before preferences existed.
class MenuToggleRow extends StatelessWidget {
  const MenuToggleRow({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.isLast = false,
    this.onChanged,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final bool value;
  final bool isLast;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final disabled = onChanged == null;
    final greyed = theme.disabledColor;
    final effectiveIconColor = disabled ? greyed : iconColor;
    final effectiveTextColor = disabled ? greyed : theme.colorScheme.onSurface;

    final switchWidget = Switch(
      value: value,
      onChanged: onChanged ?? (_) {},
      activeColor: disabled ? greyed : null,
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: effectiveIconColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, size: 15, color: effectiveIconColor),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: effectiveTextColor,
                    ),
                  ),
                ],
              ),
              disabled ? IgnorePointer(child: switchWidget) : switchWidget,
            ],
          ),
        ),
        if (!isLast) const Divider(height: 1),
      ],
    );
  }
}