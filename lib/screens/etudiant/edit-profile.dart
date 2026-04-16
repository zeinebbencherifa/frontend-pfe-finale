import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../constants.dart';
import '../../utils/token_storage.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameCtrl        = TextEditingController();
  final _emailCtrl       = TextEditingController();
  final _currentPassCtrl = TextEditingController();
  final _newPassCtrl     = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  String _selectedAvatar  = '👩‍🎓';
  bool _showAvatarPicker  = false;
  bool _showCurrentPass   = false;
  bool _showNewPass       = false;
  bool _showConfirmPass   = false;
  int _studyGoal          = 2;
  String _studyTime       = 'morning';
  String _learningStyle   = 'visual';
  bool _studyReminders    = true;
  bool _achievementAlerts = true;
  bool _weeklySummary     = true;
  bool _isLoading         = true;
  bool _isSaving          = false;

  final List<String> _avatars = [
    '👨‍🎓','👩‍🎓','🧑‍💻','👨‍💼','👩‍💼','🧑‍🔬','👨‍🏫','👩‍🏫','🧑‍🎨'
  ];

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user = await TokenStorage.getUser();
    if (user != null) {
      setState(() {
        _nameCtrl.text  = '${user['prenom'] ?? ''} ${user['nom'] ?? ''}'.trim();
        _emailCtrl.text = user['email'] ?? '';
      });
    }
    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _currentPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // Vérifier mots de passe si remplis
    if (_newPassCtrl.text.isNotEmpty) {
      if (_newPassCtrl.text != _confirmPassCtrl.text) {
        _showSnackBar('Les mots de passe ne correspondent pas', Colors.red);
        return;
      }
      if (_currentPassCtrl.text.isEmpty) {
        _showSnackBar('Veuillez entrer votre mot de passe actuel', Colors.red);
        return;
      }
    }

    setState(() => _isSaving = true);

    try {
      final token = await TokenStorage.get();
      final body  = <String, String>{'nom': _nameCtrl.text.trim()};

      if (_newPassCtrl.text.isNotEmpty) {
        body['currentPassword'] = _currentPassCtrl.text.trim();
        body['newPassword']     = _newPassCtrl.text.trim();
      }

      final response = await http.put(
        Uri.parse('http://10.0.2.2:8081/api/auth/update'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await TokenStorage.save(data['token']);
        if (mounted) {
          _showSnackBar('Profil mis à jour ✅', Colors.green);
          Navigator.pop(context);
        }
      } else {
        final err = jsonDecode(response.body);
        _showSnackBar(err['error'] ?? 'Erreur serveur', Colors.red);
      }
    } catch (e) {
      _showSnackBar('Impossible de joindre le serveur', Colors.red);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF1A1A2E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Modifier le profil',
            style: TextStyle(fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E))),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                  width: 16, height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save_rounded, size: 16),
              label: const Text('Sauvegarder'),
              style: ElevatedButton.styleFrom(
                backgroundColor: kNavy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          children: [

            // ── Avatar ──────────────────────────────
            _Section(
              title: 'Photo de profil',
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 88, height: 88,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: [
                            Color(0xFF2563EB), Color(0xFF7C3AED)]),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(_selectedAvatar,
                              style: const TextStyle(fontSize: 44)),
                        ),
                      ),
                      Positioned(
                        bottom: 0, right: 0,
                        child: GestureDetector(
                          onTap: () => setState(() =>
                          _showAvatarPicker = !_showAvatarPicker),
                          child: Container(
                            width: 30, height: 30,
                            decoration: const BoxDecoration(
                                color: Color(0xFF2563EB),
                                shape: BoxShape.circle),
                            child: const Icon(Icons.camera_alt_rounded,
                                color: Colors.white, size: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_showAvatarPicker) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                          color: const Color(0xFFF5F6FA),
                          borderRadius: BorderRadius.circular(16)),
                      child: GridView.count(
                        crossAxisCount: 5,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: _avatars.map((a) {
                          final selected = a == _selectedAvatar;
                          return GestureDetector(
                            onTap: () => setState(() {
                              _selectedAvatar = a;
                              _showAvatarPicker = false;
                            }),
                            child: Container(
                              decoration: BoxDecoration(
                                color: selected
                                    ? const Color(0xFFDBEAFE)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: selected
                                        ? const Color(0xFF2563EB)
                                        : Colors.grey[200]!,
                                    width: 2),
                              ),
                              child: Center(
                                child: Text(a,
                                    style: const TextStyle(fontSize: 24)),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Infos personnelles ───────────────────
            _Section(
              title: 'Informations personnelles',
              child: Column(
                children: [
                  _InputField(
                      label: 'Nom complet',
                      controller: _nameCtrl,
                      hint: 'Votre nom'),
                  const SizedBox(height: 14),
                  _InputField(
                      label: 'Email',
                      controller: _emailCtrl,
                      hint: 'Votre email',
                      enabled: false, // email non modifiable
                      keyboardType: TextInputType.emailAddress),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Préférences ──────────────────────────
            _Section(
              title: "Préférences d'étude",
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Objectif quotidien (heures)',
                      style: TextStyle(fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF374151))),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          if (_studyGoal > 1)
                            setState(() => _studyGoal--);
                        },
                        icon: const Icon(
                            Icons.remove_circle_outline_rounded),
                        color: kNavy,
                      ),
                      Text('$_studyGoal h',
                          style: const TextStyle(fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1A2E))),
                      IconButton(
                        onPressed: () {
                          if (_studyGoal < 12)
                            setState(() => _studyGoal++);
                        },
                        icon: const Icon(
                            Icons.add_circle_outline_rounded),
                        color: kNavy,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _DropdownField(
                    label: "Heure d'étude préférée",
                    value: _studyTime,
                    items: const {
                      'morning':   'Matin (6h - 12h)',
                      'afternoon': 'Après-midi (12h - 18h)',
                      'evening':   'Soir (18h - 22h)',
                      'night':     'Nuit (22h - 2h)',
                    },
                    onChanged: (v) => setState(() => _studyTime = v!),
                  ),
                  const SizedBox(height: 14),
                  _DropdownField(
                    label: "Style d'apprentissage",
                    value: _learningStyle,
                    items: const {
                      'visual':      'Apprenant visuel',
                      'auditory':    'Apprenant auditif',
                      'reading':     'Lecture / Écriture',
                      'kinesthetic': 'Apprenant kinesthésique',
                    },
                    onChanged: (v) =>
                        setState(() => _learningStyle = v!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Notifications ────────────────────────
            _Section(
              title: 'Notifications',
              child: Column(
                children: [
                  _SwitchTile(
                    title: "Rappels d'étude",
                    subtitle: 'Notifications pour les sessions planifiées',
                    value: _studyReminders,
                    onChanged: (v) =>
                        setState(() => _studyReminders = v),
                  ),
                  const Divider(height: 20),
                  _SwitchTile(
                    title: 'Alertes achievements',
                    subtitle: 'Célébrez vos accomplissements',
                    value: _achievementAlerts,
                    onChanged: (v) =>
                        setState(() => _achievementAlerts = v),
                  ),
                  const Divider(height: 20),
                  _SwitchTile(
                    title: 'Résumé hebdomadaire',
                    subtitle: 'Rapport de progression chaque semaine',
                    value: _weeklySummary,
                    onChanged: (v) =>
                        setState(() => _weeklySummary = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Mot de passe ─────────────────────────
            _Section(
              title: 'Changer le mot de passe',
              child: Column(
                children: [
                  _PasswordField(
                    label: 'Mot de passe actuel',
                    controller: _currentPassCtrl,
                    isVisible: _showCurrentPass,
                    onToggle: () => setState(
                            () => _showCurrentPass = !_showCurrentPass),
                  ),
                  const SizedBox(height: 14),
                  _PasswordField(
                    label: 'Nouveau mot de passe',
                    controller: _newPassCtrl,
                    isVisible: _showNewPass,
                    onToggle: () => setState(
                            () => _showNewPass = !_showNewPass),
                  ),
                  const SizedBox(height: 14),
                  _PasswordField(
                    label: 'Confirmer le mot de passe',
                    controller: _confirmPassCtrl,
                    isVisible: _showConfirmPass,
                    onToggle: () => setState(
                            () => _showConfirmPass = !_showConfirmPass),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Zone de danger ───────────────────────

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

// ── Widgets ───────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey[100]!)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E))),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final String label, hint;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final bool enabled;
  const _InputField({
    required this.label,
    required this.controller,
    required this.hint,
    this.keyboardType = TextInputType.text,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF374151))),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          enabled: enabled,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey[400]),
            filled: true,
            fillColor: enabled
                ? const Color(0xFFF9FAFB)
                : Colors.grey[100],
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[200]!)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[200]!)),
            disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[200]!)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                    color: Color(0xFF2563EB), width: 2)),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 14),
          ),
        ),
      ],
    );
  }
}

class _PasswordField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool isVisible;
  final VoidCallback onToggle;
  const _PasswordField({
    required this.label,
    required this.controller,
    required this.isVisible,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF374151))),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: !isVisible,
          decoration: InputDecoration(
            hintText: '••••••••',
            hintStyle: TextStyle(color: Colors.grey[400]),
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[200]!)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[200]!)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                    color: Color(0xFF2563EB), width: 2)),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 14),
            suffixIcon: IconButton(
              icon: Icon(
                  isVisible
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: Colors.grey[500], size: 20),
              onPressed: onToggle,
            ),
          ),
        ),
      ],
    );
  }
}

class _DropdownField extends StatelessWidget {
  final String label, value;
  final Map<String, String> items;
  final ValueChanged<String?> onChanged;
  const _DropdownField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF374151))),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          onChanged: onChanged,
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[200]!)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[200]!)),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 14),
          ),
          items: items.entries
              .map((e) => DropdownMenuItem(
              value: e.key, child: Text(e.value)))
              .toList(),
        ),
      ],
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A2E))),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: TextStyle(fontSize: 12, color: Colors.grey[500])),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: const Color(0xFF2563EB),
        ),
      ],
    );
  }
}

class _DangerButton extends StatelessWidget {
  final String label;
  final bool filled;
  final VoidCallback onTap;
  const _DangerButton({
    required this.label,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: filled ? Colors.red : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red[300]!),
        ),
        child: Center(
          child: Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: filled ? Colors.white : Colors.red)),
        ),
      ),
    );
  }
}