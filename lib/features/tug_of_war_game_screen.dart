// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'game_asset_helper.dart';

class TugOfWarGameScreen extends StatefulWidget {
  final int level;
  final bool isVsComputer;

  const TugOfWarGameScreen({
    super.key,
    required this.level,
    required this.isVsComputer,
  });

  @override
  State<TugOfWarGameScreen> createState() => _TugOfWarGameScreenState();
}

class _TugOfWarGameScreenState extends State<TugOfWarGameScreen> {
  final Random _random = Random();

  // অডিও প্লেয়ার এবং Hive বক্স রেফারেন্স
  final AudioPlayer _bgmPlayer = AudioPlayer();
  final Box _progressBox = Hive.box('gameProgress');
  late bool _isSoundOn;

  // Team 1 (বাম পাশ - নীল)
  String team1Question = '';
  int team1Answer = 0;
  String team1Input = '';
  int team1Score = 0;
  bool team1Wrong = false;

  // Team 2 (ডান পাশ - লাল / কম্পিউটার)
  String team2Question = '';
  int team2Answer = 0;
  String team2Input = '';
  int team2Score = 0;
  bool team2Wrong = false;

  // দড়ির অবস্থান (-1.0 = Team 1 জয়ী, +1.0 = Team 2 জয়ী)
  double ropeProgress = 0.0;
  final double stepPull = 0.25; // ৪ বার সঠিক উত্তর দিয়ে টানলে জয়

  int secondsElapsed = 0;
  Timer? _gameTimer;
  Timer? _computerBotTimer;
  bool isGameOver = false;
  bool _isHomePressed = false;
  bool _isInitialLoading = true;
  bool _isTransitionLoading = false;
  bool _didStartPreload = false;

  @override
  void initState() {
    super.initState();
    // SettingsScreen এ সেভ করা music_enabled স্ট্যাটাস রিড করা
    _isSoundOn = _progressBox.get('music_enabled', defaultValue: true);

    _isInitialLoading = !GameAssetHelper.isGroupWarmed(
      GameAssetHelper.tugOfWarAssets,
    );
    _generateQuestion(1);
    _generateQuestion(2);

    // সেটিংস অন থাকলে তবেই ব্যাকগ্রাউন্ড মিউজিক চালু হবে
    _initAndPlayBgm();

    if (!_isInitialLoading) {
      _startGameplayLoops();
    }
  }

