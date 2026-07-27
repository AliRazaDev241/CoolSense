// import 'package:flutter/gestures.dart';
// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';

// import '../domain/auth_provider.dart';
// import '../../../core/constants/constants.dart';
// import '../../../shared/ui/primitives.dart';
// import 'register_screen.dart';

// class LoginScreen extends StatefulWidget {
//   const LoginScreen({super.key});

//   @override
//   State<LoginScreen> createState() => _LoginScreenState();
// }

// class _LoginScreenState extends State<LoginScreen> {
//   final _emailController = TextEditingController();
//   final _passwordController = TextEditingController();
//   bool _rememberMe = false;

//   @override
//   void dispose() {
//     _emailController.dispose();
//     _passwordController.dispose();
//     super.dispose();
//   }

//   Future<void> _handleLogin() async {
//     final auth = context.read<AuthProvider>();
//     final success = await auth.login(
//       email: _emailController.text.trim(),
//       password: _passwordController.text,
//     );
//     if (success && mounted) {
//       // AuthGate (at the Navigator's first route) will rebuild to the
//       // correct next screen once status flips — pop back to it so any
//       // pushed routes (e.g. this screen, or RegisterScreen) don't hide it.
//       Navigator.of(context).popUntil((route) => route.isFirst);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final auth = context.watch<AuthProvider>();

