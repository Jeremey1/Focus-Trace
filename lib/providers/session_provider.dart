import 'package:flutter/foundation.dart';

import '../engine/cpt_engine.dart';
import '../models/cpt_trial_result.dart';
import '../models/session_record.dart';
import '../services/database_service.dart';

class SessionProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService.instance;
  final CptEngine _cptEngine = CptEngine();

  List<SessionRecord> _sessions = [];
  bool _loading = false;

  List<SessionRecord> get sessions => _sessions;
  List<SessionRecord> get activeSessions => _sessions.where((s) => !s.excluded).toList();
  bool get loading => _loading;

  Future<void> loadHistory() async {
    _loading = true;
    notifyListeners();
    try {
      _sessions = await _db.loadSessions();
    } catch (_) {
      // Avoid blocking the home screen if DB init/query fails.
      _sessions = [];
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<int> saveNBackSession({
    required SessionRecord session,
    required List<NBackBlockResult> blocks,
  }) async {
    final id = await _db.insertSession(session);
    await _db.insertNBackBlocks(id, blocks);
    await loadHistory();
    return id;
  }

  Future<int> saveCptSession({
    required SessionRecord session,
    required List<CptTrialResult> trials,
  }) async {
    final id = await _db.insertSession(session);
    final withId = trials
        .map(
          (trial) => CptTrialResult(
            sessionId: id,
            trialIndex: trial.trialIndex,
            stimulusLetter: trial.stimulusLetter,
            isTarget: trial.isTarget,
            responded: trial.responded,
            reactionTimeMs: trial.reactionTimeMs,
            isiMs: trial.isiMs,
          ),
        )
        .toList();
    await _db.insertCptTrials(withId);
    await loadHistory();
    return id;
  }

  Future<List<NBackBlockResult>> loadBlocksForSession(int sessionId) {
    return _db.loadNBackBlocks(sessionId);
  }

  Future<List<CptTrialResult>> loadCptTrialsForSession(int sessionId) {
    return _db.loadCptTrials(sessionId);
  }

  List<CptIsiSummary> summarizeIsi(List<CptTrialResult> trials) {
    return _cptEngine.summarizeByIsi(trials);
  }

  Future<void> setSessionExcluded(int sessionId, bool excluded) async {
    await _db.setSessionExcluded(sessionId, excluded);
    await loadHistory();
  }

  Future<void> deleteSession(int sessionId) async {
    await _db.deleteSession(sessionId);
    await loadHistory();
  }

  Future<void> clearAllData() async {
    await _db.clearAllData();
    await loadHistory();
  }
}
