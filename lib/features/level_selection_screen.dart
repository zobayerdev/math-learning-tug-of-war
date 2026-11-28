// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'game_asset_helper.dart';
import 'tug_of_war_game_screen.dart';

class LevelSelectionScreen extends StatefulWidget {
  final bool isVsComputer;

  const LevelSelectionScreen({super.key, required this.isVsComputer});

  @override
  State<LevelSelectionScreen> createState() => _LevelSelectionScreenState();
}

class _LevelSelectionScreenState extends State<LevelSelectionScreen> {
  final Box _progressBox = Hive.box('gameProgress');
  bool _isHomePressed = false;
  bool _isInitialLoading = true;
  bool _isTransitionLoading = false;
  bool _didStartPreload = false;

  // মোড অনুযায়ী আলাদা কী (Human vs Human এবং Human vs Computer এর প্রগ্রেস আলাদা রাখতে)
  String get _unlockedKey =>
      widget.isVsComputer ? 'unlocked_ai' : 'unlocked_pvp';
  String get _starsPrefix => widget.isVsComputer ? 'stars_ai_' : 'stars_pvp_';

  @override
  void initState() {
    super.initState();
    _isInitialLoading = !GameAssetHelper.isGroupWarmed(
      GameAssetHelper.levelSelectionAssets,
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
      GameAssetHelper.levelSelectionAssets,
    );
    if (!mounted) return;
    if (_isInitialLoading) {
      setState(() => _isInitialLoading = false);
    }
  }

  Future<void> _openLevel(int level) async {
    if (_isTransitionLoading || _isInitialLoading) return;
    await GameAssetHelper.pushWithPreload(
      context: context,
      requiredAssets: GameAssetHelper.tugOfWarAssets,
      builder: (context) =>
          TugOfWarGameScreen(level: level, isVsComputer: widget.isVsComputer),
      onLoadingChanged: (bool loading) {
        if (mounted) {
          setState(() => _isTransitionLoading = loading);
        }
      },
    );
  }