  // ব্যাকগ্রাউন্ড মিউজিক চালু করা (assets/sounds/bg_music.mp3)
  Future<void> _initAndPlayBgm() async {
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.setVolume(0.35);
      if (_isSoundOn && !isGameOver) {
        await _bgmPlayer.play(AssetSource('sounds/bg_music.mp3'));
      }
    } catch (_) {
      // সাউন্ড ফাইল না থাকলে অ্যাপ ক্র্যাশ করবে না
    }
  }

  // মিউজিক ও সাউন্ড অন/অফ টগল করা এবং Hive-এ সেভ করা
  Future<void> _toggleSound() async {
    setState(() {
      _isSoundOn = !_isSoundOn;
    });
    await _progressBox.put('music_enabled', _isSoundOn);
    try {
      if (_isSoundOn) {
        if (!isGameOver) {
          await _bgmPlayer.play(AssetSource('sounds/bg_music.mp3'));
        }
      } else {
        await _bgmPlayer.pause();
      }
    } catch (_) {}
  }

  // ছোট সাউন্ড ইফেক্ট (SFX) প্লে করা
  Future<void> _playSfx(String fileName) async {
    if (!_isSoundOn) return;
    try {
      final sfxPlayer = AudioPlayer();
      await sfxPlayer.setPlayerMode(PlayerMode.lowLatency);
      await sfxPlayer.play(AssetSource('sounds/$fileName'));
      sfxPlayer.onPlayerComplete.listen((_) => sfxPlayer.dispose());
    } catch (_) {}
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
      GameAssetHelper.tugOfWarAssets,
    );
    if (!mounted) return;
    if (_isInitialLoading) {
      setState(() => _isInitialLoading = false);
      _startGameplayLoops();
    }
  }

  void _startGameplayLoops() {
    if (_gameTimer != null) return;
    _startGameTimer();

    if (widget.isVsComputer) {
      _scheduleComputerMove();
    }
  }

  Future<void> _navigateBackToLevels() async {
    if (_isTransitionLoading) return;
    await _bgmPlayer.stop();
    if (!mounted) return;
    await GameAssetHelper.popWithPreload(
      context: context,
      previousAssets: GameAssetHelper.levelSelectionAssets,
      onLoadingChanged: (bool loading) {
        if (mounted) {
          setState(() => _isTransitionLoading = loading);
        }
      },
    );
  }

  Future<void> _openLevelReplacement(int targetLevel) async {
    if (_isTransitionLoading) return;
    await _bgmPlayer.stop();
    if (!mounted) return;
    await GameAssetHelper.pushWithPreload(
      context: context,
      requiredAssets: GameAssetHelper.tugOfWarAssets,
      replace: true,
      builder: (context) => TugOfWarGameScreen(
        level: targetLevel,
        isVsComputer: widget.isVsComputer,
      ),
      onLoadingChanged: (bool loading) {
        if (mounted) {
          setState(() => _isTransitionLoading = loading);
        }
      },
    );
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _computerBotTimer?.cancel();
    _bgmPlayer.stop();
    _bgmPlayer.dispose();
    super.dispose();
  }

  void _startGameTimer() {
    _gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!isGameOver) {
        setState(() => secondsElapsed++);
      }
    });
  }

  // কম্পিউটার বটের অটো-উত্তর দেওয়ার লজিক
  void _scheduleComputerMove() {
    _computerBotTimer?.cancel();
    if (isGameOver) return;

    int baseMs = (5500 - (widget.level * 25)).clamp(2800, 5500);
    int delayMs = baseMs + _random.nextInt(1200);

    _computerBotTimer = Timer(Duration(milliseconds: delayMs), () {
      if (isGameOver || !mounted) return;
      setState(() {
        team2Input = '$team2Answer';
      });
      Future.delayed(const Duration(milliseconds: 350), () {
        if (isGameOver || !mounted) return;
        setState(() {
          team2Score++;
          ropeProgress = (ropeProgress + stepPull).clamp(-1.0, 1.0);
          _generateQuestion(2);
          _checkWinCondition();
        });
        if (!isGameOver) {
          _scheduleComputerMove();
        }
      });
    });
  }

  String _formatTime(int totalSeconds) {
    int mins = totalSeconds ~/ 60;
    int secs = totalSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  // লেভেল ১ থেকে ১০০ অনুযায়ী অটোমেটিক প্রশ্ন তৈরি
  void _generateQuestion(int team) {
    int a, b, ans;
    String q;

    if (widget.level <= 20) {
      a = _random.nextInt(9) + 1;
      b = _random.nextInt(9) + 1;
      ans = a + b;
      q = '$a + $b = ?';
    } else if (widget.level <= 40) {
      if (_random.nextBool()) {
        a = _random.nextInt(20) + 10;
        b = _random.nextInt(15) + 1;
        ans = a + b;
        q = '$a + $b = ?';
      } else {
        a = _random.nextInt(20) + 10;
        b = _random.nextInt(a);
        ans = a - b;
        q = '$a - $b = ?';
      }
    } else if (widget.level <= 65) {
      a = _random.nextInt(10) + 2;
      b = _random.nextInt(10) + 2;
      ans = a * b;
      q = '$a × $b = ?';
    } else if (widget.level <= 85) {
      b = _random.nextInt(9) + 2;
      ans = _random.nextInt(10) + 2;
      a = b * ans;
      q = '$a ÷ $b = ?';
    } else {
      a = _random.nextInt(12) + 3;
      b = _random.nextInt(9) + 2;
      int c = _random.nextInt(15) + 1;
      ans = (a * b) + c;
      q = '($a × $b) + $c = ?';
    }

    setState(() {
      if (team == 1) {
        team1Question = q;
        team1Answer = ans;
        team1Input = '';
      } else {
        team2Question = q;
        team2Answer = ans;
        team2Input = '';
      }
    });
  }

  void _onKeyPress(int team, String key) {
    if (isGameOver) return;
    if (team == 2 && widget.isVsComputer) return;

    _playSfx('click.mp3');

    setState(() {
      if (team == 1) {
        team1Wrong = false;
        if (key == 'C') {
          team1Input = '';
        } else if (key == 'OK') {
          _checkAnswer(1);
        } else if (team1Input.length < 4) {
          team1Input += key;
        }
      } else {
        team2Wrong = false;
        if (key == 'C') {
          team2Input = '';
        } else if (key == 'OK') {
          _checkAnswer(2);
        } else if (team2Input.length < 4) {
          team2Input += key;
        }
      }
    });
  }

  void _checkAnswer(int team) {
    if (team == 1) {
      if (int.tryParse(team1Input) == team1Answer) {
        _playSfx('correct.mp3');
        team1Score++;
        ropeProgress = (ropeProgress - stepPull).clamp(-1.0, 1.0);
        _generateQuestion(1);
        _checkWinCondition();
      } else {
        _playSfx('wrong.mp3');
        team1Wrong = true;
        team1Input = '';
      }
    } else {
      if (int.tryParse(team2Input) == team2Answer) {
        _playSfx('correct.mp3');
        team2Score++;
        ropeProgress = (ropeProgress + stepPull).clamp(-1.0, 1.0);
        _generateQuestion(2);
        _checkWinCondition();
      } else {
        _playSfx('wrong.mp3');
        team2Wrong = true;
        team2Input = '';
      }
    }
  }

  void _checkWinCondition() {
    if (ropeProgress <= -0.99) {
      _showResultDialog(
        title: '🏆 Team 1 Wins!',
        isBlueWinner: true,
        didPlayerWin: true,
      );
    } else if (ropeProgress >= 0.99) {
      _showResultDialog(
        title: widget.isVsComputer ? '🤖 Computer Wins!' : '🏆 Team 2 Wins!',
        isBlueWinner: false,
        didPlayerWin: !widget.isVsComputer,
      );
    }
  }

  void _saveProgressToHive(int earnedStars) {
    String unlockedKey = widget.isVsComputer ? 'unlocked_ai' : 'unlocked_pvp';
    String starKey = widget.isVsComputer
        ? 'stars_ai_${widget.level}'
        : 'stars_pvp_${widget.level}';

    int prevStars = _progressBox.get(starKey, defaultValue: 0);
    if (earnedStars > prevStars) {
      _progressBox.put(starKey, earnedStars);
    }

    int currentUnlocked = _progressBox.get(unlockedKey, defaultValue: 1);
    if (widget.level >= currentUnlocked && widget.level < 100) {
      _progressBox.put(unlockedKey, widget.level + 1);
    }
  }

  void _showResultDialog({
    required String title,
    required bool isBlueWinner,
    required bool didPlayerWin,
  }) {
    isGameOver = true;
    _gameTimer?.cancel();
    _computerBotTimer?.cancel();
    _bgmPlayer.stop();

    if (didPlayerWin) {
      _playSfx('win.mp3');
    } else {
      _playSfx('wrong.mp3');
    }

    int earnedStars = secondsElapsed <= 20
        ? 3
        : secondsElapsed <= 40
        ? 2
        : 1;

    if (didPlayerWin) {
      _saveProgressToHive(earnedStars);
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => GameFontScope(
        child: Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: 340,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isBlueWinner
                    ? const Color(0xFF1A8FE3)
                    : const Color(0xFFE52521),
                width: 4,
              ),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (index) {
                    bool active = didPlayerWin && (index < earnedStars);
                    return Icon(
                      Icons.star_rounded,
                      size: index == 1 ? 46 : 36,
                      color: active
                          ? const Color(0xFFFFCA28)
                          : Colors.grey.shade300,
                    );
                  }),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    color: isBlueWinner
                        ? const Color(0xFF1A8FE3)
                        : const Color(0xFFE52521),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Level ${widget.level}  •  Time: ${_formatTime(secondsElapsed)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey.shade300,
                        foregroundColor: Colors.black87,
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        _navigateBackToLevels();
                      },
                      child: const Text(
                        'Levels',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (didPlayerWin && widget.level < 100)
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF28B446),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          _openLevelReplacement(widget.level + 1);
                        },
                        child: const Text(
                          'Next Level ▶',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      )
                    else
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1A8FE3),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          _openLevelReplacement(widget.level);
                        },
                        child: const Text(
                          'Retry ↻',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          _navigateBackToLevels();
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
                      assetPath: GameAssetHelper.tugBg,
                      fit: BoxFit.fill,
                      useRepaintBoundary: true,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: const Color(0xFF4FB6F9),
                          alignment: Alignment.center,
                          child: const Text(
                            'assets/images/tug_bg.png not found!',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // ২. মেইন রেসপন্সিভ গেম UI
                  SafeArea(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        double screenH = constraints.maxHeight;
                        double homeSize = (screenH * 0.12).clamp(38.0, 52.0);

                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              // বাম কলাম: Home Icon + Team 1 ব্যাজ + নীল ক্যালকুলেটর
                              Expanded(
                                flex: 30,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    GestureDetector(
                                      onTapDown: (_) =>
                                          setState(() => _isHomePressed = true),
                                      onTapUp: (_) {
                                        setState(() => _isHomePressed = false);
                                        _navigateBackToLevels();
                                      },
                                      onTapCancel: () => setState(
                                        () => _isHomePressed = false,
                                      ),
                                      child: AnimatedScale(
                                        scale: _isHomePressed ? 0.90 : 1.0,
                                        duration: const Duration(
                                          milliseconds: 100,
                                        ),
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
                                              assetPath:
                                                  GameAssetHelper.homeIcon,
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
                                    const SizedBox(height: 6),

                                    _buildTeamHeaderPill(
                                      teamName: 'Team 1',
                                      score: team1Score,
                                      color: const Color(0xFF1485E8),
                                      borderColor: const Color(0xFF0A4E96),
                                      isLeft: true,
                                      icon: Icons.person_rounded,
                                    ),
                                    const SizedBox(height: 6),

                                    Expanded(
                                      child: _buildCartoonKeypadCard(
                                        teamNumber: 1,
                                        headerColor: const Color(0xFF1686E8),
                                        borderColor: const Color(0xFF0D59A6),
                                        inputBgColor: const Color(0xFFD6ECFF),
                                        question: team1Question,
                                        input: team1Input,
                                        isWrong: team1Wrong,
                                        isDisabled: false,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 8),

                              // মাঝখানের কলাম: Level ব্যাজ + Timer + tug_play.png ক্যারেক্টার
                              Expanded(
                                flex: 40,
                                child: Column(
                                  children: [
                                    SizedBox(height: screenH * 0.16),
                                    _buildLevelBadge(),
                                    const SizedBox(height: 5),
                                    _buildTimerPill(),
                                    Expanded(child: _buildCenterTugArena()),
                                    SizedBox(height: screenH * 0.085),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 8),

                              // ডান কলাম: Sound Button + Trophy Score + Team 2 + লাল ক্যালকুলেটর
                              Expanded(
                                flex: 30,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    SizedBox(
                                      height: homeSize,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          _buildSoundToggleButton(homeSize),
                                          const SizedBox(width: 8),
                                          _buildTrophyScoreWidget(),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 6),

                                    _buildTeamHeaderPill(
                                      teamName: widget.isVsComputer
                                          ? 'Computer'
                                          : 'Team 2',
                                      score: team2Score,
                                      color: const Color(0xFFE52521),
                                      borderColor: const Color(0xFF99110E),
                                      isLeft: false,
                                      icon: widget.isVsComputer
                                          ? Icons.smart_toy_rounded
                                          : Icons.person_rounded,
                                    ),
                                    const SizedBox(height: 6),

                                    Expanded(
                                      child: _buildCartoonKeypadCard(
                                        teamNumber: 2,
                                        headerColor: const Color(0xFFE52521),
                                        borderColor: const Color(0xFF9E1411),
                                        inputBgColor: const Color(0xFFFCDAD9),
                                        question: team2Question,
                                        input: team2Input,
                                        isWrong: team2Wrong,
                                        isDisabled: widget.isVsComputer,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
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

  Widget _buildSoundToggleButton(double size) {
    return GestureDetector(
      onTap: _toggleSound,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _isSoundOn
                ? const [Color(0xFF4ADE80), Color(0xFF16A34A)]
                : const [Color(0xFFF87171), Color(0xFFDC2626)],
          ),
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: _isSoundOn
                  ? const Color(0xFF15803D)
                  : const Color(0xFF991B1B),
              offset: const Offset(0, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Icon(
          _isSoundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
          color: Colors.white,
          size: size * 0.56,
        ),
      ),
    );
  }

  Widget _buildLevelBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE047),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFB45309), width: 2),
        boxShadow: const [
          BoxShadow(color: Colors.black26, offset: Offset(0, 2), blurRadius: 2),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 15),
          const SizedBox(width: 3),
          Text(
            'Level ${widget.level}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: Color(0xFF451A03),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF93C5FD), width: 2.5),
        boxShadow: const [
          BoxShadow(color: Colors.black12, offset: Offset(0, 2), blurRadius: 2),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.timer_rounded, color: Color(0xFF1D4ED8), size: 17),
          const SizedBox(width: 5),
          Text(
            _formatTime(secondsElapsed),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCenterTugArena() {
    return LayoutBuilder(
      builder: (context, constraints) {
        double maxSlide = constraints.maxWidth * 0.16;
        double currentOffset = ropeProgress * maxSlide;

        return Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutBack,
            transform: Matrix4.translationValues(currentOffset, 6, 0),
            child: GameAssetImage(
              assetPath: GameAssetHelper.tugPlay,
              width: constraints.maxWidth * 0.96,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Text(
                  'assets/images/tug_play.png not found!',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildTrophyScoreWidget() {
    int totalScore = team1Score + team2Score;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFDE68A), width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.emoji_events_rounded,
            color: Color(0xFFF59E0B),
            size: 24,
          ),
          const SizedBox(width: 5),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Score',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF334155),
                  height: 1.0,
                ),
              ),
              Text(
                '$totalScore',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E293B),
                  height: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTeamHeaderPill({
    required String teamName,
    required int score,
    required Color color,
    required Color borderColor,
    required bool isLeft,
    required IconData icon,
  }) {
    final scoreCircle = Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        '$score',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );

    final teamLabel = Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          teamName,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
      ),
    );

    final avatarIcon = CircleAvatar(
      radius: 13,
      backgroundColor: Colors.white24,
      child: Icon(icon, color: Colors.white, size: 17),
    );

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: borderColor,
            offset: const Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: isLeft
            ? [avatarIcon, teamLabel, scoreCircle]
            : [scoreCircle, teamLabel, avatarIcon],
      ),
    );
  }

  Widget _buildCartoonKeypadCard({
    required int teamNumber,
    required Color headerColor,
    required Color borderColor,
    required Color inputBgColor,
    required String question,
    required String input,
    required bool isWrong,
    required bool isDisabled,
  }) {
    final List<List<String>> keyRows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['C', '0', 'OK'],
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: headerColor, width: 3),
        boxShadow: [
          BoxShadow(
            color: borderColor.withOpacity(0.4),
            offset: const Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            flex: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: headerColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14),
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 20),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        question,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.25),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isDisabled
                          ? Icons.smart_toy_rounded
                          : Icons.volume_up_rounded,
                      color: Colors.white,
                      size: 15,
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            flex: 16,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isWrong ? Colors.red.shade100 : inputBgColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isWrong ? Colors.red : headerColor.withOpacity(0.4),
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    input.isEmpty ? (isDisabled ? 'Thinking...' : '0') : input,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: input.isEmpty
                          ? Colors.black45
                          : const Color(0xFF1E293B),
                    ),
                  ),
                ),
              ),
            ),
          ),

          Expanded(
            flex: 64,
            child: Opacity(
              opacity: isDisabled ? 0.65 : 1.0,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
                child: Column(
                  children: keyRows.map((row) {
                    return Expanded(
                      child: Row(
                        children: row.map((key) {
                          Color btnColor = const Color(0xFFF1F5F9);
                          Color shadowColor = const Color(0xFFCBD5E1);
                          Color txtColor = const Color(0xFF1E293B);

                          if (key == 'C') {
                            btnColor = const Color(0xFFEF4444);
                            shadowColor = const Color(0xFFB91C1C);
                            txtColor = Colors.white;
                          } else if (key == 'OK') {
                            btnColor = const Color(0xFF22C55E);
                            shadowColor = const Color(0xFF15803D);
                            txtColor = Colors.white;
                          }

                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(3.0),
                              child: Listener(
                                onPointerDown: (_) =>
                                    _onKeyPress(teamNumber, key),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: btnColor,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: key == 'C' || key == 'OK'
                                          ? Colors.white.withOpacity(0.6)
                                          : const Color(0xFFE2E8F0),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: shadowColor,
                                        offset: const Offset(0, 2.5),
                                        blurRadius: 0,
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: key == 'C'
                                      ? const Icon(
                                          Icons.close_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        )
                                      : key == 'OK'
                                      ? const Icon(
                                          Icons.check_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        )
                                      : FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            key,
                                            style: TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w900,
                                              color: txtColor,
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
