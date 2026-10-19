import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/models/acoustic_data.dart';
import 'package:hbkg/core/models/saved_octave_measurement.dart';
import 'package:hbkg/core/models/slm_file_item.dart';
import 'package:hbkg/core/models/slm_state.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:hbkg/core/utils/storage_service.dart';
import 'package:hbkg/features/frequency/widgets/octave_analysis_report.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SlmFileItem Model Tests', () {
    test('Correctly parses Web-XI directory JSON entries', () {
      final json = {
        'Name': 'Project_Acoustic_001.bkz',
        'Path': '/WebXi/FileSystem/Internal/Project_Acoustic_001.bkz',
        'Size': 4404019, // ~4.2 MB
        'Modified': 1726670000,
        'Type': 'File',
      };

      final item = SlmFileItem.fromJson(json);
      expect(item.name, 'Project_Acoustic_001.bkz');
      expect(item.path, '/WebXi/FileSystem/Internal/Project_Acoustic_001.bkz');
      expect(item.sizeBytes, 4404019);
      expect(item.formattedSize, '4.2 MB');
      expect(item.fileType, 'Measurement Project (.bkz)');
      expect(item.isDirectory, isFalse);
    });

    test('Formats various byte sizes into human readable strings', () {
      final small = SlmFileItem(
        name: 'test.log',
        path: '/test.log',
        sizeBytes: 512,
        modifiedDate: DateTime(2026, 9, 18, 10, 30),
        fileType: 'Diagnostic Log',
      );
      expect(small.formattedSize, '512 B');
      expect(small.formattedDate, '2026-09-18 10:30:00');

      final medium = SlmFileItem(
        name: 'audio.wav',
        path: '/audio.wav',
        sizeBytes: 1536000,
        modifiedDate: DateTime(2026, 9, 18, 12, 0),
        fileType: 'Lossless Audio (.wav)',
      );
      expect(medium.formattedSize, '1.5 MB');

      final directory = SlmFileItem(
        name: 'Projects',
        path: '/Projects',
        sizeBytes: 0,
        modifiedDate: DateTime(2026, 9, 18),
        fileType: 'Project Directory',
        isDirectory: true,
      );
      expect(directory.formattedSize, '--');
    });
  });

  group('Frequency Spectrum C-Weighting & A-Weighting Synthesis Tests', () {
    test('Synthesizes standard IEC 61672 C-Weighting level from spectrum', () {
      final frequencies = ['125', '250', '500', '1k', '2k', '4k'];
      // Flat 60 dB input spectrum
      final spectrum = [60.0, 60.0, 60.0, 60.0, 60.0, 60.0];

      final lceq = OctaveAnalysisReportWidget.synthesizeLceq(frequencies, spectrum);
      expect(lceq, greaterThan(60.0));
      expect(lceq, lessThan(72.0));
    });

    test('Synthesizes standard IEC 61672 A-Weighting level from spectrum', () {
      final frequencies = ['125', '250', '500', '1k', '2k', '4k'];
      final spectrum = [60.0, 60.0, 60.0, 60.0, 60.0, 60.0];

      final laeq = OctaveAnalysisReportWidget.synthesizeLaeq(frequencies, spectrum);
      expect(laeq, greaterThan(55.0));
      expect(laeq, lessThan(70.0));
    });

    test('Returns 0.0 for empty spectrum', () {
      final lceq = OctaveAnalysisReportWidget.synthesizeLceq([], []);
      expect(lceq, 0.0);
    });
  });

  group('StorageService & Working Directory Tests', () {
    test('getInitialDefaultFolder returns valid HBKG directory path', () async {
      final folder = await StorageService.getInitialDefaultFolder();
      expect(folder, isNotEmpty);
      expect(folder.endsWith('HBKG'), isTrue);
    });
  });

  group('AppState Working Directory & Save Confirmation Persistence Tests', () {
    test('AppState initializes and persists defaultWorkingFolder and confirmPathWhenSaving', () async {
      SharedPreferences.setMockInitialValues({});
      final sessionManager = SessionManager();
      final appState = AppState(sessionManager: sessionManager);

      // Default state
      expect(appState.confirmPathWhenSaving, isFalse);
      expect(appState.slmFiles, isEmpty);
      expect(appState.isLoadingSlmFiles, isFalse);

      // Update working folder
      await appState.setDefaultWorkingFolder('C:\\CustomNoiseProjects');
      expect(appState.defaultWorkingFolder, 'C:\\CustomNoiseProjects');

      // Update confirm path
      await appState.setConfirmPathWhenSaving(true);
      expect(appState.confirmPathWhenSaving, isTrue);

      // Verify persistence
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('default_working_folder'), 'C:\\CustomNoiseProjects');
      expect(prefs.getBool('confirm_path_when_saving'), isTrue);
    });

    test('refreshSlmFiles sets offline error when instrument is not connected', () async {
      SharedPreferences.setMockInitialValues({});
      final sessionManager = SessionManager();
      final appState = AppState(sessionManager: sessionManager);

      await appState.refreshSlmFiles();
      expect(appState.slmFiles, isEmpty);
      expect(appState.slmFilesError, contains('offline'));
    });

    test('toggleSlmMeasurement aliases startPauseMeasurement', () async {
      SharedPreferences.setMockInitialValues({});
      final sessionManager = SessionManager();
      final appState = AppState(sessionManager: sessionManager);

      expect(appState.slmState, SlmMeasurementState.idle);
      await appState.toggleSlmMeasurement();
      // When offline/demo mode, transitions to measuring
      expect(appState.slmState, SlmMeasurementState.measuring);
      await appState.toggleSlmMeasurement();
      // Next toggle pauses
      expect(appState.slmState, SlmMeasurementState.paused);
    });
  });

  group('SavedOctaveMeasurement Parser Tests', () {
    test('Correctly parses SavedOctaveMeasurement from JSON', () {
      const jsonStr = '''
      {
        "report_info": {
          "title": "Turbine Test 01",
          "timestamp": "2026-09-20T10:00:00.000",
          "device": "HBK 2255",
          "serial": "100868",
          "noise_rating_nr": 65,
          "decisive_band": "500 Hz"
        },
        "spectrum_plot": {
          "63": 72.5,
          "125": 68.0,
          "250": 64.2,
          "500": 62.1,
          "1k": 58.4
        },
        "broadband": {
          "LAeq": 64.8,
          "LCeq": 74.2,
          "LZeq": 76.5
        }
      }
      ''';

      final meas = SavedOctaveMeasurement.fromJson(
        jsonStr,
        fileName: 'TurbineTest.json',
      );

      expect(meas.fileName, 'TurbineTest.json');
      expect(meas.projectName, 'Turbine Test 01');
      expect(meas.frequencies, ['63', '125', '250', '500', '1k']);
      expect(meas.spectrumEq, [72.5, 68.0, 64.2, 62.1, 58.4]);
      expect(meas.laeq, 64.8);
      expect(meas.lceq, 74.2);
      expect(meas.lzeq, 76.5);
      expect(meas.effectiveLzeq, 76.5);
    });

    test('Correctly parses SavedOctaveMeasurement from CSV', () {
      const csvStr = '''
Project,Acoustic Survey North
Timestamp,2026-09-20T12:00:00
Frequency,LZeq [dB],LZmax [dB],LZmin [dB]
63 Hz,70.5,75.0,66.0
125 Hz,65.2,69.5,60.1
250 Hz,60.0,64.0,55.0
LAeq,62.5,,
LCeq,72.0,,
LZeq,75.3,,
''';

      final meas = SavedOctaveMeasurement.fromCsv(
        csvStr,
        fileName: 'Survey.csv',
      );

      expect(meas.fileName, 'Survey.csv');
      expect(meas.projectName, 'Acoustic Survey North');
      expect(meas.frequencies, ['63', '125', '250']);
      expect(meas.spectrumEq, [70.5, 65.2, 60.0]);
      expect(meas.spectrumMax, [75.0, 69.5, 64.0]);
      expect(meas.spectrumMin, [66.0, 60.1, 55.0]);
      expect(meas.laeq, 62.5);
      expect(meas.lceq, 72.0);
      expect(meas.lzeq, 75.3);
      expect(meas.effectiveLzeq, 75.3);
    });
  });

  group('Multi-Weighting & Percentile Spectra Tests', () {
    test('AcousticData supports independent Z, C, A spectra and provenance flags', () {
      final data = AcousticData(
        timestamp: DateTime.now(),
        elapsedSeconds: 15.0,
        laf: 65.2,
        las: 64.8,
        lai: 67.0,
        lcf: 72.1,
        lzf: 75.0,
        lcpeak: 85.0,
        lzpeak: 88.0,
        laeq: 64.5,
        lceq: 71.8,
        lzeq: 74.9,
        spectrum13OctaveLzf: [60.0, 62.0, 64.0],
        spectrum13OctaveLcf: [59.0, 61.5, 63.8],
        spectrum13OctaveLaf: [45.0, 52.0, 58.0],
        spectrum13OctaveLzeqCumulative: [58.0, 60.0, 62.0],
        spectrum13OctaveLceqCumulative: [57.5, 59.8, 61.9],
        spectrum13OctaveLaeqCumulative: [44.0, 51.0, 57.0],
        spectrum13OctaveL10: [62.0, 64.0, 66.0],
        spectrum13OctaveL50: [57.0, 59.0, 61.0],
        spectrum13OctaveL90: [52.0, 54.0, 56.0],
        isCWeightingSynthesized: true,
        isAWeightingSynthesized: true,
      );

      expect(data.spectrum13OctaveLzf, [60.0, 62.0, 64.0]);
      expect(data.spectrum13OctaveLcf, [59.0, 61.5, 63.8]);
      expect(data.spectrum13OctaveLaf, [45.0, 52.0, 58.0]);
      expect(data.spectrum13OctaveLzeqCumulative, [58.0, 60.0, 62.0]);
      expect(data.spectrum13OctaveLceqCumulative, [57.5, 59.8, 61.9]);
      expect(data.spectrum13OctaveLaeqCumulative, [44.0, 51.0, 57.0]);
      expect(data.spectrum13OctaveL10, [62.0, 64.0, 66.0]);
      expect(data.spectrum13OctaveL50, [57.0, 59.0, 61.0]);
      expect(data.spectrum13OctaveL90, [52.0, 54.0, 56.0]);
      expect(data.isCWeightingSynthesized, isTrue);
      expect(data.isAWeightingSynthesized, isTrue);

      // Verify SavedOctaveMeasurement.fromAcousticData propagates all spectra
      final saved = SavedOctaveMeasurement.fromAcousticData(
        data: data,
        instrumentModel: 'HBK 2255',
        projectName: 'Factory Unit 3',
      );

      expect(saved.spectrumLzeq, [58.0, 60.0, 62.0]);
      expect(saved.spectrumLceq, [57.5, 59.8, 61.9]);
      expect(saved.spectrumLaeq, [44.0, 51.0, 57.0]);
      expect(saved.spectrumL10, [62.0, 64.0, 66.0]);
      expect(saved.spectrumL50, [57.0, 59.0, 61.0]);
      expect(saved.spectrumL90, [52.0, 54.0, 56.0]);
      expect(saved.spectrumLzf, [60.0, 62.0, 64.0]);
      expect(saved.spectrumLcf, [59.0, 61.5, 63.8]);
      expect(saved.spectrumLaf, [45.0, 52.0, 58.0]);
    });

    test('IEC 61672:2013 A-weighting curve exceeds Z-weighting at 2 kHz, 2.5 kHz, 3.15 kHz', () {
      // Inversion handling requirement: A-weighting is positive at 2 kHz to 4 kHz
      expect(OctaveAnalysisReportWidget.iecAWeighting['2k']!, greaterThan(0.0));
      expect(OctaveAnalysisReportWidget.iecAWeighting['2.5k']!, greaterThan(0.0));
      expect(OctaveAnalysisReportWidget.iecAWeighting['3.15k']!, greaterThan(0.0));
      expect(OctaveAnalysisReportWidget.iecAWeighting['2.5k'], equals(1.3));
      expect(OctaveAnalysisReportWidget.iecAWeighting['2k'], equals(1.2));
      expect(OctaveAnalysisReportWidget.iecAWeighting['3.15k'], equals(1.2));
    });
  });
}

