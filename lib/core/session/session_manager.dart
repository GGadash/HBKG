import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../constants/app_constants.dart';
import '../models/acoustic_data.dart';

enum LoggingState {
  stopped,
  logging,
  paused,
}

class SessionManager extends ChangeNotifier {
  Database? _db;
  String? _currentSessionId;
  DateTime? _sessionStartTime;
  LoggingState _loggingState = LoggingState.stopped;

  // Bounded live buffer in memory for UI performance (max 999 rows per Sec 32)
  final List<AcousticData> _liveTableRows = [];
  int _totalRowsLoggedOnDisk = 0;

  LoggingState get loggingState => _loggingState;
  String? get currentSessionId => _currentSessionId;
  DateTime? get sessionStartTime => _sessionStartTime;
  List<AcousticData> get liveTableRows => List.unmodifiable(_liveTableRows);
  int get totalRowsLoggedOnDisk => _totalRowsLoggedOnDisk;
  bool get hasTruncatedRows => _totalRowsLoggedOnDisk > AppConstants.maxVisibleTableRows;

  Future<void> initDatabase({bool inMemory = false}) async {
    if (kIsWeb) return;
    if (_db != null) return;

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    try {
      final String dbPath;
      if (inMemory) {
        dbPath = inMemoryDatabasePath;
      } else {
        final docsDir = await getApplicationDocumentsDirectory();
        dbPath = p.join(docsDir.path, 'HBKG', 'hbkg_sessions.db');
        final file = File(dbPath);
        if (!await file.parent.exists()) {
          await file.parent.create(recursive: true);
        }
      }

      _db = await openDatabase(
        dbPath,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE measurements (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              session_id TEXT NOT NULL,
              timestamp TEXT NOT NULL,
              elapsed_seconds REAL NOT NULL,
              laf REAL NOT NULL,
              las REAL NOT NULL,
              lcpeak REAL NOT NULL,
              lzpeak REAL NOT NULL,
              laeq REAL NOT NULL,
              lceq REAL NOT NULL,
              lzeq REAL NOT NULL,
              spectrum TEXT,
              is_overload INTEGER,
              is_simulated INTEGER
            )
          ''');
        },
      );
    } catch (e) {
      // Database initialization fallback
    }
  }

  Future<void> closeDatabase() async {
    await _db?.close();
    _db = null;
  }

  Future<void> startLogging({String? customSessionName, bool inMemory = false, bool skipDatabase = false}) async {
    if (!skipDatabase) {
      await initDatabase(inMemory: inMemory);
    }
    _currentSessionId = customSessionName ??
        'Session_${DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first}';
    _sessionStartTime = DateTime.now();
    _loggingState = LoggingState.logging;
    _liveTableRows.clear();
    _totalRowsLoggedOnDisk = 0;
    notifyListeners();
  }

  void pauseLogging() {
    if (_loggingState == LoggingState.logging) {
      _loggingState = LoggingState.paused;
      notifyListeners();
    }
  }

  void resumeLogging() {
    if (_loggingState == LoggingState.paused) {
      _loggingState = LoggingState.logging;
      notifyListeners();
    }
  }

  void stopLogging() {
    _loggingState = LoggingState.stopped;
    notifyListeners();
  }

  void recordData(AcousticData data) {
    // Only persist to disk when local logging is actively recording
    if (_loggingState == LoggingState.logging) {
      _totalRowsLoggedOnDisk++;

      // Keep bounded display in UI table (max 999 rows)
      _liveTableRows.insert(0, data);
      if (_liveTableRows.length > AppConstants.maxVisibleTableRows) {
        _liveTableRows.removeLast();
      }

      // Write to SQLite asynchronously in background when DB is active
      if (_db != null) {
        _db?.insert('measurements', {
          'session_id': _currentSessionId ?? 'Default',
          'timestamp': data.timestamp.toIso8601String(),
          'elapsed_seconds': data.elapsedSeconds,
          'laf': data.laf,
          'las': data.las,
          'lcpeak': data.lcpeak,
          'lzpeak': data.lzpeak,
          'laeq': data.laeq,
          'lceq': data.lceq,
          'lzeq': data.lzeq,
          'spectrum': data.spectrum13Octave.join(','),
          'is_overload': data.isOverload ? 1 : 0,
          'is_simulated': data.isSimulated ? 1 : 0,
        });
      }

      notifyListeners();
    }
  }

  Future<List<Map<String, dynamic>>> fetchAllSessionRows(String sessionId) async {
    await initDatabase();
    return await _db?.query(
          'measurements',
          where: 'session_id = ?',
          whereArgs: [sessionId],
          orderBy: 'id ASC',
        ) ??
        [];
  }
}
