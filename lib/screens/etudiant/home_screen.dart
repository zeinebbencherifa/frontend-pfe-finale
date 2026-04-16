import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smartstudy/screens/etudiant/Profil_screen.dart';
import '../../constants.dart';
import '../../core/storage.dart';
import '../../models/matiere.dart';
import '../../services/admin_service.dart';
import 'chat_screen.dart';
import 'flashcard_document_select_screen.dart';
import 'mes_cours_screen.dart';
import 'quiz_document_select_screen.dart';
import 'resume_document_select_screen.dart';
import 'upload_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  late final _pages = [
    const _DashboardTab(),
    MesCoursScreen(
      onGoToUpload: () => setState(() => _selectedIndex = 3),
    ),
    const ChatScreen(),
    const UploadScreenEtudiant(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (i) => setState(() => _selectedIndex = i),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: kPrimary,
          unselectedItemColor: Colors.grey[400],
          selectedFontSize: 11,
          unselectedFontSize: 11,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded), label: 'Accueil'),
            BottomNavigationBarItem(
                icon: Icon(Icons.folder_rounded), label: 'Mes cours'),
            BottomNavigationBarItem(
                icon: Icon(Icons.chat_bubble_outline_rounded), label: 'Chat'),
            BottomNavigationBarItem(
                icon: Icon(Icons.upload_file_rounded), label: 'Upload'),
            BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded), label: 'Profil'),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
//  Onglet Accueil
// ══════════════════════════════════════════════════════════════
class _DashboardTab extends StatefulWidget {
  const _DashboardTab();

  @override
  State<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<_DashboardTab> {
  String _prenom = 'Étudiant';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final info = await AppStorage.getUserInfo();
    if (mounted && info != null) {
      setState(() => _prenom = info['prenom'] as String? ?? 'Étudiant');
    }
  }

  Future<void> _logout() async {
    await AppStorage.clear();
    if (mounted) context.go('/login');
  }

