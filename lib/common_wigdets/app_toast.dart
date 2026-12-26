import 'dart:async';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';

class AppToast {
  AppToast._();

  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;

  static void _dismissActive() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    try {
      _activeEntry?.remove();
    } catch (_) {}
    _activeEntry = null;
  }

  static void _show({
    required String message,
    required List<Color> gradient,
    required IconData icon,
  }) {
    final overlayContext = Get.overlayContext ?? Get.context;
    final overlayState = Get.key.currentState?.overlay ??
        (overlayContext != null
            ? Overlay.maybeOf(overlayContext, rootOverlay: true)
            : null);

    if (overlayState == null) {
      Fluttertoast.showToast(
        msg: message,
        toastLength: Toast.LENGTH_SHORT,
      );
      return;
    }

    _dismissActive();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) {
        final topPadding = MediaQuery.of(context).padding.top;
        return Positioned(
          top: topPadding + 10,
          left: 12,
          right: 12,
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: _dismissActive,
              onVerticalDragEnd: (_) => _dismissActive(),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        message,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    _activeEntry = entry;
    overlayState.insert(entry);
    _dismissTimer = Timer(const Duration(seconds: 3), () {
      if (identical(_activeEntry, entry)) {
        _dismissActive();
      }
    });
  }

  static void success(String message) {
    _show(
      message: message,
      icon: Icons.check,
      gradient: const [AppColors.primaryLight, AppColors.primary],
    );
  }

  /// 🔴 Premium Red
  static void error(String message) {
    _show(
      message: message,
      icon: Icons.close,
      gradient: const [Color(0xFFFF7A7A), Color(0xFFE63946)],
    );
  }

  /// ⚪ Premium Grey
  static void info(String message) {
    _show(
      message: message,
      icon: Icons.info_outline,
      gradient: const [Color(0xFF7A7A7A), Color(0xFF4F4F4F)],
    );
  }
}
