import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

Set<int> _readTtfCodepoints(File file) {
  final bytes = file.readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  final numTables = data.getUint16(4);
  int? cmapOffset;
  for (var i = 0; i < numTables; i++) {
    final off = 12 + i * 16;
    final tag = String.fromCharCodes(bytes.sublist(off, off + 4));
    if (tag == 'cmap') {
      cmapOffset = data.getUint32(off + 8);
      break;
    }
  }
  expect(cmapOffset, isNotNull, reason: 'Missing cmap table in ${file.path}');
  final cmap = cmapOffset!;
  final numSub = data.getUint16(cmap + 2);
  final codepoints = <int>{};
  for (var i = 0; i < numSub; i++) {
    final subOffset = data.getUint32(cmap + 4 + i * 8 + 4);
    final pos = cmap + subOffset;
    final format = data.getUint16(pos);
    if (format == 4) {
      final segCount = data.getUint16(pos + 6) ~/ 2;
      final endsOff = pos + 14;
      final startsOff = endsOff + segCount * 2 + 2;
      for (var s = 0; s < segCount; s++) {
        final end = data.getUint16(endsOff + s * 2);
        final start = data.getUint16(startsOff + s * 2);
        if (start <= end && end != 0xffff) {
          for (var cp = start; cp <= end; cp++) {
            codepoints.add(cp);
          }
        }
      }
    } else if (format == 12) {
      final numGroups = data.getUint32(pos + 12);
      for (var g = 0; g < numGroups; g++) {
        final gOff = pos + 16 + g * 12;
        final start = data.getUint32(gOff);
        final end = data.getUint32(gOff + 4);
        for (var cp = start; cp <= end; cp++) {
          codepoints.add(cp);
        }
      }
    }
  }
  return codepoints;
}

void main() {
  test('bundled Pretendard Regular & Bold cover all 11,172 Korean syllables and every UI glyph in lib/', () {
    final libChars = <int>{};
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      for (final rune in entity.readAsStringSync().runes) {
        if ((rune >= 0x20 && rune <= 0x7e) ||
            (rune >= 0xac00 && rune <= 0xd7a3) ||
            rune == 0x00b7 || // ·
            rune == 0x2212 || // −
            rune == 0x00d7 || // ×
            rune == 0x2192 || // →
            rune == 0x2197 || // ↗
            rune == 0x2713) { // ✓
          libChars.add(rune);
        }
      }
    }

    for (final weight in ['Regular', 'Bold']) {
      final file = File('assets/fonts/Pretendard-$weight.ttf');
      expect(file.existsSync(), isTrue, reason: 'Missing ${file.path}');
      final cmap = _readTtfCodepoints(file);

      // Verify full modern Hangul syllable block (U+AC00..U+D7A3 = 11,172 glyphs).
      var hangulCount = 0;
      for (var cp = 0xac00; cp <= 0xd7a3; cp++) {
        if (cmap.contains(cp)) hangulCount++;
      }
      expect(
        hangulCount,
        11172,
        reason: 'Pretendard-$weight must include all 11,172 Hangul syllables',
      );

      // Verify zero missing UI characters from lib/.
      final missing = [
        for (final cp in libChars)
          if (!cmap.contains(cp)) String.fromCharCode(cp),
      ];
      expect(
        missing,
        isEmpty,
        reason: 'Missing glyphs in Pretendard-$weight: ${missing.join()}',
      );
    }
  });
}
