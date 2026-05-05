import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/api_service.dart';

class UploadScreen extends StatefulWidget {
  final void Function(Map<String, dynamic> project)? onProjectLoaded;
  const UploadScreen({super.key, this.onProjectLoaded});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final ApiService _apiService = ApiService();

  bool _isLoading = false;
  String _loadingMessage = 'Analyzing floor plan...';
  XFile? _groundFile;
  XFile? _firstFloorFile;
  int _selectedFloors = 1; // 1 = G+0, 2 = G+1

  // ─── Color tokens ──────────────────────────────────────────────────────────
  static const _bg = Color(0xFF0D1B2A);
  static const _surface = Color(0xFF132237);
  static const _navy = Color(0xFF00C896);
  static const _blue = Color(0xFF00C896);
  static const _textPrimary = Color(0xFFE8F0F7);
  static const _textSecondary = Color(0xFF7A93AD);
  static const _border = Color(0xFF1E3248);
  static const _green = Color(0xFF00C896);

  final List<String> _messages = [
    '📷  Step 1: Processing image with Gemini Vision…',
    '🧠  Step 2: Extracting rooms, walls & doors…',
    '🏗️  Step 3: Building your 3D model…',
    '🏠  Step 4: Generating elevation views…',
    '🧿  Step 5: Running Vastu analysis…',
    '💰  Step 6: Calculating cost estimate…',
    '✅  Saving your project…',
  ];

  // ── Pick image ──────────────────────────────────────────────────────────────
  Future<void> _pick(bool isGround) async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f != null)
      setState(() => isGround ? _groundFile = f : _firstFloorFile = f);
  }

  void _remove(bool isGround) =>
      setState(() => isGround ? _groundFile = null : _firstFloorFile = null);

  // ── Upload & process ────────────────────────────────────────────────────────
  Future<void> _generate() async {
    if (_groundFile == null) return;
    setState(() {
      _isLoading = true;
      _loadingMessage = _messages[0];
    });

    int idx = 1;
    final timer = Stream.periodic(const Duration(seconds: 4)).listen((_) {
      if (mounted && _isLoading)
        setState(() => _loadingMessage = _messages[idx++ % _messages.length]);
    });

    try {
      final first = _selectedFloors == 2 ? _firstFloorFile : null;
      final res = await _apiService.uploadPlan(
        _groundFile!,
        first,
        'My Project',
      );
      timer.cancel();
      if (mounted) {
        widget.onProjectLoaded?.call(res['project'] as Map<String, dynamic>);
      }
    } catch (e) {
      timer.cancel();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool get _canGenerate =>
      _groundFile != null && (_selectedFloors == 1 || _firstFloorFile != null);

  // ── Build ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Container(
      color: _bg,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 32),
              _buildTitle(),
              const SizedBox(height: 32),
              _buildFloorSelector(),
              const SizedBox(height: 28),
              _buildUploadSection(),
              const SizedBox(height: 32),
              _buildDivider(),
              const SizedBox(height: 24),
              _buildGenerateButton(),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // ── Title ───────────────────────────────────────────────────────────────────
  Widget _buildTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Home Map',
          style: TextStyle(
            color: _textPrimary,
            fontSize: 28,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ).animate().fadeIn(duration: 400.ms),
        const SizedBox(height: 6),
        const Text(
          'Upload your floor plan to generate a full AI-powered analysis',
          style: TextStyle(color: _textSecondary, fontSize: 14, height: 1.5),
        ).animate().fadeIn(delay: 100.ms),
      ],
    );
  }

  // ── Floor selector ──────────────────────────────────────────────────────────
  Widget _buildFloorSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Number of Floors'),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: _border.withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [_floorTab(1, '0  (Floor)'), _floorTab(2, '1  (Floor)')],
          ),
        ),
      ],
    ).animate().fadeIn(delay: 150.ms);
  }

  Widget _floorTab(int floors, String label) {
    final selected = _selectedFloors == floors;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _selectedFloors = floors;
          if (floors == 1) _firstFloorFile = null;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? _navy : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : _textSecondary,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ),
    );
  }

  // ── Upload section ──────────────────────────────────────────────────────────
  Widget _buildUploadSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Floor Plans'),
        const SizedBox(height: 10),
        _uploadCard(
          title: 'Ground Floor',
          subtitle: 'Required',
          file: _groundFile,
          isGround: true,
        ).animate().fadeIn(delay: 200.ms),
        if (_selectedFloors == 2) ...[
          const SizedBox(height: 12),
          _uploadCard(
            title: 'First Floor',
            subtitle: 'Optional',
            file: _firstFloorFile,
            isGround: false,
          ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.08, end: 0),
        ],
        const SizedBox(height: 10),
        Text(
          'Accepted: PNG, JPG · Max 10 MB',
          style: TextStyle(
            fontSize: 11,
            color: _textSecondary.withOpacity(0.7),
          ),
        ),
      ],
    );
  }

  Widget _uploadCard({
    required String title,
    required String subtitle,
    required XFile? file,
    required bool isGround,
  }) {
    final hasFile = file != null;
    return GestureDetector(
      onTap: _isLoading ? null : () => _pick(isGround),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasFile ? _green.withOpacity(0.5) : _blue.withOpacity(0.25),
            width: 1.5,
            style: hasFile ? BorderStyle.solid : BorderStyle.solid,
          ),
        ),
        child: hasFile
            ? _fileRow(file!, isGround)
            : _emptySlot(title, subtitle),
      ),
    );
  }

  Widget _emptySlot(String title, String subtitle) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: _blue.withOpacity(0.07),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.upload_file_outlined, color: _blue, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$subtitle · Tap to browse',
                style: const TextStyle(color: _textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
        const Icon(
          Icons.chevron_right_rounded,
          color: _textSecondary,
          size: 20,
        ),
      ],
    );
  }

  Widget _fileRow(XFile file, bool isGround) {
    final name = file.name.length > 32
        ? '${file.name.substring(0, 29)}…'
        : file.name;
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: _green.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.check_circle_outline_rounded,
            color: _green,
            size: 26,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  color: _textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Ready to upload',
                style: TextStyle(color: _green, fontSize: 12),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => _remove(isGround),
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.close_rounded,
              color: Color(0xFFDC2626),
              size: 16,
            ),
          ),
        ),
      ],
    );
  }

  // ── Divider ─────────────────────────────────────────────────────────────────
  Widget _buildDivider() {
    return const Divider(color: _border, thickness: 1, height: 1);
  }

  // ── Generate button ─────────────────────────────────────────────────────────
  Widget _buildGenerateButton() {
    if (_isLoading) {
      return Column(
        children: [
          const LinearProgressIndicator(
            color: _navy,
            backgroundColor: _border,
            minHeight: 2,
          ),
          const SizedBox(height: 20),
          Text(
            _loadingMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'This may take few seconds',
            style: TextStyle(color: Color(0xFFBBBEC6), fontSize: 11),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: _canGenerate ? _generate : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 52,
        width: double.infinity,
        decoration: BoxDecoration(
          color: _canGenerate ? _navy : _border,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _canGenerate
                  ? 'Generate 3D Model'
                  : 'Select floor plan to continue',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: _canGenerate ? Colors.white : _textSecondary,
                letterSpacing: 0.1,
              ),
            ),
            if (_canGenerate) ...[
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 18,
              ),
            ],
          ],
        ),
      ),
    ).animate().fadeIn(delay: 300.ms);
  }

  // ── Helper ──────────────────────────────────────────────────────────────────
  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: _textPrimary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    );
  }
}
