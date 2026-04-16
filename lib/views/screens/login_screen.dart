import 'package:flutter/material.dart';
import '../../viewmodels/login_viewmodel.dart';
import '../../constants.dart';
import '../widgets/logo.dart';
import '../widgets/button.dart';
import '../widgets/auth_text.dart';
import '../widgets/diver.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _vm           = LoginViewModel();

  Future<void> _login() async {
    final success = await _vm.login(
      _emailCtrl.text.trim(),
      _passwordCtrl.text.trim(),
    );
    if (success && mounted) {
      Navigator.pushReplacementNamed(context, '/dashboard');
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: kBg,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
              child: Column(
                children: [
                  const SmartStudyLogo(),
                  const SizedBox(height: 24),
                  const Text(
                    'Connexion',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Accédez à votre espace SmartStudy',
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                  const SizedBox(height: 32),
                  const GoogleButton(),
                  const SizedBox(height: 24),
                  const OrDivider(),
                  const SizedBox(height: 24),
                  AuthTextField(
                    hint: 'Email',
                    icon: Icons.mail_outline_rounded,
                    controller: _emailCtrl,
                  ),
                  const SizedBox(height: 12),
                  AuthTextField(
                    hint: 'Mot de passe',
                    icon: Icons.lock_outline_rounded,
                    isPassword: true,
                    controller: _passwordCtrl,
                  ),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/forgot-password'),
                    child: const Text('Mot de passe oublié ?',
                        style: TextStyle(color: kLinkBlue)),
                  ),

                  // ── Erreur ──
                  if (_vm.error != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red[200]!),
                      ),
                      child: Text(
                        _vm.error!,
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                      ),
                    ),

                  const SizedBox(height: 16),

                  // ── Bouton ──
                  _vm.isLoading
                      ? const CircularProgressIndicator()
                      : PrimaryButton(label: 'Se connecter', onPressed: _login),

                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Pas encore de compte ? ",
                        style: TextStyle(color: Colors.grey[500]),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pushReplacementNamed(context, '/register'),
                        child: const Text(
                          "S'inscrire",
                          style: TextStyle(color: kLinkBlue),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}