  // ── Ouvre le bottom-sheet générique de sélection de matière ──
  Future<void> _openMatiereSheet(
      BuildContext context, {
        required IconData icon,
        required String title,
        required void Function(Matiere) onSelect,
      }) async {
    final filiereId = await AppStorage.getFiliereId();
    if (!mounted) return;

    if (filiereId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucune filière associée à votre compte.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _MatiereSelectorSheet(
        filiereId: filiereId,
        icon: icon,
        title: title,
        onSelect: onSelect,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bonjour, $_prenom 👋',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                      Text(
                        'Prêt à apprendre ?',
                        style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: _logout,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.logout_rounded,
                          color: kPrimary, size: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // ── Carte principale ─────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient:
                  const LinearGradient(colors: [kPrimary, kSecondary]),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: kPrimary.withOpacity(0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Assistant pédagogique IA',
                        style: TextStyle(color: Colors.white70, fontSize: 13)),
                    SizedBox(height: 6),
                    Text(
                      'Posez vos questions,\nobtenez des réponses instantanées.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Grille fonctionnalités ───────────────────
              const Text(
                'Fonctionnalités',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.05,
                children: [
                  // Mes documents
                  _QuickCard(
                    icon: Icons.folder_rounded,
                    title: 'Mes documents',
                    subtitle: 'Voir mes cours',
                    onTap: () {
                      final state =
                      context.findAncestorStateOfType<_HomeScreenState>();
                      state?.setState(() => state._selectedIndex = 1);
                    },
                  ),

                  // Chatbot
                  _QuickCard(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'Chatbot IA',
                    subtitle: 'Posez vos questions',
                    onTap: () {
                      final state =
                      context.findAncestorStateOfType<_HomeScreenState>();
                      state?.setState(() => state._selectedIndex = 2);
                    },
                  ),

                  // Résumé IA
                  _QuickCard(
                    icon: Icons.auto_awesome_rounded,
                    title: 'Résumé IA',
                    subtitle: 'Générez vos résumés',
                    onTap: () => _openMatiereSheet(
                      context,
                      icon: Icons.auto_awesome_rounded,
                      title: 'Résumé — Choisir une matière',
                      onSelect: (m) => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ResumeDocumentSelectScreen(
                            matiereId: m.id,
                            matiereNom: m.nom,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Quiz IA
                  _QuickCard(
                    icon: Icons.quiz_rounded,
                    title: 'Quiz IA',
                    subtitle: 'Testez vos connaissances',
                    onTap: () => _openMatiereSheet(
                      context,
                      icon: Icons.quiz_rounded,
                      title: 'Quiz — Choisir une matière',
                      onSelect: (m) => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuizDocumentSelectScreen(
                            matiereId: m.id,
                            matiereNom: m.nom,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Flashcards IA
                  _QuickCard(
                    icon: Icons.style_rounded,
                    title: 'Flashcards IA',
                    subtitle: 'Générez vos flashcards',
                    onTap: () => _openMatiereSheet(
                      context,
                      icon: Icons.style_rounded,
                      title: 'Flashcards — Choisir une matière',
                      onSelect: (m) => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FlashcardDocumentSelectScreen(
                            matiereId: m.id,
                            matiereNom: m.nom,
                            hasExisting: false,
                          ),
                        ),
                      ),
                    ),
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

// ══════════════════════════════════════════════════════════════
//  Carte rapide
// ══════════════════════════════════════════════════════════════
class _QuickCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: kPrimary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
//  Bottom-sheet générique de sélection de matière
// ══════════════════════════════════════════════════════════════
class _MatiereSelectorSheet extends StatefulWidget {
  final int filiereId;
  final IconData icon;
  final String title;
  final void Function(Matiere) onSelect;

  const _MatiereSelectorSheet({
    required this.filiereId,
    required this.icon,
    required this.title,
    required this.onSelect,
  });

  @override
  State<_MatiereSelectorSheet> createState() => _MatiereSelectorSheetState();
}

class _MatiereSelectorSheetState extends State<_MatiereSelectorSheet> {
  List<Matiere>? _matieres;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMatieres();
  }

  Future<void> _loadMatieres() async {
    try {
      final list = await AdminService.getMatieresByFiliere(widget.filiereId);
      if (mounted) setState(() => _matieres = list);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceAll('Exception: ', ''));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.85,
      expand: false,
      builder: (ctx, scrollCtrl) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Titre
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Row(
                  children: [
                    Icon(widget.icon,
                        color: const Color(0xFF1D9E75), size: 22),
                    const SizedBox(width: 10),
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // Contenu
              Expanded(child: _buildContent(scrollCtrl)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContent(ScrollController scrollCtrl) {
    if (_matieres == null && _error == null) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF1D9E75)),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            _error!,
            style: const TextStyle(color: Colors.red),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (_matieres!.isEmpty) {
      return const Center(
        child: Text('Aucune matière disponible',
            style: TextStyle(color: Colors.grey)),
      );
    }

    return ListView.separated(
      controller: scrollCtrl,
      padding: const EdgeInsets.all(12),
      itemCount: _matieres!.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final m = _matieres![index];
        return ListTile(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFE1F5EE),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.menu_book_rounded,
                color: Color(0xFF1D9E75), size: 20),
          ),
          title: Text(
            m.nom,
            style: const TextStyle(
                fontWeight: FontWeight.w500, fontSize: 14),
          ),
          subtitle: m.semestre != null && m.semestre!.isNotEmpty
              ? Text(m.semestre!,
              style:
              TextStyle(fontSize: 12, color: Colors.grey[500]))
              : null,
          trailing: const Icon(Icons.arrow_forward_ios_rounded,
              size: 14, color: Colors.grey),
          onTap: () {
            Navigator.pop(context);
            widget.onSelect(m);
          },
        );
      },
    );
  }
}