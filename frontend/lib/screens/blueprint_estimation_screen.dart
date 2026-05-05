import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

// ─── Blueprint Palette ────────────────────────────────────────────────────────
const _bpBlue    = Color(0xFF0A2463);   // classic blueprint blue
const _bpInk     = Color(0xFFF0F4F8);   // white ink
const _bpInkDim  = Color(0x88F0F4F8);   // faded ink
const _bpGrid    = Color(0x11FFFFFF);   // subtle grid line
const _accent    = Color(0xFF00C896);   // planx teal

class BlueprintEstimationScreen extends StatefulWidget {
  final Map<String, dynamic> projectData;
  const BlueprintEstimationScreen({super.key, required this.projectData});

  @override
  State<BlueprintEstimationScreen> createState() => _BlueprintEstimationScreenState();
}

class _BlueprintEstimationScreenState extends State<BlueprintEstimationScreen> {
  // ─── State for Manual Material Selection ────────────────────────────────────
  final Map<String, Map<String, dynamic>> _materials = {
    'Cement': {
      'options': ['UltraTech (Premium)', 'ACC Concrete+', 'Birla Gold'],
      'selected': 'UltraTech (Premium)',
      'price_per_unit': 450.0,
      'base_price': 450.0,
      'unit': 'bag',
      'qty_multiplier': 0.45,
    },
    'Steel': {
      'options': ['TATA Tiscon SD', 'JSW Neosteel 550D', 'Vizag Steel'],
      'selected': 'TATA Tiscon SD',
      'price_per_unit': 78.0,
      'base_price': 78.0,
      'unit': 'kg',
      'qty_multiplier': 4.8,
    },
    'Sand & Aggregate': {
      'options': ['M-Sand (Double Washed)', 'P-Sand (Plastering)', 'River Sand'],
      'selected': 'M-Sand (Double Washed)',
      'price_per_unit': 65.0,
      'base_price': 65.0,
      'unit': 'cft',
      'qty_multiplier': 1.8,
    },
    'Aggregates': {
      'options': ['20mm Blue Metal', '40mm Blue Metal', 'Granite Chips'],
      'selected': '20mm Blue Metal',
      'price_per_unit': 55.0,
      'base_price': 55.0,
      'unit': 'cft',
      'qty_multiplier': 1.4,
    },
    'Bricks / Blocks': {
      'options': ['First Class Red Bricks', 'AAC Blocks (Lightweight)', 'Solid Concrete Blocks'],
      'selected': 'First Class Red Bricks',
      'price_per_unit': 11.0,
      'base_price': 11.0,
      'unit': 'pcs',
      'qty_multiplier': 24.0,
    },
    'Flooring': {
      'options': ['Vitrified Tiles (Kajaria)', 'Indian Marble', 'Italian Granite'],
      'selected': 'Vitrified Tiles (Kajaria)',
      'price_per_unit': 140.0,
      'base_price': 140.0,
      'unit': 'sqft',
      'qty_multiplier': 1.15,
    },
    'Electrical': {
      'options': ['Havells / Finolex (Std)', 'L&T / Legrand (Prem)', 'Anchor (Economy)'],
      'selected': 'Havells / Finolex (Std)',
      'price_per_unit': 1200.0,
      'base_price': 1200.0,
      'unit': 'point',
      'qty_multiplier': 0.08, 
    },
    'Plumbing': {
      'options': ['Ashirvad CPVC', 'Astral FlowGuard', 'Supreme Pipes'],
      'selected': 'Ashirvad CPVC',
      'price_per_unit': 3200.0,
      'base_price': 3200.0,
      'unit': 'point',
      'qty_multiplier': 0.03,
    },
    'Woodwork': {
      'options': ['Burma Teak Wood', 'Honné Wood', 'Flush Doors (Std)'],
      'selected': 'Burma Teak Wood',
      'price_per_unit': 4800.0,
      'base_price': 4800.0,
      'unit': 'cft',
      'qty_multiplier': 0.02,
    },
    'Painting': {
      'options': ['Asian Royale (Luxury)', 'Berger Silk', 'Nippon (Std)'],
      'selected': 'Asian Royale (Luxury)',
      'price_per_unit': 35.0,
      'base_price': 35.0,
      'unit': 'sqft',
      'qty_multiplier': 3.2, // total wall surface approx
    },
  };

  double _totalArea = 0;

  @override
  void initState() {
    super.initState();
    _totalArea = (widget.projectData['cost_data']?['total_area_sqft'] ?? 1200.0).toDouble();
  }

