// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:math_learning/features/privacy_policy_screen.dart';
import 'package:math_learning/features/terms_about_screen.dart';

import 'game_asset_helper.dart';
import 'level_selection_screen.dart';
import 'settings_screen.dart';

class PlayModeScreen extends StatefulWidget {
  const PlayModeScreen({super.key});

  @override
  State<PlayModeScreen> createState() => _PlayModeScreenState();
}

class _PlayModeScreenState extends State<PlayModeScreen> {
  bool _isHumanPressed = false;
  bool _isComputerPressed = false;
  bool _isHomePressed = false;
  bool _isInitialLoading = true;
  bool _isTransitionLoading = false;
  bool _didStartPreload = false;

  @override
  void initState() {
    super.initState();
    _isInitialLoading = !GameAssetHelper.isGroupWarmed(
      GameAssetHelper.playModeAssets,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didStartPreload) return;
    _didStartPreload = true;
    _preloadOwnAssets();
  }

  Future<void> _preloadOwnAssets() async {
    await GameAssetHelper.precacheAssets(
      context,
      GameAssetHelper.playModeAssets,
    );
    if (!mounted) return;
    if (_isInitialLoading) {
      setState(() => _isInitialLoading = false);
    }
  }

  void _setTransitionLoading(bool loading) {
    if (mounted) {
      setState(() => _isTransitionLoading = loading);
    }
  }

  Future<void> _navigateToLevelScreen({required bool isVsComputer}) async {
    if (_isTransitionLoading || _isInitialLoading) return;
    await GameAssetHelper.pushWithPreload(
      context: context,
      requiredAssets: GameAssetHelper.levelSelectionAssets,
      builder: (context) => LevelSelectionScreen(isVsComputer: isVsComputer),
      onLoadingChanged: _setTransitionLoading,
    );
  }

  Future<void> _navigateToSettings() async {
    if (_isTransitionLoading || _isInitialLoading) return;
    await GameAssetHelper.pushWithPreload(
      context: context,
      requiredAssets: GameAssetHelper.infoScreenAssets,
      builder: (context) => const SettingsScreen(),
      onLoadingChanged: _setTransitionLoading,
    );
  }

  Future<void> _navigateToPrivacy() async {
    if (_isTransitionLoading || _isInitialLoading) return;
    await GameAssetHelper.pushWithPreload(
      context: context,
      requiredAssets: GameAssetHelper.infoScreenAssets,
      builder: (context) => const PrivacyPolicyScreen(),
      onLoadingChanged: _setTransitionLoading,
    );
  }

