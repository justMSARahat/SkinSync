
import 'package:flutter/material.dart';

import '../../../core/widgets/skinsync_bottom_nav.dart';

class AnalysisNavWrapper extends StatelessWidget {
  const AnalysisNavWrapper({
    super.key,
    required this.child,
    required this.screenId,
    this.showNavigation = true,
  });

  final Widget child;
  final int screenId;
  final bool showNavigation;

  @override
  Widget build(BuildContext context) {
    if (!showNavigation) {
      return child;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFE8D8C6),

      // Keep the existing analysis screen,
      // including its original AppBar and layout.
      body: child,

      // Original SkinSync bottom navigation.
      bottomNavigationBar: SkinSyncBottomNav(
        currentScreenId: screenId,
      ),
    );
  }
}