  Future<void> _navigateBackToPlayMode() async {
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

  // লক করা লেভেলে ক্লিক করলে কার্টুন পপ-আপ ডায়ালগ দেখানো
  void _showLockedLevelPopup(int lockedLevel, int currentUnlockedLevel) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Locked Level',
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
                width: 330,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFEAB308), width: 4),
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
                    // উপরের লাল-কমলা তালা ব্যাজ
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
                        Icons.lock_rounded,
                        color: Colors.white,
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // টাইটেল
                    Text(
                      'Level $lockedLevel Locked!',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF991B1B),
                      ),
                    ),
                    const SizedBox(height: 6),

                    // নির্দেশনা মেসেজ
                    Text(
                      'Complete Level $currentUnlockedLevel first to unlock this stage!',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // বাটনসমূহ: OK এবং সরাসরি আনলকড লেভেল খেলার বাটন
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // OK বাটন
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
                              'OK',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                                color: Color(0xFF334155),
                              ),
                            ),
                          ),
                        ),

                        // সরাসরি বর্তমান আনলকড লেভেলে যাওয়ার বাটন
                        GestureDetector(
                          onTap: () {
                            Navigator.pop(context);
                            _openLevel(currentUnlockedLevel);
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
                                colors: [Color(0xFF4ADE80), Color(0xFF16A34A)],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFF15803D),
                                  offset: Offset(0, 3),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Text(
                              'Play Level $currentUnlockedLevel ▶',
                              style: const TextStyle(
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

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          _navigateBackToPlayMode();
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
                // ১. ফুল-স্ক্রিন ব্যাকগ্রাউন্ড ইমেজ
                Positioned.fill(
                  child: GameAssetImage(
                    assetPath: GameAssetHelper.levelBg,
                    fit: BoxFit.fill,
                    useRepaintBoundary: true,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: const Color(0xFF4CB5F9),
                        alignment: Alignment.center,
                        child: const Text(
                          'assets/images/lvl_bg.png not found!',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // ২. Hive বক্সের পরিবর্তন রিয়েল-টাইমে ডিটেক্ট করা
                SafeArea(
                  child: ValueListenableBuilder(
                    valueListenable: _progressBox.listenable(),
                    builder: (context, Box box, _) {
                      // ডিফল্ট ১ নম্বর লেভেল খোলা থাকবে (আপনি চাইলে ১ এর বদলে ২৫ দিতে পারেন)
                      int unlockedLevel = box.get(
                        _unlockedKey,
                        defaultValue: 1,
                      );

                      // সব লেভেলের মোট স্টার যোগ করা
                      int totalStars = 0;
                      for (int i = 1; i <= 100; i++) {
                        totalStars +=
                            (box.get('$_starsPrefix$i', defaultValue: 0)
                                as int);
                      }

                      return LayoutBuilder(
                        builder: (context, constraints) {
                          double screenW = constraints.maxWidth;
                          double screenH = constraints.maxHeight;
                          double homeSize = (screenH * 0.13).clamp(40.0, 56.0);

                          return Stack(
                            children: [
                              // বাম কোণায় গোল Home বাটন
                              Positioned(
                                top: screenH * 0.03,
                                left: screenW * 0.08,
                                child: GestureDetector(
                                  onTapDown: (_) =>
                                      setState(() => _isHomePressed = true),
                                  onTapUp: (_) {
                                    setState(() => _isHomePressed = false);
                                    _navigateBackToPlayMode();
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

                              // ডান কোণায় মোট স্টার কাউন্টার ব্যাজ
                              Positioned(
                                top: screenH * 0.035,
                                right: screenW * 0.045,
                                child: _buildStarScoreBadge(totalStars),
                              ),

                              // মাঝখানে ১ থেকে ১০০ লেভেল গ্রিড
                              Positioned(
                                top: screenH * 0.225,
                                bottom: screenH * 0.055,
                                left: screenW * 0.135,
                                right: screenW * 0.135,
                                child: GridView.builder(
                                  physics: const BouncingScrollPhysics(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 4,
                                  ),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 8,
                                        crossAxisSpacing: 10,
                                        mainAxisSpacing: 10,
                                        childAspectRatio: 1.15,
                                      ),
                                  itemCount: 100,
                                  itemBuilder: (context, index) {
                                    int level = index + 1;
                                    bool isLocked = level > unlockedLevel;
                                    int starsEarned = box.get(
                                      '$_starsPrefix$level',
                                      defaultValue: 0,
                                    );
                                    return _buildGlossyLevelCard(
                                      level,
                                      isLocked,
                                      starsEarned,
                                      unlockedLevel,
                                    );
                                  },
                                ),
                              ),
                            ],
                          );
                        },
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

  Widget _buildStarScoreBadge(int totalStars) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.centerLeft,
      children: [
        Container(
          margin: const EdgeInsets.only(left: 18),
          padding: const EdgeInsets.fromLTRB(26, 5, 22, 5),
          decoration: BoxDecoration(
            color: const Color(0xFF6D3B14),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFE082), width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                offset: Offset(0, 3),
                blurRadius: 3,
              ),
            ],
          ),
          child: Text(
            '$totalStars',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),
        const Icon(
          Icons.star_rounded,
          color: Color(0xFFFFCA28),
          size: 42,
          shadows: [
            Shadow(
              color: Color(0xFF8D5500),
              offset: Offset(0, 2),
              blurRadius: 2,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGlossyLevelCard(
    int level,
    bool isLocked,
    int starsEarned,
    int unlockedLevel,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          if (isLocked) {
            _showLockedLevelPopup(level, unlockedLevel);
          } else {
            _openLevel(level);
          }
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: isLocked
                    ? const Color(0xFF64748B)
                    : const Color(0xFF1B5E20),
                offset: const Offset(0, 3.5),
                blurRadius: 0,
              ),
            ],
          ),
          padding: const EdgeInsets.all(2.5),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13.5),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isLocked
                    ? [const Color(0xFFB0BEC5), const Color(0xFF8FA1B3)]
                    : [const Color(0xFF76E028), const Color(0xFF38A812)],
              ),
              border: Border.all(
                color: isLocked
                    ? const Color(0xFF78909C)
                    : const Color(0xFF2E7D32),
                width: 1.5,
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: 2,
                  left: 6,
                  right: 6,
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.32),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 55,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Text(
                                  '$level',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    foreground: Paint()
                                      ..style = PaintingStyle.stroke
                                      ..strokeWidth = 3.2
                                      ..color = isLocked
                                          ? const Color(0xFF475569)
                                          : const Color(0xFF14532D),
                                  ),
                                ),
                                Text(
                                  '$level',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 45,
                          child: isLocked
                              ? const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Icon(
                                    Icons.lock_rounded,
                                    color: Colors.white,
                                    size: 20,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black38,
                                        offset: Offset(0, 1.5),
                                      ),
                                    ],
                                  ),
                                )
                              : FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _buildMiniStar(filled: starsEarned >= 1),
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 2,
                                        ),
                                        child: _buildMiniStar(
                                          size: 15,
                                          filled: starsEarned >= 2,
                                        ),
                                      ),
                                      _buildMiniStar(filled: starsEarned >= 3),
                                    ],
                                  ),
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
      ),
    );
  }

  Widget _buildMiniStar({double size = 13, bool filled = false}) {
    return Icon(
      Icons.star_rounded,
      color: filled
          ? const Color(0xFFFFD54F)
          : const Color(0xFF14532D).withOpacity(0.75),
      size: size,
    );
  }
}
