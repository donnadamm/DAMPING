// From Uiverse.io by mymiamo - https://uiverse.io/mymiamo/yellow-rattlesnake-26
// MIT License, Copyright (c) mymiamo (Eray Durupınar)

import 'dart:ui';
import 'package:flutter/material.dart';

class DampingNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const DampingNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class DampingBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<DampingNavItem> items;

  const DampingBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });


  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        14,
        4,
        14,
        bottomPadding > 0 ? bottomPadding + 6 : 12,
      ),
      child: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0C356A).withValues(alpha: 0.16),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0xFF8CC2FF).withValues(alpha: 0.45),
                      width: 1.2,
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF0B84FE).withValues(alpha: 0.45),
                        const Color.fromARGB(255, 31, 101, 151)
                            .withValues(alpha: 0.40),
                      ],
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(items.length, (index) {
                      final item = items[index];
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: index == items.length - 1 ? 0 : 2,
                          ),
                          child: _GlassNavButton(
                            item: item,
                            isActive: index == currentIndex,
                            onTap: () => onTap(index),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassNavButton extends StatefulWidget {
  final DampingNavItem item;
  final bool isActive;
  final VoidCallback onTap;

  const _GlassNavButton({
    required this.item,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_GlassNavButton> createState() => _GlassNavButtonState();
}

class _GlassNavButtonState extends State<_GlassNavButton> {
  static const Color _primaryBlue = Color(0xFF246BCE);
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isActive;

    final Color bgColor;
    if (active) {
      bgColor = const Color(0xFFEDEDED).withValues(alpha: 0.92);
    } else if (_isHovered || _isPressed) {
      bgColor = Colors.white.withValues(alpha: 0.24);
    } else {
      bgColor = Colors.transparent;
    }

    final Color contentColor = active
        ? _primaryBlue
        : (_isHovered ? Colors.white : Colors.white.withValues(alpha: 0.90));

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) {
          setState(() => _isPressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedScale(
          scale: _isPressed ? 0.95 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(999),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.35),
                        blurRadius: 8,
                        offset: const Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  active ? widget.item.activeIcon : widget.item.icon,
                  size: 20,
                  color: contentColor,
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    widget.item.label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      height: 1.0,
                      color: contentColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
