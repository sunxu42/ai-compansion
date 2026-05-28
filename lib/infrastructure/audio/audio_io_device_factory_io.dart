import 'package:flutter/foundation.dart';

import 'package:ai_compansion/infrastructure/audio/audio_io_device.dart';
import 'package:ai_compansion/infrastructure/audio/mobile_audio_device.dart';
import 'package:ai_compansion/infrastructure/audio/noop_audio_device.dart';

AudioIODevice createAudioIODevice() {
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
    case TargetPlatform.iOS:
      return MobileAudioDevice();
    default:
      return NoopAudioDevice();
  }
}
