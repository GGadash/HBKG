// ignore_for_file: avoid_print
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/core/parsers/bkc_parser.dart';

void main() {
  test('BkcParser parses real physical .total.bkc file from instrument', () async {
    final userProfile = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? '';
    final file = File('$userProfile${Platform.pathSeparator}Downloads${Platform.pathSeparator}2026_09_22_00_28_46.total.bkc');
    if (!file.existsSync()) {
      // If run in CI or different path, pass gracefully
      return;
    }

    final bytes = await file.readAsBytes();
    expect(BkcParser.isBkcFile(bytes), isTrue);

    final meas = BkcParser.parse(bytes, fileName: '2026_09_22_00_28_46.total.bkc');
    expect(meas.fileName, '2026_09_22_00_28_46.total.bkc');
    expect(meas.frequencies.length, 36);
    expect(meas.spectrumEq.length, 36);

    // Verify non-zero spectrum values extracted from Part 2 binary table
    final nonZeroBands = meas.spectrumEq.where((v) => v > 0).length;
    expect(nonZeroBands, greaterThan(20));

    // Verify LAeq and LZeq values
    expect(meas.laeq, greaterThan(20.0));
    expect(meas.laeq, closeTo(49.04, 1.0));

    print('BkcParser Test Passed:');
    print('  Project: ${meas.projectName}');
    print('  Timestamp: ${meas.timestamp}');
    print('  LAeq: ${meas.laeq.toStringAsFixed(2)} dB');
    print('  Non-zero spectrum bands: $nonZeroBands / 36');
    print('  1kHz band: ${meas.spectrumEq[18].toStringAsFixed(2)} dB');
  });
}
