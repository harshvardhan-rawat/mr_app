/// Performance configuration - Always optimized for smooth performance.
/// This class provides consistent performance settings across the app.
class PerformanceConfig {
  PerformanceConfig._();

  // All optimizations are ALWAYS enabled for smooth performance

  /// Blur is reduced/disabled for performance
  static const bool disableBlur = true;

  /// Animated backgrounds are disabled
  static const bool disableAnimatedBackground = true;

  /// Use simpler shadows
  static const bool useSimpleShadows = true;

  /// Disable staggered animations for faster initial render
  static const bool disableStaggerAnimations = true;

  /// Recommended blur sigma (0 = no blur, dramatically improves performance)
  static const double blurSigma = 0.0;

  /// Reduced blur for subtle effects where needed
  static const double subtleBlurSigma = 5.0;

  /// Image cache dimensions for thumbnails
  static const int thumbnailCacheSize = 200;

  /// Image cache dimensions for medium images
  static const int mediumImageCacheSize = 600;

  /// Image cache dimensions for large/display images
  static const int largeImageCacheSize = 1200;
}

