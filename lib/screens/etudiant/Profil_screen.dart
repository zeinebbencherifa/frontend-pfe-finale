import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../utils/token_storage.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _nom    = '';
  String _prenom = '';
  String _email  = '';
  bool _isLoading = true;

  final stats = [
    {'label': 'Heures',  'value': '24', 'icon': Icons.access_time_rounded,  'color': const Color(0xFF3B82F6)},
    {'label': 'Cours',   'value': '8',  'icon': Icons.trending_up_rounded,   'color': const Color(0xFF8B5CF6)},
    {'label': 'Jours',   'value': '12', 'icon': Icons.emoji_events_rounded,  'color': const Color(0xFFF97316)},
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
        _nom    = user['nom']    ?? '';
        _prenom = user['prenom'] ?? '';
        _email  = user['email']  ?? '';
      });
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      bottomNavigationBar: _buildBottomNav(context),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── Header ──────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Profil',
                      style: TextStyle(fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1A2E))),

                ],
              ),
              const SizedBox(height: 20),

              // ── Profile Card ─────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF7C3AED)]),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(
                      color: const Color(0xFF2563EB).withOpacity(0.3),
                      blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 72, height: 72,
                          decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              shape: BoxShape.circle),
                          child: const Center(
                            child: Text('🎓',
                                style: TextStyle(fontSize: 36)),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('$_prenom $_nom',
                                  style: const TextStyle(fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white)),
                              const SizedBox(height: 4),
                              Text(_email,
                                  style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13),
                                  overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(14)),

                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),


              const SizedBox(height: 24),


              const SizedBox(height: 24),


              const SizedBox(height: 20),

              // ── Actions ──────────────────────────────
              _ActionButton(
                label: 'Modifier le profil',
                icon: Icons.settings_rounded,
                color: Colors.grey[700]!,
                bgColor: Colors.white,
                borderColor: Colors.grey[200]!,
                onTap: () =>
                    Navigator.pushNamed(context, '/edit-profile'),
              ),
              const SizedBox(height: 10),
              _ActionButton(
                label: 'Se déconnecter',
                icon: Icons.logout_rounded,
                color: Colors.red,
                bgColor: Colors.red[50]!,
                borderColor: Colors.red[200]!,
                onTap: () async {
                  await TokenStorage.clear();
                  Navigator.pushReplacementNamed(context, '/login');
                },
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, -2))],
      ),
      child: BottomNavigationBar(
        currentIndex: 3,
        onTap: (i) {
          if (i == 0) Navigator.pushReplacementNamed(context, '/dashboard');
          if (i == 1) Navigator.pushReplacementNamed(context, '/courses');
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: kNavy,
        unselectedItemColor: Colors.grey[400],
        selectedFontSize: 11,
        unselectedFontSize: 11,
        elevation: 0,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded), label: 'Accueil'),
          BottomNavigationBarItem(
              icon: Icon(Icons.menu_book_rounded), label: 'Mes cours'),
          BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline_rounded), label: 'Chatbot'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded), label: 'Profil'),
        ],
      ),
    );
  }
}

// ── Widgets ───────────────────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color, bgColor, borderColor;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: TextStyle(fontWeight: FontWeight.w600,
                    color: color, fontSize: 15)),
            Icon(icon, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}