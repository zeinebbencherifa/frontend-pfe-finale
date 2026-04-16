import 'package:flutter/material.dart';
import '../../viewmodels/register_viewmodel.dart';
import '../../constants.dart';
import '../widgets/logo.dart';
import '../widgets/button.dart';
import '../widgets/auth_text.dart';
import '../widgets/diver.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nomCtrl      = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _vm           = RegisterViewModel();

  Future<void> _register() async {
    final success = await _vm.register(
      _nomCtrl.text.trim(),
      _emailCtrl.text.trim(),
      _passwordCtrl.text.trim(),
    );
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Compte créé avec succès 🎉'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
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
                    'Créer un compte',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Rejoignez SmartStudy AI',
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                  const SizedBox(height: 32),
                  const GoogleButton(),
                  const SizedBox(height: 24),
                  const OrDivider(),
                  const SizedBox(height: 24),

                  AuthTextField(
                    hint: 'Nom complet',
                    icon: Icons.person_outline_rounded,
                    controller: _nomCtrl,
                  ),
                  const SizedBox(height: 12),
                  AuthTextField(
                    hint: 'Email',
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    controller: _emailCtrl,
                  ),
                  const SizedBox(height: 12),
                  AuthTextField(
                    hint: 'Mot de passe (min. 6 car.)',
                    icon: Icons.lock_outline_rounded,
                    isPassword: true,
                    controller: _passwordCtrl,
                  ),
                  const SizedBox(height: 12),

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
                      : PrimaryButton(
                          label: 'Créer mon compte',
                          onPressed: _register,
                        ),

                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Déjà un compte ? ",
                        style: TextStyle(color: Colors.grey[500]),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pushReplacementNamed(context, '/login'),
                        child: const Text(
                          "Se connecter",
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