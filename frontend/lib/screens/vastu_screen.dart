import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/api_service.dart';

const _bg      = Color(0xFF0D1B2A);
const _surface = Color(0xFF132237);
const _accent  = Color(0xFF00C896);
const _textPri = Color(0xFFE8F0F7);
const _textSec = Color(0xFF7A93AD);

class VastuScreen extends StatefulWidget {
  final Map<String, dynamic> projectData;
  const VastuScreen({super.key, required this.projectData});

  @override
  State<VastuScreen> createState() => _VastuScreenState();
}

class _VastuScreenState extends State<VastuScreen> {
  late Future<Map<String, dynamic>> _vastuFuture;
  String _selectedLang = 'English'; 

  @override
  void initState() {
    super.initState();
    _vastuFuture = ApiService().analyzeVastu(widget.projectData['id'].toString());
  }

  void _fetchVastu() {
    setState(() {
      _vastuFuture = ApiService().analyzeVastu(
        widget.projectData['id'].toString(),
        lang: _selectedLang,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _bg,
      child: FutureBuilder<Map<String, dynamic>>(
        future: _vastuFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _accent),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}',
                  style: const TextStyle(color: Colors.redAccent)),
            );
          }
          final v = snapshot.data!;
          final score = v['score'] ?? 72;
          final grade = v['grade'] ?? 'B';
          return SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header ──────────────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedLang == 'Tamil' ? 'வாஸ்து அறிக்கை' : 'Vastu Report',
                          style: const TextStyle(
                            color: _textPri,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _selectedLang == 'Tamil' 
                            ? 'AI-மூலம் வாஸ்து சாஸ்திர ஆய்வு' 
                            : 'AI-powered Vastu Shastra analysis',
                          style: const TextStyle(color: _textSec, fontSize: 13),
                        ),
                      ],
                    ),
                    // Language Switcher
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _accent.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          _LangChip(
                            label: 'EN',
                            isSelected: _selectedLang == 'English',
                            onTap: () {
                              if (_selectedLang != 'English') {
                                setState(() => _selectedLang = 'English');
                                _fetchVastu();
                              }
                            },
                          ),
                          _LangChip(
                            label: 'தமிழ்',
                            isSelected: _selectedLang == 'Tamil',
                            onTap: () {
                              if (_selectedLang != 'Tamil') {
                                setState(() => _selectedLang = 'Tamil');
                                _fetchVastu();
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ).animate().fadeIn(),
                const SizedBox(height: 28),

                // ── Score Card ───────────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _accent.withOpacity(0.25)),
                  ),
                  child: Row(
                    children: [
                      // Score circle
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _accent, width: 3),
                        ),
                        child: Center(
                          child: Text(
                            '$score',
                            style: const TextStyle(
                              color: _accent,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Grade $grade',
                            style: const TextStyle(
                              color: _textPri,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Vastu Compliance Score',
                            style: TextStyle(color: _textSec, fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 120.ms).slideY(begin: 0.08, end: 0),

                const SizedBox(height: 24),
                _Section(
                  title: _selectedLang == 'Tamil' ? 'முக்கிய பலங்கள்' : 'Key Strengths',
                  items: List<String>.from(v['strengths'] ?? []),
                  color: _accent,
                  icon: Icons.check_circle_outline_rounded,
                  delay: 160,
                ),
                const SizedBox(height: 16),
                _Section(
                  title: _selectedLang == 'Tamil' ? 'வாஸ்து குறைபாடுகள்' : 'Violations',
                  items: List<String>.from(v['violations'] ?? []),
                  color: const Color(0xFFFF6B6B),
                  icon: Icons.warning_amber_rounded,
                  delay: 200,
                ),
                const SizedBox(height: 16),
                _Section(
                  title: _selectedLang == 'Tamil' ? 'ஆலோசனைகள்' : 'Suggestions',
                  items: List<String>.from(v['suggestions'] ?? []),
                  color: const Color(0xFFFFAA40),
                  icon: Icons.lightbulb_outline_rounded,
                  delay: 240,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<String> items;
  final Color color;
  final IconData icon;
  final int delay;

  const _Section({
    required this.title,
    required this.items,
    required this.color,
    required this.icon,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item,
                        style: const TextStyle(
                          color: _textPri,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay)).slideY(begin: 0.06, end: 0);
  }
}

class _LangChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _LangChip({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? _accent : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.black87 : _textSec,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
