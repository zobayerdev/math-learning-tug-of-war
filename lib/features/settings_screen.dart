import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'game_asset_helper.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final Box _progressBox = Hive.box('gameProgress');
  bool _isHomePressed = false;
  bool _isInitialLoading = true;
  bool _isTransitionLoading = false;
  bool _didStartPreload = false;

  @override
  void initState() {
    super.initState();
    _isInitialLoading = !GameAssetHelper.isGroupWarmed(
      GameAssetHelper.infoScreenAssets,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didStartPreload) return;
    _didStartPreload = true;
    _ensureOwnAssets();
  }

  Future<void> _ensureOwnAssets() async {
    await GameAssetHelper.precacheAssets(
      context,
      GameAssetHelper.infoScreenAssets,
    );
    if (!mounted) return;
    if (_isInitialLoading) {
      setState(() => _isInitialLoading = false);
    }
  }

  Future<void> _navigateBackToMenu() async {
    if (_isTransitionLoading) return;
    await GameAssetHelper.popWithPreload(
      context: context,
      previousAssets: GameAssetHelper.playModeAssets,
      onLoadingChanged: (bool loading) {
        if (mounted) {
          setState(() => _isTransitionLoading = loading);
        }
      },
    );
  }

  // Hive থেকে মিউজিক অন/অফ স্ট্যাটাস পড়া ও সেভ করা
  bool get _isMusicEnabled =>
      _progressBox.get('music_enabled', defaultValue: true);

  Future<void> _toggleMusic(bool value) async {
    await _progressBox.put('music_enabled', value);
    setState(() {});
  }

  // সব লেভেল ও স্টার রিসেট করার কনফার্মেশন ডায়ালগ
  void _showResetConfirmationDialog() {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Reset Progress',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, anim1, anim2) => const SizedBox.shrink(),
      transitionBuilder: (context, anim1, anim2, child) {
        return Transform.scale(
          scale: Curves.easeOutBack.transform(anim1.value),
          child: Opacity(
            opacity: anim1.value,
            child: GameFontScope(
              child: Dialog(
                backgroundColor: Colors.transparent,
              child: Container(
                width: 340,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFEF4444), width: 4),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black38,
                      offset: Offset(0, 6),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ওয়ার্নিং আইকন
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFF87171), Color(0xFFDC2626)],
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF991B1B),
                            offset: Offset(0, 3),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 10),

                    const Text(
                      'Reset All Progress?',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF991B1B),
                      ),
                    ),
                    const SizedBox(height: 6),

                    const Text(
                      'All unlocked levels and earned stars will be deleted. You will start again from Level 1!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // বাটনসমূহ: Cancel এবং Yes, Reset
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Cancel বাটন
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFF94A3B8),
                                  offset: Offset(0, 3),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                                color: Color(0xFF334155),
                              ),
                            ),
                          ),
                        ),

                        // Yes, Reset বাটন
                        GestureDetector(
                          onTap: () async {
                            await _performReset();
                            if (!mounted) return;
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Progress reset! Starting fresh from Level 1.',
                                ),
                                duration: Duration(milliseconds: 1400),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFFF87171), Color(0xFFDC2626)],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFF991B1B),
                                  offset: Offset(0, 3),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: const Text(
                              'Yes, Reset',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            ),
          ),
        );
      },
    );
  }

  // Hive থেকে লেভেল ও স্টারের সব ডেটা মুছে ১ নম্বর লেভেল সেট করা (মিউজিক সেটিং ঠিক রেখে)
  Future<void> _performReset() async {
    bool keepMusicSetting = _isMusicEnabled;
    await _progressBox.clear();
    await _progressBox.put('music_enabled', keepMusicSetting);
    await _progressBox.put('unlocked_pvp', 1);
    await _progressBox.put('unlocked_ai', 1);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          _navigateBackToMenu();
        }
      },
      child: GameFontScope(
        child: Scaffold(
          body: Stack(
            children: [
              AnimatedOpacity(
                opacity: _isInitialLoading ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                child: Stack(
                  children: [
                    // ১. ব্যাকগ্রাউন্ড ইমেজ (assets/images/nbg.png)
                    Positioned.fill(
                      child: GameAssetImage(
                        assetPath: GameAssetHelper.nbg,
                        fit: BoxFit.fill,
                        useRepaintBoundary: true,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: const Color(0xFF4FB6F9),
                            alignment: Alignment.center,
                            child: const Text(
                              'assets/images/nbg.png not found!',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // ২. মেইন রেসপন্সিভ সেটিংস UI
                    SafeArea(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          double screenW = constraints.maxWidth;
                          double screenH = constraints.maxHeight;
                          double homeSize = (screenH * 0.13).clamp(40.0, 56.0);
                          double panelWidth = (screenW * 0.56).clamp(
                            320.0,
                            480.0,
                          );

                          return Stack(
                            children: [
                              // উপরের বাম কোণায় গোল Home বাটন
                              Positioned(
                                top: screenH * 0.035,
                                left: screenW * 0.035,
                                child: GestureDetector(
                                  onTapDown: (_) =>
                                      setState(() => _isHomePressed = true),
                                  onTapUp: (_) {
                                    setState(() => _isHomePressed = false);
                                    _navigateBackToMenu();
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
                                            offset: Offset(0, 3),
                                            blurRadius: 4,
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

                              // মাঝখানের কার্টুন সেটিংস কার্ড
                              Center(
                                child: Container(
                                  width: panelWidth,
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    16,
                                    20,
                                    18,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFBEB),
                                    borderRadius: BorderRadius.circular(28),
                                    border: Border.all(
                                      color: const Color(0xFF9A5814),
                                      width: 4,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black38,
                                        offset: Offset(0, 7),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // কাঠের বোর্ড হেডার: Sound & Game Settings
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 22,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Color(0xFFF6D28B),
                                              Color(0xFFE3A84B),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFF78350F),
                                            width: 2.5,
                                          ),
                                        ),
                                        child: const FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            'Sound & Game Settings',
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w900,
                                              color: Color(0xFF451A03),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 16),

                                      // অপশন ১: Background Music (On/Off)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFBAE6FD),
                                            width: 2.5,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: _isMusicEnabled
                                                    ? const Color(0xFF22C55E)
                                                    : const Color(0xFF94A3B8),
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                _isMusicEnabled
                                                    ? Icons.music_note_rounded
                                                    : Icons.music_off_rounded,
                                                color: Colors.white,
                                                size: 22,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            const Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Background Music',
                                                    style: TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      color: Color(0xFF1E293B),
                                                    ),
                                                  ),
                                                  Text(
                                                    'Turn game music On or Off',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: Color(0xFF64748B),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Transform.scale(
                                              scale: 1.1,
                                              child: Switch(
                                                value: _isMusicEnabled,
                                                activeColor: Colors.white,
                                                activeTrackColor: const Color(
                                                  0xFF22C55E,
                                                ),
                                                inactiveThumbColor:
                                                    Colors.white,
                                                inactiveTrackColor: const Color(
                                                  0xFFCBD5E1,
                                                ),
                                                onChanged: _toggleMusic,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 14),

                                      // অপশন ২: Reset Progress বাটন
                                      GestureDetector(
                                        onTap: _showResetConfirmationDialog,
                                        child: Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 11,
                                          ),
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Color(0xFFF87171),
                                                Color(0xFFDC2626),
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              18,
                                            ),
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2,
                                            ),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: Color(0xFF991B1B),
                                                offset: Offset(0, 3.5),
                                                blurRadius: 0,
                                              ),
                                            ],
                                          ),
                                          child: const Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.restart_alt_rounded,
                                                color: Colors.white,
                                                size: 22,
                                              ),
                                              SizedBox(width: 8),
                                              Text(
                                                'Reset Progress (Level 1)',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w900,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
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
      ),
    );
  }
}
