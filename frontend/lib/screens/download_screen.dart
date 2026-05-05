import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:web/web.dart' as web;
import 'dart:ui_web' as ui_web;
import 'dart:js_interop';

const _bg      = Color(0xFF0D1B2A);
const _surface = Color(0xFF132237);
const _accent  = Color(0xFF00C896);
const _textPri = Color(0xFFE8F0F7);
const _textSec = Color(0xFF7A93AD);

class DownloadScreen extends StatelessWidget {
  final Map<String, dynamic> projectData;
  const DownloadScreen({super.key, required this.projectData});

  String _formatDate(String? raw) {
    if (raw == null) return '—';
    try {
      final dt = DateTime.parse(raw);
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final name      = projectData['name'] ?? 'My Project';
    final createdAt = _formatDate(projectData['created_at']?.toString());

    final reports = [
      _Report(
        icon: Icons.architecture_rounded,
        label: 'Full Project Report',
        sub: 'PDF — Vastu + Estimation + Structural',
        color: _accent,
      ),
      _Report(
        icon: Icons.view_in_ar_rounded,
        label: '3D Model Data (JSON)',
        sub: 'Raw model data for the 3D viewer',
        color: const Color(0xFF6C8EF5),
      ),
      _Report(
        icon: Icons.self_improvement_outlined,
        label: 'Vastu Analysis PDF',
        sub: 'Detailed Vastu Shastra compliance report',
        color: const Color(0xFFFFAA40),
      ),
      _Report(
        icon: Icons.calculate_outlined,
        label: 'Cost Estimate Sheet',
        sub: 'Room-wise breakdown in CSV format',
        color: const Color(0xFFFF6B6B),
      ),
    ];

    return Container(
      color: _bg,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────────
            const Text(
              'Download Report',
              style: TextStyle(
                color: _textPri,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ).animate().fadeIn(),
            const SizedBox(height: 4),
            Text(
              'Project: $name  ·  Generated: $createdAt',
              style: const TextStyle(color: _textSec, fontSize: 13),
            ).animate().fadeIn(delay: 80.ms),
            const SizedBox(height: 28),

            // ── Summary Card ─────────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _accent.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _accent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.folder_zip_outlined,
                            color: _accent, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                                color: _textPri,
                                fontSize: 15,
                                fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text('Created: $createdAt',
                              style: const TextStyle(
                                  color: _textSec, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => _downloadAll(context, projectData),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Download All Reports'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accent,
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      textStyle: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 120.ms).slideY(begin: 0.06, end: 0),

            const SizedBox(height: 24),

            const Text(
              'Individual Downloads',
              style: TextStyle(
                color: _textPri,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ).animate().fadeIn(delay: 160.ms),
            const SizedBox(height: 12),

            // ── Report rows ───────────────────────────────────────────────────
            ...reports.asMap().entries.map((e) => _ReportRow(
                  report: e.value,
                  delay: 180 + (e.key * 50).toInt(),
                  onTap: () => _downloadSingle(context, e.value.label, projectData),
                )),
          ],
        ),
      ),
    );
  }

  void _downloadAll(BuildContext ctx, Map<String, dynamic> data) {
    final name = data['name'] ?? 'Project';
    final model = data['model_data'] ?? {};
    final cost = model['_cost'] ?? {};
    final vastu = model['_vastu'] ?? {};
    
    final StringBuffer buffer = StringBuffer();
    buffer.writeln('==========================================');
    buffer.writeln('       PLANX ARCHITECTURAL REPORT        ');
    buffer.writeln('==========================================');
    buffer.writeln('Project: $name');
    buffer.writeln('Date:    ${DateTime.now().toString().split('.')[0]}');
    buffer.writeln('------------------------------------------\n');

    buffer.writeln('💰 CONSTRUCTION COST ESTIMATES');
    buffer.writeln('------------------------------');
    if (cost['estimates'] != null) {
      final est = cost['estimates'];
      buffer.writeln('Basic Package:    ₹${est['basic'] ?? 'N/A'}');
      buffer.writeln('Standard Package: ₹${est['standard'] ?? 'N/A'}');
      buffer.writeln('Premium Package:  ₹${est['premium'] ?? 'N/A'}');
      buffer.writeln('\n*Rates are based on current Indian market standards.');
    } else {
      buffer.writeln('No cost data available.');
    }
    buffer.writeln('\n');

    buffer.writeln('🧭 VASTU SHASTRA ANALYSIS');
    buffer.writeln('-------------------------');
    buffer.writeln('Compliance Score: ${vastu['score'] ?? 'N/A'}/100');
    buffer.writeln('Overall Grade:    ${vastu['grade'] ?? 'N/A'}');
    
    buffer.writeln('\n[Strengths]');
    for (var s in (vastu['strengths'] ?? [])) { buffer.writeln('✓ $s'); }
    
    buffer.writeln('\n[Compliance Issues]');
    for (var v in (vastu['violations'] ?? [])) { buffer.writeln('! $v'); }
    
    buffer.writeln('\n[Recommendations]');
    for (var r in (vastu['suggestions'] ?? [])) { buffer.writeln('• $r'); }
    buffer.writeln('\n');

    buffer.writeln('📐 ROOM-BY-ROOM BREAKDOWN');
    buffer.writeln('-------------------------');
    final rooms = cost['room_breakdown'] ?? [];
    if (rooms.isNotEmpty) {
      for (var r in rooms) {
        buffer.writeln('${(r['name'] ?? 'Room').padRight(18)} : ${r['area']} sq.ft (₹${r['cost']})');
      }
    } else {
      buffer.writeln('Room details not found.');
    }
    buffer.writeln('\n');

    buffer.writeln('==========================================');
    buffer.writeln('       Generated by PlanX AI v1.0        ');
    buffer.writeln('==========================================');
    
    if (kIsWeb) {
      _triggerWebDownload('${name.toString().toLowerCase().replaceAll(' ', '_')}_report.txt', buffer.toString());
    }
    
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        content: Text('Downloading Readable $name Report...'),
        backgroundColor: _accent.withOpacity(0.9),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _downloadSingle(
      BuildContext ctx, String label, Map<String, dynamic> data) {
    if (kIsWeb) {
      final filename =
          '${label.toLowerCase().replaceAll(' ', '_')}.json';
      _triggerWebDownload(filename, json.encode(data));
    }
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        content: Text('Downloading $label…'),
        backgroundColor: _accent.withOpacity(0.9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _triggerWebDownload(String filename, String content) {
    if (!kIsWeb) return;
    
    final bytes = utf8.encode(content);
    final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: 'text/plain'));
    final url = web.URL.createObjectURL(blob);
    
    final anchor = web.HTMLAnchorElement()
      ..href = url
      ..download = filename;
    
    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    web.URL.revokeObjectURL(url);
  }
}

class _Report {
  final IconData icon;
  final String label, sub;
  final Color color;
  const _Report(
      {required this.icon,
      required this.label,
      required this.sub,
      required this.color});
}

class _ReportRow extends StatelessWidget {
  final _Report report;
  final int delay;
  final VoidCallback onTap;

  const _ReportRow(
      {required this.report, required this.delay, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: report.color.withOpacity(0.15), width: 1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: report.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(report.icon, color: report.color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(report.label,
                      style: const TextStyle(
                          color: _textPri,
                          fontSize: 13,
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(report.sub,
                      style:
                          const TextStyle(color: _textSec, fontSize: 11)),
                ],
              ),
            ),
            Icon(Icons.download_outlined, color: report.color, size: 20),
          ],
        ),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay)).slideX(begin: 0.04, end: 0);
  }
}
