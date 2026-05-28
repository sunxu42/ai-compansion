import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ai_compansion/infrastructure/audio/audio_io_device.dart';
import 'package:ai_compansion/infrastructure/audio/audio_io_device_factory_stub.dart'
    if (dart.library.io) 'package:ai_compansion/infrastructure/audio/audio_io_device_factory_io.dart';

final audioIODeviceProvider = Provider<AudioIODevice>((ref) {
  return createAudioIODevice();
});
