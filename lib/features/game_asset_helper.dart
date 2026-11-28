import 'package:flutter/material.dart';

/// Shared image preloading, memory-safe resize caching, loading overlay,
/// and smooth page transitions for the Tug of War example screens.
class GameAssetHelper {
  GameAssetHelper._();

  static const String fontFamily = 'Sniglet';
  static const String playModeBg = 'assets/images/play_mode_bg.png';
  static const String levelBg = 'assets/images/lvl_bg.png';
  static const String tugBg = 'assets/images/tug_bg.png';
  static const String nbg = 'assets/images/nbg.png';
  static const String homeIcon = 'assets/images/home_icon.png';
  static const String playHuman = 'assets/images/play_human.png';
  static const String playComputer = 'assets/images/play_computer.png';
  static const String tugPlay = 'assets/images/tug_play.png';
  static const String settingsIcon = 'assets/images/settings_icon.png';
  static const String privacyIcon = 'assets/images/privacy_icon.png';
  static const String termsIcon = 'assets/images/terms_icon.png';

  static const List<String> playModeAssets = [
    playModeBg,
    homeIcon,
    playHuman,
    playComputer,
    settingsIcon,
    privacyIcon,
    termsIcon,
  ];

  static const List<String> levelSelectionAssets = [
    levelBg,
    homeIcon,
  ];

  static const List<String> tugOfWarAssets = [
    tugBg,
    homeIcon,
    tugPlay,
  ];

  static const List<String> infoScreenAssets = [
    nbg,
    homeIcon,
  ];

  /// Target decode widths so 6K-7K PNG backgrounds don't exceed ImageCache
  /// memory limits and cause eviction/re-decoding on forward/back navigation.
  static const Map<String, int> _cacheWidths = {
    playModeBg: 1920,
    levelBg: 1920,
    nbg: 1920,
    tugBg: 1536,
    playHuman: 900,
    playComputer: 900,
    homeIcon: 256,
    settingsIcon: 256,
    privacyIcon: 256,
    termsIcon: 256,
  };

  static final Set<String> _warmedAssets = <String>{};

  static void ensureCacheCapacity() {
    final ImageCache cache = PaintingBinding.instance.imageCache;
    const int minCacheBytes = 200 << 20;
    if (cache.maximumSizeBytes < minCacheBytes) {
      cache.maximumSizeBytes = minCacheBytes;
    }
  }

  /// Returns the exact [ImageProvider] key used by both [precacheAssets]
  /// and [GameAssetImage] so cached decoded frames are always reused.
  static ImageProvider provider(String assetPath) {
    final int? width = _cacheWidths[assetPath];
    return ResizeImage.resizeIfNeeded(width, null, AssetImage(assetPath));
  }

  static bool isGroupWarmed(List<String> assetPaths) {
    return assetPaths.every(_warmedAssets.contains);
  }

  /// Checks whether every asset in [assetPaths] is currently live in [ImageCache].
  static Future<bool> areAllCachedInMemory(
    BuildContext context,
    List<String> assetPaths,
  ) async {
    ensureCacheCapacity();
    final ImageConfiguration config = createLocalImageConfiguration(context);
    final ImageCache cache = PaintingBinding.instance.imageCache;

    for (final String path in assetPaths) {
      final Object key = await provider(path).obtainKey(config);
      final ImageCacheStatus status = cache.statusForKey(key);
      if (!status.keepAlive && !status.live) {
        _warmedAssets.remove(path);
        return false;
      }
    }
    return true;
  }

  /// Decodes and caches all [assetPaths] before entering or returning to a screen.
  static Future<void> precacheAssets(
    BuildContext context,
    List<String> assetPaths,
  ) async {
    ensureCacheCapacity();
    await Future.wait(
      assetPaths.map((String path) async {
        try {
          await precacheImage(
            provider(path),
            context,
            onError: (_, _) {},
          );
          _warmedAssets.add(path);
        } catch (_) {
          // Allow navigation to proceed with errorBuilder fallback on failure.
        }
      }),
    );
  }

  /// Shows loading overlay, ensures all [requiredAssets] are decoded into memory,
  /// and pushes [builder] with [SmoothGamePageRoute].
  static Future<T?> pushWithPreload<T>({
    required BuildContext context,
    required List<String> requiredAssets,
    required WidgetBuilder builder,
    required ValueChanged<bool> onLoadingChanged,
    bool replace = false,
    Duration minLoadingDuration = const Duration(milliseconds: 240),
  }) async {
    onLoadingChanged(true);
    await Future.wait([
      precacheAssets(context, requiredAssets),
      Future<void>.delayed(minLoadingDuration),
    ]);
    if (!context.mounted) return null;
    onLoadingChanged(false);
    await Future<void>.delayed(const Duration(milliseconds: 16));
    if (!context.mounted) return null;

    final Route<T> route = SmoothGamePageRoute<T>(builder: builder);
    if (replace) {
      return Navigator.pushReplacement<T, dynamic>(context, route);
    }
    return Navigator.push<T>(context, route);
  }

