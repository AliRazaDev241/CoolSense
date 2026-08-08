import 'package:flutter/material.dart';

import '../../core/constants/constants.dart';

/// Matches App.tsx's WireInput: uppercase 11px label with wide tracking,
/// bordered 48px-tall field below it.
// class WireInput extends StatelessWidget {
//   const WireInput({
//     super.key,
//     required this.label,
//     this.controller,
//     this.obscureText = false,
//     this.keyboardType,
//     this.hintText,
//   });

//   final String label;
//   final TextEditingController? controller;
//   final bool obscureText;
//   final TextInputType? keyboardType;
//   final String? hintText;

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           label.toUpperCase(),
//           style: TextStyle(
//             fontSize: 11,
//             fontWeight: FontWeight.w500,
//             letterSpacing: 1.5,
//             color: theme.colorScheme.outline,
//           ),
//         ),
//         const SizedBox(height: 6),
//         SizedBox(
//           height: AppSpacing.inputHeight,
//           child: TextField(
//             controller: controller,
//             obscureText: obscureText,
//             keyboardType: keyboardType,
//             decoration: InputDecoration(hintText: hintText),
//           ),
//         ),
//       ],
//     );
//   }
// }

class WireInput extends StatefulWidget {
  const WireInput({
    super.key,
    required this.label,
    this.controller,
    this.obscureText = false,
    this.keyboardType,
    this.hintText,
  });

  final String label;
  final TextEditingController? controller;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? hintText;

  @override
  State<WireInput> createState() => _WireInputState();
}

class _WireInputState extends State<WireInput> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.5,
            color: theme.colorScheme.outline,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: AppSpacing.inputHeight,
          child: TextField(
            controller: widget.controller,
            obscureText: _obscureText,
            keyboardType: widget.keyboardType,
            decoration: InputDecoration(
              hintText: widget.hintText,
              suffixIcon: widget.obscureText
                  ? IconButton(
                      icon: Icon(
                        _obscureText
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureText = !_obscureText;
                        });
                      },
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}


/// Matches App.tsx's PrimaryBtn: full-width 48px accent button,
/// 12px uppercase medium-weight label with wide tracking.
class PrimaryBtn extends StatelessWidget {
  const PrimaryBtn({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final onAccentColor = Theme.of(
      context,
    ).elevatedButtonTheme.style?.foregroundColor?.resolve({});

    return ElevatedButton(
      onPressed: loading ? null : onPressed,
      child: loading
          ? SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: onAccentColor,
              ),
            )
          : Text(
              label.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.75,
              ),
            ),
    );
  }
}

/// Matches App.tsx's DropdownInput: same label style as WireInput, a
/// bordered 48px select below it. Currently only used for Building Type
/// (home/office) — kept generic in case another dropdown shows up later.
class DropdownInput extends StatelessWidget {
  const DropdownInput({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String value;
  final Map<String, String> items; // value -> display label
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.5,
            color: theme.colorScheme.outline,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            border: Border.all(color: theme.dividerColor),
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              items: items.entries
                  .map(
                    (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Matches App.tsx's OutlineBtn: 40px bordered button, meant to sit
/// inside a Row (wrap in Expanded at the call site for the "flex-1"
/// behavior the mockup uses).
class OutlineBtn extends StatelessWidget {
  const OutlineBtn({super.key, required this.label, this.onPressed, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: icon ?? const SizedBox.shrink(),
        label: Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

/// Simple bordered checkbox matching the mockup's Checkbox component.
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({super.key, required this.checked, required this.onToggle});

  final bool checked;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onToggle,
      child: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: checked ? theme.colorScheme.primary : Colors.transparent,
          border: Border.all(
            color: checked ? theme.colorScheme.primary : theme.dividerColor,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: checked
            ? const Icon(Icons.check, size: 14, color: Colors.white)
            : null,
      ),
    );
  }
}
