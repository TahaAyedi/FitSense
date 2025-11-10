import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'signup_page.dart';
import '../pages/home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailOrUsernameController = TextEditingController();
  final passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool loading = false;

  bool isEmail(String input) {
    return input.contains('@');
  }

  Future<void> login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => loading = true);

    String input = emailOrUsernameController.text.trim();
    String loginEmail = '';

    if (isEmail(input)) {
      loginEmail = input;
    } else {
      try {
        final usersRef = FirebaseFirestore.instance.collection('users');
        final snapshot = await usersRef
            .where('username', isEqualTo: input)
            .limit(1)
            .get();

        if (snapshot.docs.isNotEmpty) {
          loginEmail = snapshot.docs.first.data()['email'] as String;
        } else {
          throw FirebaseAuthException(
            code: 'user-not-found',
            message: 'No user found for that username or email.',
          );
        }
      } on FirebaseException catch (e) {
        _showLoginError('Error during user lookup: ${e.message}');
        setState(() => loading = false);
        return;
      }
    }

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: loginEmail,
        password: passwordController.text.trim(),
      );

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomePage()),
            (Route<dynamic> route) => false,
      );
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Login failed.';
      if (e.code == 'user-not-found') {
        errorMessage = 'No user found for that email/username.';
      } else if (e.code == 'wrong-password') {
        errorMessage = 'Wrong password.';
      }
      _showLoginError(errorMessage);
    } finally {
      setState(() => loading = false);
    }
  }

  void _showLoginError(String? message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message ?? 'An unknown error occurred')),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String labelText,
    bool isPassword = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword,
      validator: validator,
      decoration: InputDecoration(
        labelText: labelText,
        filled: true,
        fillColor: Colors.grey.shade100,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.blueAccent, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Welcome Back!', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.blueAccent), textAlign: TextAlign.center),
                const SizedBox(height: 10),
                Text('Sign in to your FitSense account.', style: TextStyle(fontSize: 16, color: Colors.grey.shade700), textAlign: TextAlign.center),
                const SizedBox(height: 40),

                _buildTextField(
                  controller: emailOrUsernameController,
                  labelText: 'Email or Username',
                  validator: (v) => v!.isEmpty ? 'Enter your email or username' : null,
                ),
                const SizedBox(height: 15),

                _buildTextField(
                  controller: passwordController,
                  labelText: 'Password',
                  isPassword: true,
                  validator: (v) => v!.isEmpty ? 'Enter your password' : null,
                ),
                const SizedBox(height: 30),

                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: loading ? null : login,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 5),
                    child: loading
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                        : const Text('Login', style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 20),

                TextButton(
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const SignUpPage()));
                  },
                  child: const Text('Don\'t have an account? Sign Up', style: TextStyle(color: Colors.blueGrey)),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}