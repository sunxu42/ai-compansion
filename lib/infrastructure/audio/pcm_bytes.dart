import 'dart:typed_data';

/// Little-endian PCM16 bytes → sample list for flutter_pcm_sound.
List<int> pcm16BytesToSamples(Uint8List bytes) {
  final aligned = bytes.length - (bytes.length % 2);
  if (aligned == 0) return const [];

  final view = ByteData.sublistView(bytes, 0, aligned);
  return List<int>.generate(
    aligned ~/ 2,
    (i) => view.getInt16(i * 2, Endian.little),
  );
}
