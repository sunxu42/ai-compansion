class FeatureFlags {
  static bool get webVoiceEnabled =>
      const bool.fromEnvironment('WEB_VOICE', defaultValue: false);
}