  /// Shows loading feedback, ensures [previousAssets] are cached and ready,
  /// and then pops back smoothly without jumping.
  static Future<void> popWithPreload({
    required BuildContext context,
    required List<String> previousAssets,
    required ValueChanged<bool> onLoadingChanged,
    Duration minLoadingDuration = const Duration(milliseconds: 240),
  }) async {
    onLoadingChanged(true);
    await Future.wait([
      precacheAssets(context, previousAssets),
      Future<void>.delayed(minLoadingDuration),
    ]);
    if (!context.mounted) return;
    onLoadingChanged(false);
    // Let the loading overlay clear cleanly for one frame before popping.
    await Future<void>.delayed(const Duration(milliseconds: 16));
    if (!context.mounted) return;
    Navigator.pop(context);
  }
}

/// Asset image widget backed by [GameAssetHelper.provider] with gapless playback.
class GameAssetImage extends StatelessWidget {
  final String assetPath;
  final BoxFit fit;
  final double? width;
  final double? height;
  final bool useRepaintBoundary;
  final ImageErrorWidgetBuilder? errorBuilder;

  const GameAssetImage({
    super.key,
    required this.assetPath,
    this.fit = BoxFit.contain,
    this.width,
    this.height,
    this.useRepaintBoundary = false,
    this.errorBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final Widget image = Image(
      image: GameAssetHelper.provider(assetPath),
      fit: fit,
      width: width,
      height: height,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: errorBuilder,
    );
    return useRepaintBoundary ? RepaintBoundary(child: image) : image;
  }
}

/// Smooth fade + micro-scale route transition tailored for landscape game screens.
class SmoothGamePageRoute<T> extends PageRouteBuilder<T> {
  final WidgetBuilder builder;

  SmoothGamePageRoute({
    required this.builder,
    Duration duration = const Duration(milliseconds: 340),
    Duration reverseDuration = const Duration(milliseconds: 320),
  }) : super(
         transitionDuration: duration,
         reverseTransitionDuration: reverseDuration,
         pageBuilder: (context, animation, secondaryAnimation) =>
             builder(context),
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           final CurvedAnimation incoming = CurvedAnimation(
             parent: animation,
             curve: Curves.easeOutCubic,
             reverseCurve: Curves.easeInOutCubic,
           );
           final CurvedAnimation outgoing = CurvedAnimation(
             parent: secondaryAnimation,
             curve: Curves.easeOutCubic,
             reverseCurve: Curves.easeInOutCubic,
           );

           return ScaleTransition(
             scale: Tween<double>(begin: 1.0, end: 0.98).animate(outgoing),
             child: FadeTransition(
               opacity: incoming,
               child: ScaleTransition(
                 scale: Tween<double>(
                   begin: 0.97,
                   end: 1.0,
                 ).animate(incoming),
                 child: child,
               ),
             ),
           );
         },
       );
}

/// Cartoon-themed loading overlay shown while background/image assets decode.
class GameLoadingOverlay extends StatelessWidget {
  final String label;
  final bool opaqueBackdrop;

  const GameLoadingOverlay({
    super.key,
    this.label = 'Loading...',
    this.opaqueBackdrop = false,
  });

  @override
  Widget build(BuildContext context) {
    return AbsorbPointer(
      child: Container(
        decoration: BoxDecoration(
          gradient: opaqueBackdrop
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF4CB5F9), Color(0xFF2F8FE6)],
                )
              : null,
          color: opaqueBackdrop ? null : Colors.black.withValues(alpha: 0.42),
        ),
        alignment: Alignment.center,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFEAB308), width: 3),
            boxShadow: const [
              BoxShadow(
                color: Colors.black38,
                offset: Offset(0, 6),
                blurRadius: 12,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 3.2,
                  color: Color(0xFF16A34A),
                ),
              ),
              const SizedBox(width: 14),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: GameAssetHelper.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF334155),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Applies the Sniglet game font across a subtree (screens and dialogs)
/// without affecting other parts of the app.
class GameFontScope extends StatelessWidget {
  final Widget child;

  const GameFontScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final ThemeData baseTheme = Theme.of(context);
    return Theme(
      data: baseTheme.copyWith(
        textTheme: baseTheme.textTheme.apply(
          fontFamily: GameAssetHelper.fontFamily,
        ),
        primaryTextTheme: baseTheme.primaryTextTheme.apply(
          fontFamily: GameAssetHelper.fontFamily,
        ),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: GameAssetHelper.fontFamily),
        child: child,
      ),
    );
  }
}