  Future<void> _navigateToAboutGame() async {
    if (_isTransitionLoading || _isInitialLoading) return;
    await GameAssetHelper.pushWithPreload(
      context: context,
      requiredAssets: GameAssetHelper.infoScreenAssets,
      builder: (context) => const TermsAboutScreen(),
      onLoadingChanged: _setTransitionLoading,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GameFontScope(
      child: Scaffold(
        body: Stack(
          children: [
            AnimatedOpacity(
              opacity: _isInitialLoading ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: Stack(
                children: [
                  // ১. ফুল-স্ক্রিন কার্টুন ব্যাকগ্রাউন্ড
                  Positioned.fill(
                    child: GameAssetImage(
                      assetPath: GameAssetHelper.playModeBg,
                      fit: BoxFit.fill,
                      useRepaintBoundary: true,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: const Color(0xFF4CB5F9),
                          alignment: Alignment.center,
                          child: const Text(
                            'assets/images/play_mode_bg.png not found!',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // ২. রেসপন্সিভ UI এলিমেন্টস
                  SafeArea(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        double screenW = constraints.maxWidth;
                        double screenH = constraints.maxHeight;

                        double cardWidth = (screenW * 0.29).clamp(175.0, 310.0);
                        double cardHeight = (screenH * 0.44).clamp(
                          130.0,
                          240.0,
                        );
                        double homeSize = (screenH * 0.13).clamp(40.0, 56.0);
                        double bottomIconSize = (screenH * 0.125).clamp(
                          38.0,
                          52.0,
                        );

                        return Stack(
                          children: [
                            // উপরের বাম কোণায় গোল Home / Exit বাটন
                            Positioned(
                              top: screenH * 0.035,
                              left: screenW * 0.035,
                              child: GestureDetector(
                                onTapDown: (_) =>
                                    setState(() => _isHomePressed = true),
                                onTapUp: (_) {
                                  setState(() => _isHomePressed = false);
                                  SystemNavigator.pop();
                                },
                                onTapCancel: () =>
                                    setState(() => _isHomePressed = false),
                                child: AnimatedScale(
                                  scale: _isHomePressed ? 0.90 : 1.0,
                                  duration: const Duration(milliseconds: 100),
                                  child: Container(
                                    width: homeSize,
                                    height: homeSize,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black26,
                                          offset: Offset(0, 4),
                                          blurRadius: 5,
                                        ),
                                      ],
                                    ),
                                    child: ClipOval(
                                      child: GameAssetImage(
                                        assetPath: GameAssetHelper.homeIcon,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            const CircleAvatar(
                                              backgroundColor: Color(
                                                0xFF1565C0,
                                              ),
                                              child: Icon(
                                                Icons.home_rounded,
                                                color: Colors.white,
                                              ),
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // মাঝখানের দুটি মোড কার্ড (Human vs Human & Human vs Computer)
                            Positioned(
                              top: screenH * 0.33,
                              bottom: screenH * 0.18,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _buildModeCard(
                                      imagePath: GameAssetHelper.playHuman,
                                      width: cardWidth,
                                      height: cardHeight,
                                      isPressed: _isHumanPressed,
                                      onTapDown: () => setState(
                                        () => _isHumanPressed = true,
                                      ),
                                      onTapUp: () {
                                        setState(() => _isHumanPressed = false);
                                        _navigateToLevelScreen(
                                          isVsComputer: false,
                                        );
                                      },
                                      onTapCancel: () => setState(
                                        () => _isHumanPressed = false,
                                      ),
                                    ),
                                    SizedBox(width: screenW * 0.05),
                                    _buildModeCard(
                                      imagePath: GameAssetHelper.playComputer,
                                      width: cardWidth,
                                      height: cardHeight,
                                      isPressed: _isComputerPressed,
                                      onTapDown: () => setState(
                                        () => _isComputerPressed = true,
                                      ),
                                      onTapUp: () {
                                        setState(
                                          () => _isComputerPressed = false,
                                        );
                                        _navigateToLevelScreen(
                                          isVsComputer: true,
                                        );
                                      },
                                      onTapCancel: () => setState(
                                        () => _isComputerPressed = false,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // একদম নিচে মাঝখানে ৩টি গোল বাটন (Settings, Privacy Policy, Terms & Conditions)
                            Positioned(
                              bottom: screenH * 0.025,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.22),
                                    borderRadius: BorderRadius.circular(32),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.55),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // ১. Settings Screen (Sound On/Off & Reset Progress)
                                      _buildCircleActionButton(
                                        assetPath: GameAssetHelper.settingsIcon,
                                        fallbackIcon: Icons.settings_rounded,
                                        size: bottomIconSize,
                                        onTap: _navigateToSettings,
                                      ),
                                      const SizedBox(width: 14),

                                      // ২. Privacy Policy Popup
                                      _buildCircleActionButton(
                                        assetPath: GameAssetHelper.privacyIcon,
                                        fallbackIcon: Icons.lock_rounded,
                                        size: bottomIconSize,
                                        onTap: _navigateToPrivacy,
                                      ),
                                      const SizedBox(width: 14),

                                      // ৩. Terms & Conditions Popup
                                      _buildCircleActionButton(
                                        assetPath: GameAssetHelper.termsIcon,
                                        fallbackIcon: Icons.person_rounded,
                                        size: bottomIconSize,
                                        onTap: _navigateToAboutGame,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            if (_isInitialLoading)
              const Positioned.fill(
                child: GameLoadingOverlay(opaqueBackdrop: true),
              )
            else if (_isTransitionLoading)
              const Positioned.fill(child: GameLoadingOverlay()),
          ],
        ),
      ),
    );
  }

  // নিচের গোল আইকন বাটন উইজেট (ClipOval দিয়ে কালো ব্যাকগ্রাউন্ড রিমুভ করা)
  Widget _buildCircleActionButton({
    required String assetPath,
    required IconData fallbackIcon,
    required double size,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black38,
              offset: Offset(0, 3),
              blurRadius: 4,
            ),
          ],
        ),
        child: ClipOval(
          child: GameAssetImage(
            assetPath: assetPath,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => CircleAvatar(
              backgroundColor: const Color(0xFF0284C7),
              child: Icon(fallbackIcon, color: Colors.white, size: size * 0.55),
            ),
          ),
        ),
      ),
    );
  }

  // মোড সিলেকশন কার্ড উইজেট
  Widget _buildModeCard({
    required String imagePath,
    required double width,
    required double height,
    required bool isPressed,
    required VoidCallback onTapDown,
    required VoidCallback onTapUp,
    required VoidCallback onTapCancel,
  }) {
    return GestureDetector(
      onTapDown: (_) => onTapDown(),
      onTapUp: (_) => onTapUp(),
      onTapCancel: onTapCancel,
      child: AnimatedScale(
        scale: isPressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutBack,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Colors.black38,
                offset: Offset(0, 6),
                blurRadius: 8,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: GameAssetImage(
              assetPath: imagePath,
              fit: BoxFit.fill,
              errorBuilder: (_, _, _) => Container(
                color: Colors.amber,
                alignment: Alignment.center,
                child: Text(imagePath),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
