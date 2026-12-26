import 'dart:io';
import 'dart:typed_data';

import 'package:binary_media_converter/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('binary text round-trips the original bytes and filename', () async {
    final directory = await Directory.systemTemp.createTemp('bmc_test_');
    final source = File(directory.path + '/source.bin');
    final bits = File(directory.path + '/source.bits');
    final restored = File(directory.path + '/restored.bin');
    final original = Uint8List.fromList([0, 1, 2, 127, 128, 255, 65, 66]);

    try {
      await source.writeAsBytes(original);
      await BinaryMediaCodec.encodeStream(
        source.openRead(),
        bits,
        'sample.mp4',
        original.length,
      );
      final decoded = await BinaryMediaCodec.decodeStream(bits.openRead(), restored);

      expect(decoded.fileName, 'sample.mp4');
      expect(decoded.byteCount, original.length);
      expect(await restored.readAsBytes(), original);
    } finally {
      await directory.delete(recursive: true);
    }
  });

  test('decoder rejects a truncated bit stream', () async {
    final directory = await Directory.systemTemp.createTemp('bmc_bad_');
    final bits = File(directory.path + '/broken.bits');
    final restored = File(directory.path + '/restored.bin');

    try {
      await bits.writeAsString('BMC02\nname:dGVzdC5tcDQ=\nsize:2\n\n0100000');
      await expectLater(
        BinaryMediaCodec.decodeStream(bits.openRead(), restored),
        throwsA(isA<FormatException>()),
      );
    } finally {
      await directory.delete(recursive: true);
    }
  });
}
