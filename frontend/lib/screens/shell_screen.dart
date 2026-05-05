import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'upload_screen.dart';
import 'viewer_screen.dart';
import 'vastu_screen.dart';
import 'estimation_screen.dart';
import 'blueprint_estimation_screen.dart';
import 'structural_screen.dart';
import 'elevation_screen.dart';
import 'download_screen.dart';

// ─── Nav Item Model ───────────────────────────────────────────────────────────
class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem(this.icon, this.label);
}

const _navItems = [
  _NavItem(Icons.home_outlined, 'Home Map'),
  _NavItem(Icons.view_in_ar_rounded, '3D View'),
  _NavItem(Icons.self_improvement_outlined, 'Vastu Report'),
  _NavItem(Icons.calculate_outlined, 'Classic Estimation'),
  _NavItem(Icons.foundation_outlined, 'Structural Report'),
  _NavItem(Icons.architecture_outlined, 'Elevation'),
  _NavItem(Icons.download_outlined, 'Download Report'),
];

// ─── Color Palette ─────────────────────────────────────────────────────────────
const _sidebar     = Color(0xFF0D1B2A);   // very dark navy
const _sidebarCard = Color(0xFF132237);   // slightly lighter panel
const _accent      = Color(0xFF00C896);   // bright teal-green
const _accentDim   = Color(0x2200C896);   // transparent accent for bg
const _textPri     = Color(0xFFE8F0F7);
const _textSec     = Color(0xFF7A93AD);
const _divider     = Color(0xFF1E3248);

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _selectedIndex = 0;
  Map<String, dynamic>? _projectData;   // set when a project is loaded

  void _onProjectLoaded(Map<String, dynamic> project) {
    setState(() {
      _projectData = project;
      _selectedIndex = 1;               // jump straight to 3D View
    });
  }

  Widget _buildBody(int index) {
    switch (index) {
      case 0:
        return UploadScreen(onProjectLoaded: _onProjectLoaded);
      case 1:
        return _projectData != null
            ? ViewerScreen(
                projectData: _projectData!,
                onNavigateToVastu: () => setState(() => _selectedIndex = 2),
              )
            : _EmptyState(
                icon: Icons.view_in_ar_rounded,
                title: '3D View',
                subtitle: 'Upload a floor plan on the Home Map screen\nto generate your 3D model.',
                accentColor: _accent,
              );
      case 2:
        return _projectData != null
            ? VastuScreen(projectData: _projectData!)
            : _EmptyState(
                icon: Icons.self_improvement_outlined,
                title: 'Vastu Report',
                subtitle: 'Generate a project first to view\nyour Vastu analysis.',
                accentColor: _accent,
              );
      case 3:
        return _projectData != null
            ? BlueprintEstimationScreen(projectData: _projectData!)
            : _EmptyState(
                icon: Icons.calculate_outlined,
                title: 'Estimation',
                subtitle: 'Generate a project first to view\nyour cost estimate.',
                accentColor: _accent,
              );
      case 4:
        return _projectData != null
            ? StructuralScreen(projectData: _projectData!)
            : _EmptyState(
                icon: Icons.foundation_outlined,
                title: 'Structural Report',
                subtitle: 'Generate a project first to view\nthe structural analysis.',
                accentColor: _accent,
              );
      case 5:
        return _projectData != null
            ? ElevationScreen(projectData: _projectData!)
            : _EmptyState(
                icon: Icons.architecture_outlined,
                title: 'Elevation',
                subtitle: 'Generate a project first to view\nthe elevation design.',
                accentColor: _accent,
              );
      case 6:
        return _projectData != null
            ? DownloadScreen(projectData: _projectData!)
            : _EmptyState(
                icon: Icons.download_outlined,
                title: 'Download Report',
                subtitle: 'Generate a project first to\ndownload your full report.',
                accentColor: _accent,
              );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    // On narrow screens (mobile) use bottom sheet drawer instead of side rail
    final isWide = screenWidth >= 700;

    if (isWide) {
      return Scaffold(
        backgroundColor: _sidebar,
        body: Row(
          children: [
            PointerInterceptor(
              child: _Sidebar(
                selectedIndex: _selectedIndex,
                onTap: (i) => setState(() => _selectedIndex = i),
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: child,
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(_selectedIndex),
                    child: _buildBody(_selectedIndex),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // ── Mobile Layout ────────────────────────────────────────────────────────
    return Scaffold(
      backgroundColor: const Color(0xFF0D1B2A),
      drawer: PointerInterceptor(
        child: Drawer(
          backgroundColor: _sidebar,
          child: _Sidebar(
            selectedIndex: _selectedIndex,
            onTap: (i) {
              Navigator.pop(context);
              // Delay slightly to ensure drawer closes smoothly before IFrame swap
              Future.delayed(const Duration(milliseconds: 100), () {
                if (mounted) setState(() => _selectedIndex = i);
              });
            },
          ),
        ),
      ),
      appBar: _MobileAppBar(
        selectedIndex: _selectedIndex,
      ),
      body: _buildBody(_selectedIndex),
    );
  }
}

// ─── Desktop Sidebar ──────────────────────────────────────────────────────────
class _Sidebar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const _Sidebar({required this.selectedIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      color: _sidebar,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Logo ───────────────────────────────────────────────────────────
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.home_work_rounded,
                    color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              const Text(
                'PlanX',
                style: TextStyle(
                  color: _textPri,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ).animate().fadeIn(duration: 350.ms),

          const SizedBox(height: 36),

          // ── Nav Items ──────────────────────────────────────────────────────
          ...List.generate(_navItems.length, (i) {
            final item = _navItems[i];
            final isActive = i == selectedIndex;
            return _SidebarItem(
              icon: item.icon,
              label: item.label,
              isActive: isActive,
              onTap: () => onTap(i),
              delay: i * 40,
            );
          }),

          const Spacer(),

          // ── Bottom divider + version ───────────────────────────────────────
          Divider(color: _divider, thickness: 1),
          const SizedBox(height: 10),
          const Text(
            'PlanX v1.0',
            style: TextStyle(color: _textSec, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final int delay;

  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: isActive ? _accentDim : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: isActive
                ? Border.all(color: _accent.withOpacity(0.35), width: 1)
                : null,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: isActive ? _accent : _textSec,
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight:
                      isActive ? FontWeight.w600 : FontWeight.w400,
                  color: isActive ? _accent : _textSec,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay)).slideX(begin: -0.04, end: 0);
  }
}

// ─── Mobile App Bar ────────────────────────────────────────────────────────────
class _MobileAppBar extends StatelessWidget implements PreferredSizeWidget {
  final int selectedIndex;

  const _MobileAppBar({required this.selectedIndex});

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: _sidebar,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.menu_rounded, color: _textSec),
        onPressed: () => Scaffold.of(context).openDrawer(),
      ),
      title: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: _accent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(Icons.home_work_rounded,
                color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          const Text(
            'PlanX',
            style: TextStyle(
              color: _textPri,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '· ${_navItems[selectedIndex].label}',
            style: const TextStyle(
              color: _textSec,
              fontSize: 13,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}


// ─── Empty State Widget ───────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0D1B2A),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: accentColor, size: 42),
            ),
            const SizedBox(height: 22),
            Text(
              title,
              style: const TextStyle(
                color: _textPri,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _textSec,
                fontSize: 14,
                height: 1.6,
              ),
            ),
          ],
        ).animate().fadeIn(duration: 400.ms).scale(
              begin: const Offset(0.95, 0.95),
              end: const Offset(1, 1),
            ),
      ),
    );
  }
}
