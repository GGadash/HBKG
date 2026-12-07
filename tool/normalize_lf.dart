import 'dart:io';

void main() {
  final file = File('lib/features/frequency/widgets/octave_analysis_report.dart');
  final text = file.readAsStringSync();
  final lf = text.replaceAll('\r\n', '\n');
  file.writeAsStringSync(lf);
  print('Converted octave_analysis_report.dart to LF. Length: ${lf.length}');
}
