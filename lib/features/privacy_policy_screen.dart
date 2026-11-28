import 'package:flutter/material.dart';

import 'game_asset_helper.dart';

class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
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

                    // ২. মেইন রেসপন্সিভ Privacy Policy UI
                    SafeArea(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          double screenW = constraints.maxWidth;
                          double screenH = constraints.maxHeight;
                          double homeSize = (screenH * 0.13).clamp(40.0, 56.0);
                          double cardWidth = (screenW * 0.72).clamp(
                            360.0,
                            680.0,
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

                              // মাঝখানের স্ক্রলযোগ্য কার্টুন Privacy Policy কার্ড
                              Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: screenH * 0.04,
                                  ),
                                  child: Container(
                                    width: cardWidth,
                                    padding: const EdgeInsets.fromLTRB(
                                      18,
                                      14,
                                      18,
                                      14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFFBEB),
                                      borderRadius: BorderRadius.circular(28),
                                      border: Border.all(
                                        color: const Color(0xFF0284C7),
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
                                      children: [
                                        // হেডার ব্যাজ (তালা আইকন + টাইটেল)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 20,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Color(0xFF38BDF8),
                                                Color(0xFF0284C7),
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2,
                                            ),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: Color(0xFF0369A1),
                                                offset: Offset(0, 3),
                                                blurRadius: 0,
                                              ),
                                            ],
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.lock_rounded,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                              SizedBox(width: 8),
                                              Text(
                                                'Privacy Policy',
                                                style: TextStyle(
                                                  fontSize: 19,
                                                  fontWeight: FontWeight.w900,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 10),

                                        // স্ক্রলযোগ্য পলিসি কনটেন্ট বক্স
                                        Expanded(
                                          child: Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                              border: Border.all(
                                                color: const Color(0xFFBAE6FD),
                                                width: 2,
                                              ),
                                            ),
                                            child: Scrollbar(
                                              thumbVisibility: true,
                                              radius: const Radius.circular(8),
                                              child: SingleChildScrollView(
                                                physics:
                                                    const BouncingScrollPhysics(),
                                                padding: const EdgeInsets.only(
                                                  right: 8,
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    _buildPolicySection(
                                                      icon: Icons
                                                          .child_care_rounded,
                                                      iconColor: const Color(
                                                        0xFF16A34A,
                                                      ),
                                                      title:
                                                          '1. Safe for Kids & Families',
                                                      description:
                                                          'Tug of War: Mathematics is designed specifically for children, students, and families to practice math in a fun and safe environment. We strictly follow Google Play\'s Families Policy guidelines.',
                                                    ),
                                                    const SizedBox(height: 10),
                                                    _buildPolicySection(
                                                      icon: Icons
                                                          .verified_user_rounded,
                                                      iconColor: const Color(
                                                        0xFF0284C7,
                                                      ),
                                                      title:
                                                          '2. No Personal Data Collection',
                                                      description:
                                                          'We do not collect, store, transmit, or share any personal information such as names, email addresses, phone numbers, photos, contacts, or precise location data.',
                                                    ),
                                                    const SizedBox(height: 10),
                                                    _buildPolicySection(
                                                      icon: Icons
                                                          .sd_storage_rounded,
                                                      iconColor: const Color(
                                                        0xFFD97706,
                                                      ),
                                                      title:
                                                          '3. Offline Local Storage Only',
                                                      description:
                                                          'All game progress—including unlocked levels (1–100), earned stars, and background music preferences—is saved strictly on your device\'s local storage. You can clear or reset this data anytime from the Settings screen.',
                                                    ),
                                                    const SizedBox(height: 10),
                                                    _buildPolicySection(
                                                      icon:
                                                          Icons.shield_rounded,
                                                      iconColor: const Color(
                                                        0xFF7C3AED,
                                                      ),
                                                      title:
                                                          '4. No Account or Social Login',
                                                      description:
                                                          'Players can enjoy the entire game without creating an account, signing in, or sharing any data with external servers.',
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),

                                        // নিচের অ্যাকশন বাটন: Back / I Understand
                                        GestureDetector(
                                          onTap: _navigateBackToMenu,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 30,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: [
                                                  Color(0xFF4ADE80),
                                                  Color(0xFF16A34A),
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: Border.all(
                                                color: Colors.white,
                                                width: 2,
                                              ),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Color(0xFF15803D),
                                                  offset: Offset(0, 3),
                                                  blurRadius: 0,
                                                ),
                                              ],
                                            ),
                                            child: const Text(
                                              'I Understand',
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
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
      ),
    );
  }

  Widget _buildPolicySection({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
