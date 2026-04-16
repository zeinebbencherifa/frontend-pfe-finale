import 'package:flutter/material.dart';
import 'package:flutter/services.dart';


class SummaryDetailScreen extends StatefulWidget {
  final String        titre;
  final String        resume;
  final int           coursId;
  final Future<void> Function() onRefresh;

  const SummaryDetailScreen({
    super.key,
    required this.titre,
    required this.resume,
    required this.coursId,
    required this.onRefresh,
  });

  @override
  State<SummaryDetailScreen> createState() => _SummaryDetailScreenState();
}

class _SummaryDetailScreenState extends State<SummaryDetailScreen> {
  late String _resume;
  bool        _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _resume = widget.resume;
  }

  Future<void> _regenerer() async {
    setState(() => _isRefreshing = true);
    try {
      await widget.onRefresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Résumé regénéré avec succès'),
            backgroundColor: Color(0xFF7B3FC4),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  void _copier() {
    Clipboard.setData(ClipboardData(text: _resume));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Résumé copié dans le presse-papier'),
        backgroundColor: Color(0xFF7B3FC4),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF7B3FC4),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Résumé IA',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold)),
            Text(
              widget.titre,
              style: const TextStyle(
                  fontSize: 11, color: Colors.white70),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          // ── Copier ──────────────────────────────────
          IconButton(
            tooltip: 'Copier',
            icon: const Icon(Icons.copy_rounded),
            onPressed: _copier,
          ),
          // ── Regénérer ─────────────────────────────
          _isRefreshing
              ? const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2),
            ),
          )
              : IconButton(
            tooltip: 'Regénérer',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _regenerer,
          ),
        ],
      ),
      body: Column(
        children: [
          // ── En-tête document ──────────────────────────
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.picture_as_pdf_rounded,
                      color: Colors.red, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.titre,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1A1A2E)),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome_rounded,
                              size: 12, color: Color(0xFF7B3FC4)),
                          const SizedBox(width: 4),
                          Text(
                            'Généré par IA',
                            style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[500]),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // ── Contenu du résumé ─────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  _resume,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xFF1A1A2E),
                    height: 1.7,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
            ),
          ),

          // ── Bouton bas : regénérer ─────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            color: Colors.white,
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isRefreshing ? null : _regenerer,
                icon: _isRefreshing
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF7B3FC4)),
                )
                    : const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  _isRefreshing ? 'Regénération...' : 'Regénérer le résumé',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF7B3FC4),
                  side: const BorderSide(color: Color(0xFF7B3FC4)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}