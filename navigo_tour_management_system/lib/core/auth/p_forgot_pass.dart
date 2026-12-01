import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:navigo_tour_management_system/widgets/reset_link_button.dart';

class PasseForgotPass extends StatefulWidget {
  const PasseForgotPass({super.key});

  @override
  State<PasseForgotPass> createState() => _PasseForgotPassState();
}

class _PasseForgotPassState extends State<PasseForgotPass> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController emailController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  // Ask Firebase to email a password reset link
  Future<void> _sendResetLink() async {
    if (_sending) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _sending = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: emailController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Reset link sent. Check your email (and the spam folder).',
          ),
        ),
      );
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      String message = 'Could not send the reset link. Please try again.';
      if (e.code == 'invalid-email') {
        message = 'That email address is not valid.';
      } else if (e.code == 'user-not-found') {
        message = 'No account found with this email.';
      } else if (e.code == 'too-many-requests') {
        message = 'Too many attempts. Please wait a while and try again.';
      } else if (e.code == 'network-request-failed') {
        message = 'No internet connection.';
      }
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Something went wrong. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Passenger Forgot Password"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Forgot Password?",
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "Enter your registered email address. We will email you a link to reset your password.",
              ),
              const SizedBox(height: 25),
              TextFormField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: "Email ID",
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Please enter your email";
                  }
                  if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value.trim())) {
                    return "Please enter a valid email";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 25),
              if (_sending)
                const Center(child: CircularProgressIndicator())
              else
                ResetLinkButton(onPressed: _sendResetLink),
            ],
          ),
        ),
      ),
    );
  }
}