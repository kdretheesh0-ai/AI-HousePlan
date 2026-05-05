import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

const _bg      = Color(0xFF0D1B2A);
const _surface = Color(0xFF132237);
const _accent  = Color(0xFF00C896);
const _textPri = Color(0xFFE8F0F7);
const _textSec = Color(0xFF7A93AD);

class StructuralScreen extends StatelessWidget {
  final Map<String, dynamic> projectData;
  const StructuralScreen({super.key, required this.projectData});

  @override
  Widget build(BuildContext context) {
    final modelData = projectData['model_data'] as Map<String, dynamic>? ?? {};
    final ground = (modelData['floors'] as Map<String, dynamic>?)?['ground']
        as Map<String, dynamic>? ?? {};
    final project = (ground['project'] as Map<String, dynamic>?) ??
        (modelData['project'] as Map<String, dynamic>?) ?? {};
    final rooms   = (ground['rooms']  as List<dynamic>?) ?? [];
    final walls   = (ground['walls']  as List<dynamic>?) ?? [];
    final doors   = (ground['doors']  as List<dynamic>?) ?? [];
    final windows = (ground['windows'] as List<dynamic>?) ?? [];

    final pw = project['width'] ?? 30;
    final ph = project['height'] ?? 40;
    final floors = (modelData['floors'] as Map?)?.length ?? 1;

    final specs = [
      _Spec('Plot Dimensions',  '${pw}ft × ${ph}ft'),
      _Spec('Total Area',       '${(pw * ph).toStringAsFixed(0)} sq ft'),
      _Spec('Floors',           '$floors floor${floors > 1 ? "s" : ""}'),
      _Spec('Rooms Detected',   '${rooms.length}'),
      _Spec('Wall Segments',    '${walls.length}'),
      _Spec('Doors',            '${doors.length}'),
      _Spec('Windows',          '${windows.length}'),
      _Spec('Wall Height',      '10 ft (standard)'),
      _Spec('Slab Thickness',   '0.5 ft'),
    ];

    return Container(
      color: _bg,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Structural Report',
              style: TextStyle(
                color: _textPri,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ).animate().fadeIn(),
            const SizedBox(height: 4),
            const Text(
              'Extracted structural data from your floor plan',
              style: TextStyle(color: _textSec, fontSize: 13),
            ).animate().fadeIn(delay: 80.ms),
            const SizedBox(height: 28),

            // ── Specs grid ────────────────────────────────────────────────────
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 2.2,
              children: specs
                  .asMap()
                  .entries
                  .map((e) => _SpecCard(
                        label: e.value.label,
                        value: e.value.value,
                        delay: 100 + e.key * 40,
                      ))
                  .toList(),
            ),

            const SizedBox(height: 28),

            // ── Room Table ────────────────────────────────────────────────────
            const Text(
              'Room Schedule',
              style: TextStyle(
                color: _textPri,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ).animate().fadeIn(delay: 300.ms),
            const SizedBox(height: 12),
            if (rooms.isEmpty)
              const Center(
                child: Text('No room data available',
                    style: TextStyle(color: _textSec)),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _accent.withOpacity(0.12)),
                ),
                child: Column(
                  children: [
                    // Header row
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      child: Row(
                        children: const [
                          Expanded(
                              flex: 3,
                              child: Text('Room',
                                  style: TextStyle(
                                      color: _accent,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600))),
                          Expanded(
                              child: Text('W',
                                  style: TextStyle(color: _accent, fontSize: 12),
                                  textAlign: TextAlign.center)),
                          Expanded(
                              child: Text('H',
                                  style: TextStyle(color: _accent, fontSize: 12),
                                  textAlign: TextAlign.center)),
                          Expanded(
                              child: Text('Area',
                                  style: TextStyle(color: _accent, fontSize: 12),
                                  textAlign: TextAlign.right)),
                        ],
                      ),
                    ),
                    const Divider(color: Color(0xFF1E3248), height: 1),
                    ...rooms.asMap().entries.map((e) {
                      final r = e.value as Map<String, dynamic>;
                      final w = (r['width'] as num?)?.toDouble() ?? 0;
                      final h = (r['height'] as num?)?.toDouble() ?? 0;
                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                    flex: 3,
                                    child: Text(r['name'] ?? 'Room',
                                        style: const TextStyle(
                                            color: _textPri, fontSize: 13))),
                                Expanded(
                                    child: Text('${w.toStringAsFixed(1)}\'',
                                        style: const TextStyle(
                                            color: _textSec, fontSize: 12),
                                        textAlign: TextAlign.center)),
                                Expanded(
                                    child: Text('${h.toStringAsFixed(1)}\'',
                                        style: const TextStyle(
                                            color: _textSec, fontSize: 12),
                                        textAlign: TextAlign.center)),
                                Expanded(
                                    child: Text(
                                        '${(w * h).toStringAsFixed(0)} sqft',
                                        style: const TextStyle(
                                            color: _textPri, fontSize: 12),
                                        textAlign: TextAlign.right)),
                              ],
                            ),
                          ),
                          if (e.key < rooms.length - 1)
                            const Divider(
                                color: Color(0xFF1E3248),
                                height: 1,
                                indent: 16),
                        ],
                      );
                    }).toList(),
                  ],
                ),
              ).animate().fadeIn(delay: 320.ms),
          ],
        ),
      ),
    );
  }
}

class _Spec {
  final String label, value;
  const _Spec(this.label, this.value);
}

class _SpecCard extends StatelessWidget {
  final String label, value;
  final int delay;
  const _SpecCard({required this.label, required this.value, required this.delay});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _accent.withOpacity(0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label,
              style: const TextStyle(color: _textSec, fontSize: 11)),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  color: _textPri,
                  fontSize: 15,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay)).scale(
          begin: const Offset(0.96, 0.96), end: const Offset(1, 1));
  }
}