//     // No CoolSenseTopBar / inline header here on purpose — login/register
//     // are pre-auth, so no bar should show until after login or onboarding.
//     return Scaffold(
//       body: SafeArea(
//         child: Column(
//           children: [
//             Expanded(
//               child: SingleChildScrollView(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: AppSpacing.lg,
//                   vertical: AppSpacing.xl,
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     const Text(
//                       'Smart AC',
//                       style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500),
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       'Sign in to continue',
//                       style: TextStyle(
//                         fontSize: 14,
//                         color: theme.colorScheme.outline,
//                       ),
//                     ),
//                     const SizedBox(height: AppSpacing.lg),
//                     WireInput(
//                       label: 'Email Address',
//                       controller: _emailController,
//                       keyboardType: TextInputType.emailAddress,
//                     ),
//                     const SizedBox(height: AppSpacing.md),
//                     WireInput(
//                       label: 'Password',
//                       controller: _passwordController,
//                       obscureText: true,
//                     ),
//                     const SizedBox(height: AppSpacing.lg),
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                       children: [
//                         InkWell(
//                           onTap: () => setState(() => _rememberMe = !_rememberMe),
//                           child: Row(
//                             children: [
//                               Checkbox(
//                                 value: _rememberMe,
//                                 onChanged: (v) =>
//                                     setState(() => _rememberMe = v ?? false),
//                               ),
//                               const Text('Remember Me', style: TextStyle(fontSize: 14)),
//                             ],
//                           ),
//                         ),
//                         TextButton(
//                           onPressed: null, // TODO: no forgot-password endpoint yet
//                           child: const Text(
//                             'Forgot Password?',
//                             style: TextStyle(fontSize: 14, decoration: TextDecoration.underline),
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: AppSpacing.lg),
//                     if (auth.errorMessage != null) ...[
//                       Text(
//                         auth.errorMessage!,
//                         style: TextStyle(color: theme.colorScheme.error, fontSize: 13),
//                       ),
//                       const SizedBox(height: AppSpacing.sm),
//                     ],
//                     PrimaryBtn(
//                       label: 'Login',
//                       loading: auth.isLoading,
//                       onPressed: _handleLogin,
//                     ),
//                     const SizedBox(height: AppSpacing.lg),
//                     Row(
//                       children: [
//                         Expanded(child: Divider(color: theme.dividerColor)),
//                         Padding(
//                           padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
//                           child: Text(
//                             'OR CONTINUE WITH',
//                             style: TextStyle(
//                               fontSize: 11,
//                               fontWeight: FontWeight.w600,
//                               color: theme.colorScheme.outline,
//                             ),
//                           ),
//                         ),
//                         Expanded(child: Divider(color: theme.dividerColor)),
//                       ],
//                     ),
//                     const SizedBox(height: AppSpacing.lg),
//                     OutlineBtn(
//                       label: 'Sign in with Google',
//                       icon: const Text('G', style: TextStyle(fontWeight: FontWeight.bold)),
//                       onPressed: null, // TODO: no OAuth flow designed yet
//                     ),
//                     const SizedBox(height: AppSpacing.lg),
//                     Center(
//                       child: RichText(
//                         text: TextSpan(
//                           style: TextStyle(fontSize: 14, color: theme.colorScheme.outline),
//                           children: [
//                             const TextSpan(text: "Don't have an account? "),
//                             TextSpan(
//                               text: 'Sign Up',
//                               style: TextStyle(
//                                 color: theme.colorScheme.onSurface,
//                                 fontWeight: FontWeight.w500,
//                                 decoration: TextDecoration.underline,
//                               ),
//                               recognizer: TapGestureRecognizer()
//                                 ..onTap = () => Navigator.of(context).push(
//                                       MaterialPageRoute(
//                                         builder: (_) => const RegisterScreen(),
//                                       ),
//                                     ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }





import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/auth_provider.dart';
import '../../../core/constants/constants.dart';
import '../../../shared/ui/primitives.dart';
import 'register_screen.dart';

// ============================================================
// TEMPORARY DEBUG CODE — remove once the login hang is fixed.
// Bypasses ApiClient entirely: raw Dio instance, no interceptors,
// no JwtStorage, no dedupe map. If this also hangs, the bug is in
// Dio/Flutter-web itself, not in ApiClient's interceptor chain.
// ============================================================
Future<void> debugRawLoginTest() async {
  debugPrint('RAW: starting...');
  try {
    final dio = Dio();
    final response = await dio.post(
      'http://127.0.0.1:8000/auth/login',
      data: {
        'email': 'manager567@gmail.com',
        'password': 'REPLACE_WITH_ACTUAL_PASSWORD',
      },
    );
    debugPrint('RAW: got response! ${response.statusCode}');
    debugPrint('RAW: data = ${response.data}');
  } catch (e, st) {
    debugPrint('RAW: EXCEPTION: $e');
    debugPrint('$st');
  }
}
// ============================================================
// END TEMPORARY DEBUG CODE
// ============================================================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberMe = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final auth = context.read<AuthProvider>();
    final success = await auth.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
    if (success && mounted) {
      // AuthGate (at the Navigator's first route) will rebuild to the
      // correct next screen once status flips — pop back to it so any
      // pushed routes (e.g. this screen, or RegisterScreen) don't hide it.
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();

    // No CoolSenseTopBar / inline header here on purpose — login/register
    // are pre-auth, so no bar should show until after login or onboarding.
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Smart AC',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Sign in to continue',
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.outline,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    WireInput(
                      label: 'Email Address',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    WireInput(
                      label: 'Password',
                      controller: _passwordController,
                      obscureText: true,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        InkWell(
                          onTap: () => setState(() => _rememberMe = !_rememberMe),
                          child: Row(
                            children: [
                              Checkbox(
                                value: _rememberMe,
                                onChanged: (v) =>
                                    setState(() => _rememberMe = v ?? false),
                              ),
                              const Text('Remember Me', style: TextStyle(fontSize: 14)),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: null, // TODO: no forgot-password endpoint yet
                          child: const Text(
                            'Forgot Password?',
                            style: TextStyle(fontSize: 14, decoration: TextDecoration.underline),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (auth.errorMessage != null) ...[
                      Text(
                        auth.errorMessage!,
                        style: TextStyle(color: theme.colorScheme.error, fontSize: 13),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    PrimaryBtn(
                      label: 'Login',
                      loading: auth.isLoading,
                      onPressed: _handleLogin,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    // ---- TEMPORARY DEBUG BUTTON — remove after diagnosis ----
                    TextButton(
                      onPressed: debugRawLoginTest,
                      child: const Text('DEBUG: Raw Login Test'),
                    ),
                    // ---- END TEMPORARY DEBUG BUTTON ----
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(child: Divider(color: theme.dividerColor)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                          child: Text(
                            'OR CONTINUE WITH',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.outline,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: theme.dividerColor)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    OutlineBtn(
                      label: 'Sign in with Google',
                      icon: const Text('G', style: TextStyle(fontWeight: FontWeight.bold)),
                      onPressed: null, // TODO: no OAuth flow designed yet
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Center(
                      child: RichText(
                        text: TextSpan(
                          style: TextStyle(fontSize: 14, color: theme.colorScheme.outline),
                          children: [
                            const TextSpan(text: "Don't have an account? "),
                            TextSpan(
                              text: 'Sign Up',
                              style: TextStyle(
                                color: theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w500,
                                decoration: TextDecoration.underline,
                              ),
                              recognizer: TapGestureRecognizer()
                                ..onTap = () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const RegisterScreen(),
                                      ),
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
          ],
        ),
      ),
    );
  }
}