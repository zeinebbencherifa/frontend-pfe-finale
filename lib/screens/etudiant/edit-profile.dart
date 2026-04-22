import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

// ─── Constantes (adapte selon ton projet) ────────────────────────────────────
const String kBaseUrl = 'http://10.0.2.2:8081';
const Color kNavy     = Color(0xFF1A1A2E);
const Color kBlue     = Color(0xFF2563EB);



class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  // ── Contrôleurs ─────────────────────────────────────────────────────────────
  final _nomCtrl            = TextEditingController();
  final _prenomCtrl         = TextEditingController();
  final _emailCtrl          = TextEditingController();
  final _currentPassCtrl    = TextEditingController();
  final _newPassCtrl        = TextEditingController();
  final _confirmPassCtrl    = TextEditingController();

  // ── État UI ─────────────────────────────────────────────────────────────────
  bool _obscureCurrent  = true;
  bool _obscureNew      = true;
  bool _obscureConfirm  = true;
  bool _isLoading       = true;
  bool _isSaving        = false;
  bool _changePassword  = false;

  // ── Cycle de vie ─────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _loadUserFromToken();
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _emailCtrl.dispose();
    _currentPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  // ── Étape 2 & 3 du diagramme : extraire email depuis token, retrouver étudiant
  Future<void> _loadUserFromToken() async {
    try {
      // Récupère le token stocké localement
      final token = await _getToken();
      if (token == null) {
        _showSnack('Session expirée, veuillez vous reconnecter', Colors.red);
        setState(() => _isLoading = false);
        return;
      }

      // Décode le payload JWT pour afficher les données sans appel réseau
      final parts   = token.split('.');
      if (parts.length == 3) {
        final payload = utf8.decode(
          base64Url.decode(base64Url.normalize(parts[1])),
        );
        final data = jsonDecode(payload) as Map<String, dynamic>;

        setState(() {
          _emailCtrl.text  = data['sub']      ?? '';
          _prenomCtrl.text = data['firstName'] ?? data['prenom'] ?? '';
          _nomCtrl.text    = data['lastName']  ?? data['nom']    ?? '';
        });
      }
    } catch (_) {
      // Silencieux : les champs resteront vides
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ── Étape 7, 8, 9, 10, 11 du diagramme : enregistrer les modifications ───────
  Future<void> _save() async {
    // Validation locale
    if (_nomCtrl.text.trim().isEmpty && _prenomCtrl.text.trim().isEmpty) {
      _showSnack('Le nom ne peut pas être vide', Colors.orange);
      return;
    }

    if (_changePassword) {
      if (_currentPassCtrl.text.isEmpty) {
        _showSnack('Entrez votre mot de passe actuel', Colors.orange);
        return;
      }
      if (_newPassCtrl.text.length < 6) {
        _showSnack('Le nouveau mot de passe doit faire au moins 6 caractères', Colors.orange);
        return;
      }
      // Étape 5 du diagramme : les 2 mots de passe se correspondent
      if (_newPassCtrl.text != _confirmPassCtrl.text) {
        _showSnack('Les mots de passe ne correspondent pas', Colors.red);
        return;
      }
    }

    setState(() => _isSaving = true);

    try {
      final token = await _getToken();
      if (token == null) {
        _showSnack('Session expirée', Colors.red);
        return;
      }

      // Corps de la requête vers PUT /api/auth/update
      // Le backend attend : { "nom": "Prénom Nom", "currentPassword"?, "newPassword"? }
      final body = <String, String>{
        'nom': '${_prenomCtrl.text.trim()} ${_nomCtrl.text.trim()}'.trim(),
      };

      if (_changePassword) {
        body['currentPassword'] = _currentPassCtrl.text.trim();
        body['newPassword']     = _newPassCtrl.text.trim();
      }

      // Étape 8 du diagramme : enregistrement des informations via le contrôleur
      final response = await http.put(
        Uri.parse('$kBaseUrl/api/auth/update'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;

        // Étape 9 & 10 du diagramme : nouveau token reçu → sauvegarde locale
        final newToken = data['token'] as String?;
        if (newToken != null) {
          await _saveToken(newToken);
        }

        // Étape 11 du diagramme : profil mis à jour → retour à l'écran précédent
        if (mounted) {
          _showSnack('Profil mis à jour avec succès ✅', Colors.green);
          await Future.delayed(const Duration(milliseconds: 800));
          Navigator.pop(context, true); // true = indique que le profil a changé
        }
      } else {
        // Étape 4 du diagramme : erreur mot de passe incorrect
        final err = jsonDecode(response.body) as Map<String, dynamic>;
        _showSnack(err['error'] ?? 'Erreur serveur (${response.statusCode})', Colors.red);
      }
    } catch (e) {
      _showSnack('Impossible de joindre le serveur', Colors.red);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────
  void _showSnack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w500)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  /// Remplace ces 2 méthodes par ton TokenStorage si disponible
  Future<String?> _getToken() async {
    // return await TokenStorage.get();
    // Stub pour la démo — brancher sur ton SharedPreferences réel
    return null; // ← remplace par la vraie implémentation
  }

  Future<void> _saveToken(String token) async {
    // await TokenStorage.save(token);
  }

  // ── Build ─────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: _buildAppBar(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kBlue))
          : SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar / initiales
            _buildAvatarSection(),
            const SizedBox(height: 24),

            // Section informations personnelles
            _buildCard(
              title: 'Informations personnelles',
              icon: Icons.person_outline_rounded,
              child: Column(
                children: [
                  _buildField(
                    label: 'Prénom',
                    controller: _prenomCtrl,
                    hint: 'Votre prénom',
                    icon: Icons.badge_outlined,
                  ),
                  const SizedBox(height: 16),
                  _buildField(
                    label: 'Nom',
                    controller: _nomCtrl,
                    hint: 'Votre nom',
                    icon: Icons.badge_outlined,
                  ),
                  const SizedBox(height: 16),
                  _buildField(
                    label: 'Email',
                    controller: _emailCtrl,
                    hint: 'votre@email.com',
                    icon: Icons.email_outlined,
                    enabled: false, // email non modifiable selon le backend
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Section mot de passe (repliable)
            _buildCard(
              title: 'Mot de passe',
              icon: Icons.lock_outline_rounded,
              trailing: Switch(
                value: _changePassword,
                onChanged: (v) {
                  setState(() {
                    _changePassword = v;
                    if (!v) {
                      _currentPassCtrl.clear();
                      _newPassCtrl.clear();
                      _confirmPassCtrl.clear();
                    }
                  });
                },
                activeColor: kBlue,
              ),
              child: _changePassword
                  ? Column(
                children: [
                  const SizedBox(height: 4),
                  // Étape 4 du diagramme : vérification ancien mot de passe
                  _buildPasswordField(
                    label: 'Mot de passe actuel',
                    controller: _currentPassCtrl,
                    obscure: _obscureCurrent,
                    onToggle: () => setState(
                            () => _obscureCurrent = !_obscureCurrent),
                  ),
                  const SizedBox(height: 16),
                  // Étape 6 du diagramme : encode(new password)
                  _buildPasswordField(
                    label: 'Nouveau mot de passe',
                    controller: _newPassCtrl,
                    obscure: _obscureNew,
                    onToggle: () => setState(
                            () => _obscureNew = !_obscureNew),
                  ),
                  const SizedBox(height: 16),
                  // Étape 5 du diagramme : les 2 mots de passe se correspondent
                  _buildPasswordField(
                    label: 'Confirmer le nouveau mot de passe',
                    controller: _confirmPassCtrl,
                    obscure: _obscureConfirm,
                    onToggle: () => setState(
                            () => _obscureConfirm = !_obscureConfirm),
                  ),
                ],
              )
                  : Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Activez le switch pour changer votre mot de passe.',
                  style: TextStyle(
                      fontSize: 13, color: Colors.grey[500]),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Bouton Sauvegarder
            _buildSaveButton(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ── Widgets helpers ───────────────────────────────────────────────────────────

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: kNavy),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        'Modifier le profil',
        style: TextStyle(
            fontSize: 20, fontWeight: FontWeight.bold, color: kNavy),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: const Color(0xFFE5E7EB)),
      ),
    );
  }

  Widget _buildAvatarSection() {
    final initials = _buildInitials();
    return Center(
      child: Column(
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: kBlue.withOpacity(0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Center(
              child: Text(
                initials,
                style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${_prenomCtrl.text} ${_nomCtrl.text}'.trim().isEmpty
                ? 'Étudiant'
                : '${_prenomCtrl.text} ${_nomCtrl.text}'.trim(),
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: kNavy),
          ),
          const SizedBox(height: 2),
          Text(
            _emailCtrl.text,
            style: TextStyle(fontSize: 13, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  String _buildInitials() {
    final prenom = _prenomCtrl.text.trim();
    final nom    = _nomCtrl.text.trim();
    final p = prenom.isNotEmpty ? prenom[0].toUpperCase() : '';
    final n = nom.isNotEmpty   ? nom[0].toUpperCase()    : '';
    return '$p$n'.isEmpty ? '?' : '$p$n';
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: kBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: kBlue, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: kNavy),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool enabled = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
              letterSpacing: 0.4),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          enabled: enabled,
          onChanged: (_) => setState(() {}), // rafraîchit les initiales
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
            prefixIcon: Icon(icon, color: enabled ? kBlue : Colors.grey[400], size: 20),
            filled: true,
            fillColor: enabled ? const Color(0xFFF9FAFB) : const Color(0xFFF3F4F6),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kBlue, width: 2),
            ),
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField({
    required String label,
    required TextEditingController controller,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
              letterSpacing: 0.4),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          decoration: InputDecoration(
            hintText: '••••••••',
            hintStyle: TextStyle(color: Colors.grey[400]),
            prefixIcon: const Icon(Icons.lock_outline_rounded,
                color: kBlue, size: 20),
            suffixIcon: IconButton(
              icon: Icon(
                obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: Colors.grey[500],
                size: 20,
              ),
              onPressed: onToggle,
            ),
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kBlue, width: 2),
            ),
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _save,
        style: ElevatedButton.styleFrom(
          backgroundColor: kBlue,
          foregroundColor: Colors.white,
          disabledBackgroundColor: kBlue.withOpacity(0.5),
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
        ),
        child: _isSaving
            ? const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2.5, color: Colors.white),
            ),
            SizedBox(width: 12),
            Text('Enregistrement...',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w600)),
          ],
        )
            : const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.save_rounded, size: 20),
            SizedBox(width: 10),
            Text('Sauvegarder les modifications',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}