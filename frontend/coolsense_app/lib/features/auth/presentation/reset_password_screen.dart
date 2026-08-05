// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// // import 'login_screen.dart';
// import '../domain/auth_provider.dart';

// class ResetPasswordScreen extends StatefulWidget {
//   final String token;

//   const ResetPasswordScreen({
//     super.key,
//     required this.token,
//   });

//   @override
//   State<ResetPasswordScreen> createState() =>
//       _ResetPasswordScreenState();
// }


// class _ResetPasswordScreenState extends State<ResetPasswordScreen> {

//   final passwordController = TextEditingController();
//   final confirmPasswordController = TextEditingController();


//   @override
//   void dispose() {
//     passwordController.dispose();
//     confirmPasswordController.dispose();
//     super.dispose();
//   }


//   Future<void> _resetPassword() async {

//     final password = passwordController.text.trim();
//     final confirmPassword = confirmPasswordController.text.trim();


//     if (password.isEmpty || confirmPassword.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text("Please enter password"),
//         ),
//       );
//       return;
//     }


//     if (password != confirmPassword) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text("Passwords do not match"),
//         ),
//       );
//       return;
//     }


//     final auth = context.read<AuthProvider>();


//     final success = await auth.resetPassword(
//       token: widget.token,
//       newPassword: password,
//     );


//     if (!mounted) return;


//     if (success) {

//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text("Password reset successful"),
//         ),
//       );


//       // Navigator.pop(context);


// //       Navigator.pushAndRemoveUntil(
// //   context,
// //   MaterialPageRoute(
// //     builder: (_) => const LoginScreen(),
// //   ),
// //   (route) => false,
// // );
//       Navigator.of(context).popUntil((route) => route.isFirst);

//     } else {

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             auth.errorMessage ?? "Reset failed",
//           ),
//         ),
//       );

//     }

//   }



//   @override
//   Widget build(BuildContext context) {

//     final auth = context.watch<AuthProvider>();


//     return Scaffold(

//       appBar: AppBar(
//         title: const Text(
//           "Reset Password",
//         ),
//       ),


//       body: Padding(

//         padding: const EdgeInsets.all(20),


//         child: Column(

//           children: [


//             TextField(
//               controller: passwordController,
//               obscureText: true,

//               decoration: const InputDecoration(
//                 labelText: "New Password",
//                 border: OutlineInputBorder(),
//               ),
//             ),


//             const SizedBox(height: 20),


//             TextField(
//               controller: confirmPasswordController,
//               obscureText: true,

//               decoration: const InputDecoration(
//                 labelText: "Confirm Password",
//                 border: OutlineInputBorder(),
//               ),
//             ),


//             const SizedBox(height: 20),


//             SizedBox(
//               width: double.infinity,

//               child: ElevatedButton(

//                 onPressed: auth.isLoading
//                     ? null
//                     : _resetPassword,


//                 child: auth.isLoading

//                     ? const CircularProgressIndicator()

//                     : const Text(
//                         "Reset Password",
//                       ),

//               ),
//             ),

//           ],
//         ),
//       ),
//     );
//   }
// }





import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
// import 'login_screen.dart';
import '../domain/auth_provider.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String token;

  const ResetPasswordScreen({
    super.key,
    required this.token,
  });

  @override
  State<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}


class _ResetPasswordScreenState extends State<ResetPasswordScreen> {

  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;


  @override
  void dispose() {
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }


  Future<void> _resetPassword() async {

    final password = passwordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();


    if (password.isEmpty || confirmPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter password"),
        ),
      );
      return;
    }


    if (password != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Passwords do not match"),
        ),
      );
      return;
    }


    final auth = context.read<AuthProvider>();


    final success = await auth.resetPassword(
      token: widget.token,
      newPassword: password,
    );


    if (!mounted) return;


    if (success) {

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Password reset successful"),
        ),
      );


      // Navigator.pop(context);


//       Navigator.pushAndRemoveUntil(
//   context,
//   MaterialPageRoute(
//     builder: (_) => const LoginScreen(),
//   ),
//   (route) => false,
// );
      Navigator.of(context).popUntil((route) => route.isFirst);

    } else {

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            auth.errorMessage ?? "Reset failed",
          ),
        ),
      );

    }

  }



  @override
  Widget build(BuildContext context) {

    final auth = context.watch<AuthProvider>();


    return Scaffold(

      appBar: AppBar(
        title: const Text(
          "Reset Password",
        ),
      ),


      body: Padding(

        padding: const EdgeInsets.all(20),


        child: Column(

          children: [


            TextField(
              controller: passwordController,
              obscureText: _obscurePassword,

              decoration: InputDecoration(
                labelText: "New Password",
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off
                        : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
              ),
            ),


            const SizedBox(height: 20),


            TextField(
              controller: confirmPasswordController,
              obscureText: _obscureConfirmPassword,

              decoration: InputDecoration(
                labelText: "Confirm Password",
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureConfirmPassword
                        ? Icons.visibility_off
                        : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscureConfirmPassword = !_obscureConfirmPassword;
                    });
                  },
                ),
              ),
            ),


            const SizedBox(height: 20),


            SizedBox(
              width: double.infinity,

              child: ElevatedButton(

                onPressed: auth.isLoading
                    ? null
                    : _resetPassword,


                child: auth.isLoading

                    ? const CircularProgressIndicator()

                    : const Text(
                        "Reset Password",
                      ),

              ),
            ),

          ],
        ),
      ),
    );
  }
}