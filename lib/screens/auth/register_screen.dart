import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../constants.dart';
import '../../models/filiere.dart';
import '../../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nomCtrl      = TextEditingController();
  final _prenomCtrl   = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl  = TextEditingController();

  bool _obscure        = true;
  bool _obscureConfirm = true;
  bool _isLoading      = false;
  String? _error;

  List<Filiere> _filieres        = [];
  Filiere?      _selectedFiliere;
  bool          _loadingFilieres  = true;
  String?       _erreurFilieres;

  @override
  void initState() {
    super.initState();
    _loadFilieres();
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFilieres() async {
    setState(() {
      _loadingFilieres = true;
      _erreurFilieres  = null;   // réinitialiser à chaque tentative
      _error           = null;
    });
    try {
      final filieres = await AuthService.getFilieres();
      print('[RegisterScreen] filières reçues : ${filieres.length}');
      if (mounted) {
        setState(() {
          _filieres        = filieres;
          _loadingFilieres = false;
          _erreurFilieres  = null;  // effacer toute erreur précédente
        });
      }
    } catch (e) {
      print('[RegisterScreen] erreur filières : $e');
      if (mounted) {
        setState(() {
          _loadingFilieres = false;
          _erreurFilieres  = 'Impossible de charger les filières.\nVérifiez votre connexion au serveur.';
        });
      }
    }
  }

  Future<void> _register() async {
    final nom      = _nomCtrl.text.trim();
    final prenom   = _prenomCtrl.text.trim();
    final email    = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();
    final confirm  = _confirmCtrl.text.trim();

    if (nom.isEmpty || prenom.isEmpty || email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Veuillez remplir tous les champs');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'Mot de passe trop court (min. 6 caractères)');
      return;
    }
    if (password != confirm) {
      setState(() => _error = 'Les mots de passe ne correspondent pas');
      return;
    }
    if (_selectedFiliere == null) {
      setState(() => _error = 'Veuillez choisir une filière');
      return;
    }

    setState(() { _isLoading = true; _error = null; });

    try {
      final err = await AuthService.register(
        nom:       nom,
        prenom:    prenom,
        email:     email,
        password:  password,
        filiereId: _selectedFiliere!.id,
      );

      if (!mounted) return;

      if (err != null) {
        setState(() => _error = err);
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Compte créé avec succès !'),
          backgroundColor: kPrimary,
        ),
      );
      context.go('/login');
    } catch (e) {
      setState(() => _error = 'Impossible de joindre le serveur');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: Column(
            children: [
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                    color: kPrimary,
                    borderRadius: BorderRadius.circular(20)),
                child: const Icon(Icons.school_rounded,
                    color: Colors.white, size: 42),
              ),
              const SizedBox(height: 24),
              const Text('Créer un compte',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('Rejoignez SmartStudy AI',
                  style: TextStyle(color: Colors.grey[500])),
              const SizedBox(height: 28),

              // ── Champs ────────────────────────────────────
              _Field(controller: _nomCtrl,
                  hint: 'Nom', icon: Icons.person_outline_rounded),
              const SizedBox(height: 10),
              _Field(controller: _prenomCtrl,
                  hint: 'Prénom', icon: Icons.person_outline_rounded),
              const SizedBox(height: 10),
              _Field(controller: _emailCtrl,
                  hint: 'Email',
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 10),
              _Field(controller: _passwordCtrl,
                  hint: 'Mot de passe (min. 6 car.)',
                  icon: Icons.lock_outline_rounded,
                  obscure: _obscure,
                  onToggle: () => setState(() => _obscure = !_obscure)),
              const SizedBox(height: 10),
              _Field(controller: _confirmCtrl,
                  hint: 'Confirmer le mot de passe',
                  icon: Icons.lock_outline_rounded,
                  obscure: _obscureConfirm,
                  onToggle: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm)),
              const SizedBox(height: 10),

              // ── Dropdown filière ──────────────────────────
              if (_loadingFilieres)
                Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(12)),
                  child: const Row(
                    children: [
                      SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: kPrimary),
                      ),
                      SizedBox(width: 12),
                      Text('Chargement des filières…',
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              else if (_erreurFilieres != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red[200]!)),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          color: Colors.red, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_erreurFilieres!,
                            style: const TextStyle(
                                color: Colors.red, fontSize: 12)),
                      ),
                      TextButton(
                        onPressed: _loadFilieres,
                        child: const Text('Réessayer',
                            style: TextStyle(
                                color: kPrimary,
                                fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(12)),
                  child: DropdownButton<Filiere>(
                    value: _selectedFiliere,
                    hint: const Text('Choisir une filière'),
                    isExpanded: true,
                    underline: const SizedBox(),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                    items: _filieres
                        .map((f) => DropdownMenuItem(
                              value: f,
                              child: Text(f.nom),
                            ))
                        .toList(),
                    onChanged: (f) => setState(() => _selectedFiliere = f),
                  ),
                ),
              const SizedBox(height: 12),

              // ── Erreur ────────────────────────────────────
              if (_error != null) ...[
                _ErrorBox(message: _error!),
                const SizedBox(height: 8),
              ],

              // ── Bouton ────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 54,
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ElevatedButton(
                        onPressed: _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: const Text('Créer mon compte',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                      ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Déjà un compte ? ',
                      style: TextStyle(color: Colors.grey[500])),
                  GestureDetector(
                    onTap: () => context.go('/login'),
                    child: const Text('Se connecter',
                        style: TextStyle(
                            color: kPrimary, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final VoidCallback? onToggle;
  final TextInputType keyboardType;

  const _Field({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.onToggle,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(12)),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey[500]),
          prefixIcon: Icon(icon, color: Colors.grey[500]),
          suffixIcon: onToggle != null
              ? IconButton(
                  icon: Icon(
                      obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: Colors.grey[500]),
                  onPressed: onToggle)
              : null,
          border: InputBorder.none,
        ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;
  const _ErrorBox({required this.message});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: Colors.red[50],
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.red[200]!)),
        child: Text(message,
            style: const TextStyle(color: Colors.red, fontSize: 13)),
      );
}
