import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:ai_compansion/infrastructure/audio/pcm_bytes.dart';

void main() {
  test('pcm16BytesToSamples decodes little-endian int16', () {
    final bytes = Uint8List.fromList([0xFF, 0x00, 0x00, 0x10]);
    expect(pcm16BytesToSamples(bytes), [255, 4096]);
  });

  test('pcm16BytesToSamples ignores trailing odd byte', () {
    final bytes = Uint8List.fromList([0x01, 0x00, 0x99]);
    expect(pcm16BytesToSamples(bytes), [1]);
  });
}
