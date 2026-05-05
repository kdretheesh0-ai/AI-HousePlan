import 'dart:convert';
import 'dart:js_interop';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/api_service.dart';

// Conditional imports for Web/Mobile
import 'dart:ui_web' as ui_web;
import 'package:web/web.dart' as web;

class ViewerScreen extends StatefulWidget {
  final Map<String, dynamic> projectData;
  final bool isElevation;
  final VoidCallback? onNavigateToVastu;

  const ViewerScreen({
    super.key,
    required this.projectData,
    this.isElevation = false,
    this.onNavigateToVastu,
  });

  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen> {
  // Mobile Controller
  late final WebViewController _mobileController;

  // Web State
  final String _viewId =
      'viewer-iframe-${DateTime.now().millisecondsSinceEpoch}';
  web.HTMLIFrameElement? _webIFrame;

  bool _isWebViewReady = false;

  @override
  void initState() {
    super.initState();

    if (kIsWeb) {
      _setupWebView();
    } else {
      _setupMobileView();
    }
  }

  void _setupWebView() {
    final viewParam = widget.isElevation
        ? '?view=elevation&hideToolbar=true'
        : '';
    final url = 'assets/viewer/viewer.html$viewParam';

    ui_web.platformViewRegistry.registerViewFactory(_viewId, (int viewId) {
      _webIFrame = web.HTMLIFrameElement()
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.border = 'none'
        ..style.display = 'block'
        ..src = url;

      // When the iframe is ready, it will ping us, and we'll send the data
      web.window.addEventListener(
        'message',
        (web.Event event) {
          final message = event as web.MessageEvent;
          if (message.data.toString() == 'viewer_ready') {
            _sendDataToWeb();
          }
        }.toJS,
      );

      return _webIFrame!;
    });

    Future.microtask(() {
      if (mounted) setState(() => _isWebViewReady = true);
    });
  }

  void _sendDataToWeb() {
    if (_webIFrame == null || widget.projectData['model_data'] == null) return;
    final modelData = widget.projectData['model_data'];
    final data = json.encode({'type': 'render', 'data': modelData});
    _webIFrame!.contentWindow?.postMessage(data.toJS, '*'.toJS);
  }

  void _setupMobileView() {
    _mobileController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            setState(() => _isWebViewReady = true);
            _injectData();
          },
        ),
      )
      ..loadFlutterAsset(
        'assets/viewer/viewer.html${widget.isElevation ? "?view=elevation&hideToolbar=true" : ""}',
      );
  }

  void _injectData() {
    // For mobile WebView only — web uses URL-encoded data
    if (kIsWeb) return;
    final modelData = widget.projectData['model_data'];
    final dynamic dataToSend =
        (modelData != null && modelData is Map && modelData.isNotEmpty)
        ? modelData
        : _getDemoModel();
    final jsonData = json.encode(dataToSend);
    _mobileController.runJavaScript('window.renderProject($jsonData);');
    if (widget.isElevation) {
      Future.delayed(const Duration(milliseconds: 400), () {
        _mobileController.runJavaScript(
          "if(window.setView) setView('elevation');",
        );
      });
    }
  }

  /// Fallback demo model with 6 rooms so viewer is never empty
  Map<String, dynamic> _getDemoModel() {
    return {
      'project': {'name': 'Demo Home', 'width': 30, 'height': 40},
      'rooms': [
        {'name': 'Living Room', 'x': 0, 'y': 0, 'width': 15, 'height': 18},
        {'name': 'Master Bedroom', 'x': 15, 'y': 0, 'width': 15, 'height': 18},
        {'name': 'Kitchen', 'x': 0, 'y': 18, 'width': 10, 'height': 12},
        {'name': 'Dining', 'x': 10, 'y': 18, 'width': 10, 'height': 12},
        {'name': 'Bedroom 2', 'x': 20, 'y': 18, 'width': 10, 'height': 12},
        {'name': 'Bathroom', 'x': 0, 'y': 30, 'width': 10, 'height': 10},
        {'name': 'Toilet', 'x': 10, 'y': 30, 'width': 8, 'height': 10},
        {'name': 'Utility', 'x': 18, 'y': 30, 'width': 12, 'height': 10},
      ],
      'walls': [],
      'doors': [
        {'x': 7.5, 'y': 0, 'width': 3.5, 'angle': 0},
      ],
      'windows': [
        {'x': 3, 'y': 0, 'width': 3, 'dir': 'z'},
        {'x': 22, 'y': 0, 'width': 3, 'dir': 'z'},
      ],
      'furnitures': [
        {
          'type': 'sofa',
          'x': 7.5,
          'y': 9,
          'width': 8,
          'height': 3,
          'rotation': 0,
        },
        {
          'type': 'bed',
          'x': 22,
          'y': 9,
          'width': 6,
          'height': 7,
          'rotation': 0,
        },
      ],
    };
  }

  Future<void> _showVastuAnalysis() async {
    const accent = Color(0xFF00C896);
    const surface = Color(0xFF132237);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Color(0xFF0D1B2A),
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          border: Border(top: BorderSide(color: accent, width: 1.5)),
        ),
        child: FutureBuilder<Map<String, dynamic>>(
          future: ApiService().analyzeVastu(
            widget.projectData['id'].toString(),
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: accent),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  "Analysis failed: ${snapshot.error}",
                  style: const TextStyle(color: Colors.redAccent),
                ),
              );
            }

            final vastu =
                snapshot.data ?? widget.projectData['vastu_data'] ?? {};

            return Padding(
              padding: const EdgeInsets.fromLTRB(28, 12, 28, 28),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Icon(
                        Icons.compass_calibration_outlined,
                        color: accent,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        "Vastu Analysis",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: accent),
                        ),
                        child: Text(
                          "Score: ${vastu['score'] ?? 'N/A'}",
                          style: const TextStyle(
                            color: accent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      children: [
                        if (vastu['strengths'] != null)
                          _buildVastuTile(
                            "Design Strengths",
                            List<String>.from(vastu['strengths']),
                            accent,
                            Icons.check_circle_outline,
                          ),
                        if (vastu['violations'] != null) ...[
                          const SizedBox(height: 16),
                          _buildVastuTile(
                            "Compliance Issues",
                            List<String>.from(vastu['violations']),
                            Colors.redAccent,
                            Icons.warning_amber_rounded,
                          ),
                        ],
                        if (vastu['suggestions'] != null) ...[
                          const SizedBox(height: 16),
                          _buildVastuTile(
                            "Actionable Suggestions",
                            List<String>.from(vastu['suggestions']),
                            Colors.orangeAccent,
                            Icons.lightbulb_outline,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildVastuTile(
    String title,
    List<dynamic> items,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF132237),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...items
              .map(
                (item) => Padding(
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
                          item.toString(),
                          style: const TextStyle(
                            color: Color(0xFFE8F0F7),
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ],
      ),
    );
  }

  Future<void> _editRooms() async {
    final List<dynamic> rooms = List.from(
      widget.projectData['model_data']['rooms'],
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Edit Rooms",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: rooms.length,
                  itemBuilder: (context, index) {
                    final room = rooms[index];
                    return Card(
                      color: const Color(0xFF0F172A),
                      child: ListTile(
                        title: Text(room['name']),
                        subtitle: Text(
                          "${room['width'].toStringAsFixed(1)} ft x ${room['height'].toStringAsFixed(1)} ft",
                        ),
                        trailing: const Icon(Icons.edit, size: 20),
                        onTap: () async {
                          final newName = await _showRenameDialog(room['name']);
                          if (newName != null) {
                            setState(() {
                              room['name'] = newName;
                            });
                            _injectData();
                          }
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String?> _showRenameDialog(String currentName) async {
    final controller = TextEditingController(text: currentName);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Rename Room"),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final modelData = widget.projectData['model_data'] as Map<String, dynamic>?;
    final floors = modelData?['floors'] as Map<String, dynamic>?;
    int roomCount = 0;
    
    if (floors != null) {
      floors.forEach((key, value) {
        if (value is Map && value['rooms'] is List) {
          roomCount += (value['rooms'] as List).length;
        }
      });
    } else {
      final rooms = (modelData?['rooms'] as List<dynamic>?) ?? [];
      roomCount = rooms.length;
    }

    return Container(
      color: const Color(0xFF0D1B2A),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ────────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.view_in_ar_rounded,
                      color: Color(0xFF00C896),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      '3D Visualization',
                      style: TextStyle(
                        color: Color(0xFFE8F0F7),
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Text(
                      'Professional Isometric Rendering',
                      style: TextStyle(
                        color: Color(0xFF00C896),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (roomCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00C896).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFF00C896).withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          '— $roomCount room${roomCount == 1 ? '' : 's'} detected',
                          style: const TextStyle(
                            color: Color(0xFFE8F0F7),
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // ── 3D WebView ──────────────────────────────────────────────────────────
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  if (kIsWeb)
                    HtmlElementView(viewType: _viewId)
                  else
                    WebViewWidget(controller: _mobileController),
                  if (!_isWebViewReady)
                    const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF00C896),
                      ),
                    ),

                  // ── Vastu Floating Button ──────────────────────────────────
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
