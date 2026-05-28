import 'package:ai_compansion/infrastructure/audio/audio_io_device.dart';
import 'package:ai_compansion/infrastructure/audio/web_audio_device.dart';

AudioIODevice createAudioIODevice() => WebAudioDevice();
