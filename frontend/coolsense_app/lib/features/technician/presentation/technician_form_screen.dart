import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/constants.dart';
import '../../../shared/ui/primitives.dart';
import '../../../shared/ui/top_bar.dart';
import '../domain/technician_models.dart';
import '../domain/technician_provider.dart';

enum TechnicianFormMode { add, edit }

/// Full-screen add/edit form, pushed via Navigator from
/// TechnicianListScreen (owns its own Scaffold/CoolSenseTopBar with
/// showBack, unlike the list screen which lives inside AdminShell's
/// persistent chrome).
class TechnicianFormScreen extends StatefulWidget {
  const TechnicianFormScreen({
    super.key,
    required this.mode,
    this.initial,
  }) : assert(
          mode == TechnicianFormMode.add || initial != null,
          'initial is required in edit mode',
        );

  final TechnicianFormMode mode;
  final Technician? initial;

  @override
  State<TechnicianFormScreen> createState() => _TechnicianFormScreenState();
}

class _TechnicianFormScreenState extends State<TechnicianFormScreen> {
  late final _usernameController =
      TextEditingController(text: widget.initial?.username ?? '');
  late final _emailController =
      TextEditingController(text: widget.initial?.email ?? '');
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscure = true;
  bool _isSaving = false;

  String? _usernameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;

  bool get _isEdit => widget.mode == TechnicianFormMode.edit;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool _validate() {
    final username = _usernameController.text;
    final email = _emailController.text;
    final password = _passwordController.text;
    final confirm = _confirmController.text;

    setState(() {
      _usernameError = TechnicianValidators.username(username);
      _emailError = TechnicianValidators.email(email);
      // In edit mode an empty password means "not changing it" — only
      // enforce the strength rule if they actually typed something.
      _passwordError = TechnicianValidators.password(
        password,
        required: !_isEdit,
      );
      _confirmError = TechnicianValidators.confirmPassword(confirm, password);
    });

    return _usernameError == null &&
        _emailError == null &&
        _passwordError == null &&
        _confirmError == null;
  }

  Future<void> _save() async {
    if (!_validate()) return;

    setState(() => _isSaving = true);
    final provider = context.read<TechnicianProvider>();
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    bool success;
    if (_isEdit) {
      final initial = widget.initial!;
      success = await provider.updateTechnician(
        initial.id,
        UpdateTechnicianRequest(
          username: username != initial.username ? username : null,
          email: email != initial.email ? email : null,
          password: password.isNotEmpty ? password : null,
          confirmPassword: password.isNotEmpty ? _confirmController.text : null,
        ),
      );
    } else {
      success = await provider.createTechnician(
        CreateTechnicianRequest(
          username: username,
          email: email,
          password: password,
          confirmPassword: _confirmController.text,
        ),
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage ?? 'Failed to save technician')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CoolSenseTopBar(
        title: _isEdit ? 'Edit Technician' : 'Add Technician',
        showBack: true,
        onBack: () => Navigator.of(context).pop(),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          WireInput(label: 'Username', controller: _usernameController),
          _ErrorText(_usernameError),
          const SizedBox(height: AppSpacing.md),
          WireInput(
            label: 'Email',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
          ),
          _ErrorText(_emailError),
          const SizedBox(height: AppSpacing.md),
          _PasswordField(
            label: _isEdit ? 'New Password (optional)' : 'Password',
            controller: _passwordController,
            obscure: _obscure,
            onToggleObscure: () => setState(() => _obscure = !_obscure),
          ),
          _ErrorText(_passwordError),
          const SizedBox(height: AppSpacing.md),
          _PasswordField(
            label: 'Confirm Password',
            controller: _confirmController,
            obscure: _obscure,
            onToggleObscure: () => setState(() => _obscure = !_obscure),
          ),
          _ErrorText(_confirmError),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: OutlineBtn(
                  label: 'Cancel',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 2,
                child: PrimaryBtn(
                  label: _isEdit ? 'Update Technician' : 'Save Technician',
                  loading: _isSaving,
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message);

  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        message!,
        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}

/// Local to this feature: copies WireInput's exact label/height/style
/// but adds a visibility-toggle suffix icon, which WireInput doesn't
/// support. If another screen ends up needing a password field, this
/// is a good candidate to promote into shared/ui/primitives.dart
/// instead of duplicating again.
class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.label,
    required this.controller,
    required this.obscure,
    required this.onToggleObscure,
  });

  final String label;
  final TextEditingController controller;
  final bool obscure;
  final VoidCallback onToggleObscure;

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
        SizedBox(
          height: AppSpacing.inputHeight,
          child: TextField(
            controller: controller,
            obscureText: obscure,
            decoration: InputDecoration(
              suffixIcon: IconButton(
                icon: Icon(
                  obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 18,
                ),
                onPressed: onToggleObscure,
                splashRadius: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }
}