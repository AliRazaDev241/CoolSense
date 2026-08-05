// import 'package:flutter/gestures.dart';
// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';

// import '../domain/auth_provider.dart';
// import '../../../core/constants/constants.dart';
// import '../../../shared/ui/primitives.dart';
// import 'register_screen.dart';
// import 'forgot_password_screen.dart';
// // import 'reset_password_screen.dart';

// class LoginScreen extends StatefulWidget {
//   const LoginScreen({super.key});

//   @override
//   State<LoginScreen> createState() => _LoginScreenState();
// }

// class _LoginScreenState extends State<LoginScreen> {
//   final _emailController = TextEditingController();
//   final _passwordController = TextEditingController();
//   bool _rememberMe = false;
//   String? _localError;

//   @override
//   void dispose() {
//     _emailController.dispose();
//     _passwordController.dispose();
//     super.dispose();
//   }
// Future<void> _handleLogin() async {
//   final email = _emailController.text.trim();
//   final password = _passwordController.text;

//   if (email.isEmpty || password.isEmpty) {
//     setState(() => _localError = 'Please enter both email and password');
//     return;
//   }

//   setState(() => _localError = null);

//   final auth = context.read<AuthProvider>();

//   await auth.login(
//     email: email,
//     password: password,
//   );
// }

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final auth = context.watch<AuthProvider>();
//     final error = _localError ?? auth.errorMessage;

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
//                         // TextButton(
//                         //   onPressed: null, // TODO: no forgot-password endpoint yet
//                         //   child: const Text(
//                         //     'Forgot Password?',
//                         //     style: TextStyle(fontSize: 14, decoration: TextDecoration.underline),
//                         //   ),
//                         // ),
//                         TextButton(
//   onPressed: () {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (_) => const ForgotPasswordScreen(),
//       ),
//     );
//   },
//   child: const Text(
//     'Forgot Password?',
//     style: TextStyle(
//       fontSize: 14,
//       decoration: TextDecoration.underline,
//     ),
//   ),
// ),
//                       ],
//                     ),
//                     const SizedBox(height: AppSpacing.lg),
//                     if (error != null) ...[
//                       Text(
//                         error,
//                         style: TextStyle(color: theme.colorScheme.error, fontSize: 13),
//                       ),
//                       const SizedBox(height: AppSpacing.sm),
//                     ],
//                     //temporary replaced
//                     // PrimaryBtn(
//                     //   label: 'Login',
//                     //   loading: auth.isLoading,
//                     //   onPressed: _handleLogin,
//                     // ),
//                     PrimaryBtn(
//   label: 'Login',
//   loading: auth.isLoading,
//   onPressed: () async {
//     print("========== LOGIN CLICKED ==========");
//     await _handleLogin();
//     print("========== LOGIN FINISHED ==========");
//   },
// ),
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
// //newly added code for reset 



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


// import 'package:flutter/gestures.dart';
// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';

// import '../domain/auth_provider.dart';
// import '../../../core/constants/constants.dart';
// import '../../../shared/ui/primitives.dart';
// import 'register_screen.dart';
// import 'forgot_password_screen.dart';
// // import 'reset_password_screen.dart';

// class LoginScreen extends StatefulWidget {
//   const LoginScreen({super.key});

//   @override
//   State<LoginScreen> createState() => _LoginScreenState();
// }

// class _LoginScreenState extends State<LoginScreen> {
//   final _emailController = TextEditingController();
//   final _passwordController = TextEditingController();
//   String? _localError;

//   @override
//   void dispose() {
//     _emailController.dispose();
//     _passwordController.dispose();
//     super.dispose();
//   }
// Future<void> _handleLogin() async {
//   final email = _emailController.text.trim();
//   final password = _passwordController.text;

//   if (email.isEmpty || password.isEmpty) {
//     setState(() => _localError = 'Please enter both email and password');
//     return;
//   }

//   setState(() => _localError = null);

//   final auth = context.read<AuthProvider>();

//   await auth.login(
//     email: email,
//     password: password,
//   );
// }

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final auth = context.watch<AuthProvider>();
//     final error = _localError ?? auth.errorMessage;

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
//                     Align(
//                       alignment: Alignment.centerRight,
//                       child: TextButton(
//                         onPressed: () {
//                           Navigator.push(
//                             context,
//                             MaterialPageRoute(
//                               builder: (_) => const ForgotPasswordScreen(),
//                             ),
//                           );
//                         },
//                         child: const Text(
//                           'Forgot Password?',
//                           style: TextStyle(
//                             fontSize: 14,
//                             decoration: TextDecoration.underline,
//                           ),
//                         ),
//                       ),
//                     ),
//                     const SizedBox(height: AppSpacing.lg),
//                     if (error != null) ...[
//                       Text(
//                         error,
//                         style: TextStyle(color: theme.colorScheme.error, fontSize: 13),
//                       ),
//                       const SizedBox(height: AppSpacing.sm),
//                     ],
//                     //temporary replaced
//                     // PrimaryBtn(
//                     //   label: 'Login',
//                     //   loading: auth.isLoading,
//                     //   onPressed: _handleLogin,
//                     // ),
//                     PrimaryBtn(
//   label: 'Login',
//   loading: auth.isLoading,
//   onPressed: () async {
//     print("========== LOGIN CLICKED ==========");
//     await _handleLogin();
//     print("========== LOGIN FINISHED ==========");
//   },
// ),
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
// //newly added code for reset 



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
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/auth_provider.dart';
import '../../../core/constants/constants.dart';
import '../../../shared/ui/primitives.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';
// import 'reset_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _localError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
Future<void> _handleLogin() async {
  final email = _emailController.text.trim();
  final password = _passwordController.text;

  if (email.isEmpty || password.isEmpty) {
    setState(() => _localError = 'Please enter both email and password');
    return;
  }

  setState(() => _localError = null);

  final auth = context.read<AuthProvider>();

  await auth.login(
    email: email,
    password: password,
  );
}

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final error = _localError ?? auth.errorMessage;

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
                    if (error != null) ...[
                      Text(
                        error,
                        style: TextStyle(color: theme.colorScheme.error, fontSize: 13),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    //temporary replaced
                    // PrimaryBtn(
                    //   label: 'Login',
                    //   loading: auth.isLoading,
                    //   onPressed: _handleLogin,
                    // ),
                    PrimaryBtn(
  label: 'Login',
  loading: auth.isLoading,
  onPressed: () async {
    print("========== LOGIN CLICKED ==========");
    await _handleLogin();
    print("========== LOGIN FINISHED ==========");
  },
),
                    const SizedBox(height: AppSpacing.md),
                    Center(
                      child: TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ForgotPasswordScreen(),
                            ),
                          );
                        },
                        child: const Text(
                          'Forgot Password?',
                          style: TextStyle(
                            fontSize: 14,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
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
//newly added code for reset 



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
