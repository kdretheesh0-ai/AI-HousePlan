import 'dart:convert';
import 'dart:js_interop';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:ui_web' as ui_web;
import 'package:web/web.dart' as web;

const _bg = Color(0xFF0D1B2A);
const _accent = Color(0xFF00C896);
const _textPri = Color(0xFFE8F0F7);
const _textSec = Color(0xFF7A93AD);

class ElevationScreen extends StatefulWidget {
  final Map<String, dynamic> projectData;
  const ElevationScreen({super.key, required this.projectData});

  @override
  State<ElevationScreen> createState() => _ElevationScreenState();
}

class _ElevationScreenState extends State<ElevationScreen> {
  late final WebViewController _mobileController;
  final String _viewId =
      'elevation-iframe-${DateTime.now().millisecondsSinceEpoch}';
  web.HTMLIFrameElement? _webIFrame;
  bool _isReady = false;
  int _selectedDesignIndex = 0;

  // ─── Premium Design Gallery ────────────────────────────────────────────────
  final List<Map<String, String>> _designs = [
    {
      'title': 'Modern Cubist',
      'image': 'modern_box_elevation_design_1777547723799.png',
      'desc':
          'Clean geometric volumes with glass-to-glass corners and minimalist balconies.',
    },
    {
      'title': 'Minimalist White',
      'image':
          'modern_box_elevation_design_1777547723799.png', // Fallback to same for demo
      'desc':
          'Monochromatic white palette with vertical louvers and integrated lighting.',
    },
  ];

  @override
  void initState() {
    super.initState();
    if (kIsWeb)
      _setupWeb();
    else
      _setupMobile();
  }

  void _setupWeb() {
    const url = 'assets/viewer/viewer.html?view=elevation&hideToolbar=true';
    ui_web.platformViewRegistry.registerViewFactory(_viewId, (int viewId) {
      _webIFrame = web.HTMLIFrameElement()
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.border = 'none'
        ..src = url;
      web.window.addEventListener(
        'message',
        (web.Event event) {
          final msg = event as web.MessageEvent;
          if (msg.data.toString() == 'viewer_ready') _sendData();
        }.toJS,
      );
      return _webIFrame!;
    });
    Future.microtask(() {
      if (mounted) setState(() => _isReady = true);
    });
  }

  void _sendData() {
    if (_webIFrame == null) return;
    final modelData = widget.projectData['model_data'];
    if (modelData == null) return;
    final data = json.encode({'type': 'render', 'data': modelData});
    _webIFrame!.contentWindow?.postMessage(data.toJS, '*'.toJS);
  }

  void _setupMobile() {
    _mobileController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            setState(() => _isReady = true);
            _injectMobile();
          },
        ),
      )
      ..loadFlutterAsset(
        'assets/viewer/viewer.html?view=elevation&hideToolbar=true',
      );
  }

  void _injectMobile() {
    final modelData = widget.projectData['model_data'];
    if (modelData == null) return;
    final jsonData = json.encode(modelData);
    _mobileController.runJavaScript('window.renderProject($jsonData);');
    Future.delayed(
      const Duration(milliseconds: 400),
      () => _mobileController.runJavaScript(
        "if(window.setView) setView('elevation');",
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _bg,
      child: Stack(
        children: [
          // ─── FULL SCREEN ELEVATION DESIGN ──────────────────────────────────
          Positioned.fill(
            child: _selectedDesignIndex == 0
                ? Image.asset(
                    'assets/viewer/modern_box_elevation_design_1777547723799.png',
                    fit: BoxFit.cover,
                  )
                : (kIsWeb
                      ? HtmlElementView(viewType: _viewId)
                      : WebViewWidget(controller: _mobileController)),
          ),

          // ─── MINIMALIST OVERLAY ───────────────────────────────────────────
          Positioned(
            top: 40,
            left: 28,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ELEVATION DESIGN',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    shadows: [Shadow(blurRadius: 10, color: Colors.black54)],
                  ),
                ),
                Container(
                  height: 2,
                  width: 40,
                  color: _accent,
                  margin: const EdgeInsets.only(top: 8),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 400.ms),

          // ─── TOGGLE BUTTON (HIDDEN IF ONLY ONE DESIGN) ────────────────────
          Positioned(
            bottom: 32,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildModeBtn('PREMIUM RENDER', 0),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
            ),
          ).animate().fadeIn(delay: 800.ms),
        ],
      ),
    );
  }

  Widget _buildModeBtn(String label, int index) {
    bool isSel = _selectedDesignIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedDesignIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSel ? _accent : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSel ? Colors.white : Colors.white60,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
