import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

const _bg      = Color(0xFF0D1B2A);
const _surface = Color(0xFF132237);
const _accent  = Color(0xFF00C896);
const _textPri = Color(0xFFE8F0F7);
const _textSec = Color(0xFF7A93AD);

class EstimationScreen extends StatelessWidget {
  final Map<String, dynamic> projectData;
  const EstimationScreen({super.key, required this.projectData});

  @override
  Widget build(BuildContext context) {
    final cost = projectData['cost_data'] as Map<String, dynamic>? ?? {};
    final estimates = cost['estimates'] as Map<String, dynamic>? ?? {};
    final breakdown = cost['cost_breakdown'] as Map<String, dynamic>? ?? {};
    final rooms = (cost['room_breakdown'] as List<dynamic>?) ?? [];
    final totalArea = cost['total_area_sqft'] ?? 0;

    return Container(
      color: _bg,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────────
            const Text(
              'Cost Estimation',
              style: TextStyle(
                color: _textPri,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ).animate().fadeIn(),
            const SizedBox(height: 4),
            Text(
              'Total area: $totalArea sq ft  ·  2024 Indian construction rates',
              style: const TextStyle(color: _textSec, fontSize: 13),
            ).animate().fadeIn(delay: 80.ms),
            const SizedBox(height: 28),

            // ── Tier Cards ────────────────────────────────────────────────────
            Row(
              children: [
                _TierCard(
                  label: 'Basic',
                  amount: estimates['basic'],
                  color: _accent,
                  delay: 100,
                ),
                const SizedBox(width: 12),
                _TierCard(
                  label: 'Standard',
                  amount: estimates['standard'],
                  color: const Color(0xFF6C8EF5),
                  delay: 160,
                ),
                const SizedBox(width: 12),
                _TierCard(
                  label: 'Premium',
                  amount: estimates['premium'],
                  color: const Color(0xFFFFAA40),
                  delay: 220,
                ),
              ],
            ),

            const SizedBox(height: 28),

            // ── Breakdown ────────────────────────────────────────────────────
            _SectionHeader(title: 'Cost Breakdown', delay: 260),
            const SizedBox(height: 12),
            ...breakdown.entries.map((e) => _BreakdownRow(
                  label: _formatLabel(e.key),
                  value: e.value,
                  delay: 280,
                )),

            const SizedBox(height: 28),

            // ── Per Room ─────────────────────────────────────────────────────
            _SectionHeader(title: 'Per Room Estimate', delay: 300),
            const SizedBox(height: 12),
            ...rooms.asMap().entries.map((entry) {
              final r = entry.value as Map<String, dynamic>;
              return _BreakdownRow(
                label: r['name'] ?? 'Room',
                value: r['cost'],
                sub: '${r['area']} sq ft @ ₹${r['rate']}/sqft',
                delay: 320 + entry.key * 20,
              );
            }),

            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _accent.withOpacity(0.15)),
              ),
              child: Text(
                cost['note'] ?? '',
                style: const TextStyle(color: _textSec, fontSize: 12, height: 1.5),
              ),
            ).animate().fadeIn(delay: 400.ms),
          ],
        ),
      ),
    );
  }

  String _formatLabel(String key) =>
      key.replaceAll('_', ' ').split(' ').map((w) {
        if (w.isEmpty) return w;
        return w[0].toUpperCase() + w.substring(1);
      }).join(' ');
}

class _TierCard extends StatelessWidget {
  final String label;
  final dynamic amount;
  final Color color;
  final int delay;

  const _TierCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.delay,
  });

  String get _formatted {
    if (amount == null) return '—';
    final val = (amount as num).toInt();
    if (val >= 10000000) return '₹${(val / 10000000).toStringAsFixed(1)}Cr';
    if (val >= 100000)  return '₹${(val / 100000).toStringAsFixed(1)}L';
    return '₹$val';
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3), width: 1),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _formatted,
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ).animate().fadeIn(delay: Duration(milliseconds: delay)).slideY(begin: 0.06, end: 0),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int delay;
  const _SectionHeader({required this.title, required this.delay});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: _textPri,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay));
  }
}

class _BreakdownRow extends StatelessWidget {
  final String label;
  final dynamic value;
  final String? sub;
  final int delay;

  const _BreakdownRow({
    required this.label,
    required this.value,
    this.sub,
    required this.delay,
  });

  String get _formatted {
    if (value == null) return '—';
    final val = (value as num).toInt();
    if (val >= 10000000) return '₹${(val / 10000000).toStringAsFixed(2)}Cr';
    if (val >= 100000)  return '₹${(val / 100000).toStringAsFixed(2)}L';
    return '₹${val.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(color: _textPri, fontSize: 13, fontWeight: FontWeight.w500)),
                if (sub != null) ...[
                  const SizedBox(height: 2),
                  Text(sub!, style: const TextStyle(color: _textSec, fontSize: 11)),
                ]
              ],
            ),
          ),
          Text(
            _formatted,
            style: const TextStyle(
              color: _accent,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay));
  }
}