  double _calculateTotal() {
    double total = 0;
    _materials.forEach((key, data) {
      double qty = _totalArea * data['qty_multiplier'];
      total += qty * data['price_per_unit'];
    });
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final liveTotal = _calculateTotal();

    return Container(
      color: _bpBlue,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _GridPainter())),
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ESTIMATION / REAL-TIME CONFIG',
                  style: TextStyle(
                    color: _bpInk,
                    fontSize: 24,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 2.0,
                    fontFamily: 'Courier',
                  ),
                ).animate().fadeIn(),
                
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  height: 1,
                  width: double.infinity,
                  color: _bpInk.withOpacity(0.3),
                ),

                // ─── LIVE TOTAL CARD ──────────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    border: Border.all(color: _accent, width: 2),
                    color: _accent.withOpacity(0.05),
                  ),
                  child: Column(
                    children: [
                      const Text('ESTIMATED PROJECT TOTAL', 
                        style: TextStyle(color: _accent, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2)),
                      const SizedBox(height: 10),
                      Text('₹${(liveTotal / 100000).toStringAsFixed(2)} Lakhs',
                        style: const TextStyle(color: _bpInk, fontSize: 36, fontWeight: FontWeight.bold, fontFamily: 'Courier')),
                      Text('FOR $_totalArea SQ.FT.', style: TextStyle(color: _bpInk.withOpacity(0.5), fontSize: 11)),
                    ],
                  ),
                ).animate().shimmer(duration: 2.seconds),

                const SizedBox(height: 40),

                const Text('I. MATERIAL SELECTION (MANUAL)', 
                  style: TextStyle(color: _bpInk, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1)),
                const SizedBox(height: 20),

                // ─── MATERIAL LIST ───────────────────────────────────────────
                ..._materials.entries.map((entry) {
                  final name = entry.key;
                  final data = entry.value;
                  return _buildMaterialEditor(name, data);
                }),

                const SizedBox(height: 60),
                
                // ── Technical Footer ──
                Align(
                  alignment: Alignment.bottomRight,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(width: 150, height: 1, color: _bpInkDim),
                      const SizedBox(height: 8),
                      const Text('TECHNICAL SPECIFICATION VERIFIED', 
                        style: TextStyle(color: _bpInkDim, fontSize: 9, letterSpacing: 1)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMaterialEditor(String name, Map<String, dynamic> data) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: _bpInkDim.withOpacity(0.3)),
        color: Colors.white.withOpacity(0.02),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(name.toUpperCase(), style: const TextStyle(color: _accent, fontWeight: FontWeight.bold, fontSize: 13)),
              Text('₹${data['price_per_unit']}/${data['unit']}', style: const TextStyle(color: _bpInk, fontSize: 12, fontFamily: 'Courier')),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: _bpInkDim),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: data['selected'],
                      dropdownColor: _bpBlue,
                      isExpanded: true,
                      style: const TextStyle(color: _bpInk, fontSize: 14),
                      items: (data['options'] as List<String>).map((opt) => DropdownMenuItem(
                        value: opt,
                        child: Text(opt),
                      )).toList(),
                      onChanged: (val) {
                        setState(() {
                          data['selected'] = val;
                          // Reset to base price then apply premium if applicable
                          double bp = data['base_price'];
                          if (val!.contains('TATA') || val.contains('UltraTech') || val.contains('Italian')) {
                            data['price_per_unit'] = bp * 1.2;
                          } else if (val.contains('ACC') || val.contains('JSW') || val.contains('AAC')) {
                            data['price_per_unit'] = bp * 1.1;
                          } else {
                            data['price_per_unit'] = bp;
                          }
                        });
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BlueprintSection extends StatelessWidget {
  final String label;
  final dynamic value;
  final bool isHighlighted;
  final int delay;

  const _BlueprintSection({
    required this.label,
    required this.value,
    this.isHighlighted = false,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    final amount = (value as num?)?.toInt() ?? 0;
    final formatted = amount >= 100000 
        ? '${(amount / 100000).toStringAsFixed(1)}L' 
        : '$amount';

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(
            color: isHighlighted ? _bpInk : _bpInkDim,
            width: isHighlighted ? 2 : 1,
          ),
          color: isHighlighted ? _bpInk.withOpacity(0.05) : Colors.transparent,
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: isHighlighted ? _bpInk : _bpInkDim,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '₹$formatted',
              style: TextStyle(
                color: _bpInk,
                fontSize: 20,
                fontWeight: FontWeight.w300,
                fontFamily: 'Courier',
              ),
            ),
          ],
        ),
      ).animate().fadeIn(delay: Duration(milliseconds: delay)).slideY(begin: 0.1, end: 0),
    );
  }
}

class _BlueprintRow extends StatelessWidget {
  final String label;
  final dynamic value;
  final int delay;

  const _BlueprintRow({required this.label, required this.value, required this.delay});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(color: _bpInk, fontSize: 12, letterSpacing: 0.5),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: CustomPaint(
              painter: _DottedLinePainter(),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '₹${value.toString()}',
            style: const TextStyle(color: _bpInk, fontSize: 13, fontFamily: 'Courier'),
          ),
        ],
      ).animate().fadeIn(delay: Duration(milliseconds: delay)),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _bpGrid
      ..strokeWidth = 0.5;

    const double step = 30.0;

    for (double i = 0; i < size.width; i += step) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double i = 0; i < size.height; i += step) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DottedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _bpInkDim
      ..strokeWidth = 1;

    const double dashWidth = 2, dashSpace = 4;
    double startX = 0;
    while (startX < size.width) {
      canvas.drawLine(Offset(startX, size.height / 2 + 4), Offset(startX + dashWidth, size.height / 2 + 4), paint);
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
