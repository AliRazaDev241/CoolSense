import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/auth_provider.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}


class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {

  final emailController = TextEditingController();


  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }


  Future<void> _sendResetLink() async {

    final email = emailController.text.trim();

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter your email"),
        ),
      );
      return;
    }


    final auth = context.read<AuthProvider>();


    final success = await auth.forgotPassword(
      email: email,
    );


    if (!mounted) return;


    if (success) {

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "If this email exists, a reset link has been sent",
          ),
        ),
      );

      Navigator.pop(context);

    } else {

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            auth.errorMessage ?? "Something went wrong",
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
          "Forgot Password",
        ),
      ),


      body: Padding(

        padding: const EdgeInsets.all(20),


        child: Column(

          children: [


            TextField(

              controller: emailController,

              keyboardType: TextInputType.emailAddress,


              decoration: const InputDecoration(

                labelText: "Email",

                hintText: "Enter your email",

                border: OutlineInputBorder(),

              ),

            ),



            const SizedBox(height: 20),



            SizedBox(

              width: double.infinity,


              child: ElevatedButton(


                onPressed: auth.isLoading
                    ? null
                    : _sendResetLink,


                child: auth.isLoading

                    ? const CircularProgressIndicator()

                    : const Text(
                        "Send Reset Link",
                      ),

              ),

            ),


          ],

        ),

      ),

    );

  }
}