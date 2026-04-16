import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../constants.dart';
import '../../core/storage.dart';
import 'pages/dashboard_page.dart';
import 'pages/filieres_page.dart';
import 'pages/etudiants_admin_page.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _selectedIndex = 0;

  static const _titles = [
    'Tableau de bord',
    'Filières',
    'Étudiants',
  ];

  static const _navItems = [
    _NavItem(icon: Icons.dashboard_rounded,    label: 'Tableau de bord'),
    _NavItem(icon: Icons.school_rounded,        label: 'Filières'),
    _NavItem(icon: Icons.people_rounded,        label: 'Étudiants'),
  ];

  final _pages = const [
    DashboardPage(),
    FilieresPage(),
    EtudiantsAdminPage(),
  ];

  Future<void> _logout() async {
    await AppStorage.clear();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),

      // ── AppBar ──────────────────────────────────────────
      appBar: AppBar(
        title: Text(
          _titles[_selectedIndex],
          style: const TextStyle(
              fontWeight: FontWeight.bold, fontSize: 17, color: Colors.white),
        ),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      // ── Drawer ──────────────────────────────────────────
      drawer: Drawer(
        child: Column(
          children: [
            // En-tête drawer
            DrawerHeader(
              decoration: const BoxDecoration(color: kPrimary),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.admin_panel_settings_rounded,
                        color: Colors.white, size: 28),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'SmartStudy AI',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    'Administration',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),

            // Items de navigation
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: _navItems.asMap().entries.map((entry) {
                  final i    = entry.key;
                  final item = entry.value;
                  final selected = _selectedIndex == i;

                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    child: ListTile(
                      leading: Icon(
                        item.icon,
                        color: selected ? kPrimary : Colors.grey[600],
                        size: 22,
                      ),
                      title: Text(
                        item.label,
                        style: TextStyle(
                          color: selected
                              ? kPrimary
                              : const Color(0xFF1A1A2E),
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 14,
                        ),
                      ),
                      selected: selected,
                      selectedTileColor: kPrimary.withOpacity(0.08),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      onTap: () {
                        setState(() => _selectedIndex = i);
                        Navigator.pop(context); // fermer le drawer
                      },
                    ),
                  );
                }).toList(),
              ),
            ),

            // Bouton déconnexion en bas
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 18,
                    backgroundColor: kPrimary,
                    child: Icon(Icons.person_rounded,
                        color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Admin',
                      style: TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.logout_rounded,
                        color: Colors.red, size: 20),
                    tooltip: 'Déconnexion',
                    onPressed: _logout,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),

      // ── Corps ────────────────────────────────────────────
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String   label;
  const _NavItem({required this.icon, required this.label});
}
