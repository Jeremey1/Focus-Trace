import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

import '../engine/cpt_engine.dart';
import '../models/cpt_trial_result.dart';
import '../models/session_record.dart';
import '../providers/session_provider.dart';
import '../services/focus_tone_service.dart';
import 'session_results_screen.dart';

class CptTestScreen extends StatefulWidget {
  final ProtocolTag protocolTag;
  final String notes;
  final int durationMinutes;
  final bool strictResponse;

  const CptTestScreen({
    super.key,
    required this.protocolTag,
    required this.notes,
    required this.durationMinutes,
    this.strictResponse = true,
  });

  @override
  State<CptTestScreen> createState() => _CptTestScreenState();
}

class _CptTestScreenState extends State<CptTestScreen> {
  static const Duration _letterDuration = Duration(milliseconds: 250);

  final CptEngine _engine = CptEngine();
  final Stopwatch _sessionWatch = Stopwatch();

  final List<CptTrialResult> _results = [];

  List<CptTrial> _trials = [];
  int _trialIndex = -1;
  String _currentLetter = '';
  bool _showStimulus = false;
  bool _trialResponded = false;
  bool _running = true;
  bool _saving = false;
  int? _countdownValue;
  DateTime? _trialStart;
  int _currentIsiMs = 1000;

  @override
  void initState() {
    super.initState();
    _trials = _engine.generateTrials(minutes: max(10, widget.durationMinutes));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startSessionWithIntro();
    });
  }

  Future<void> _startSessionWithIntro() async {
    final prefs = await SharedPreferences.getInstance();
    final seenIntro = prefs.getBool('seen_cpt_intro') ?? false;

    if (!seenIntro && mounted) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('How CPT Works'),
          content: const Text(
            'A single letter flashes briefly.\n\n'
            'Tap for every letter EXCEPT X.\n\n'
            'X is the no-go target. Random timing gaps test sustained attention and impulse control.\n\n'
            'Best signal for your experiment: compare long-gap performance on 40 Hz ON vs OFF days.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Start CPT'),
            ),
          ],
        ),
      );
      await prefs.setBool('seen_cpt_intro', true);
    }

    if (mounted && _running) {
      await _runStartCountdown();
    }

    if (mounted && _running) {
      _runSession();
    }
  }

  Future<void> _runStartCountdown() async {
    for (var c = 3; c >= 1; c--) {
      if (!mounted || !_running) return;
      setState(() => _countdownValue = c);
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    if (!mounted || !_running) return;
    setState(() => _countdownValue = null);
  }

  Future<void> _runSession() async {
    _sessionWatch.start();
    final maxMs = widget.durationMinutes * 60 * 1000;

    for (var i = 0; i < _trials.length; i++) {
      if (!mounted || !_running) return;
      if (_sessionWatch.elapsedMilliseconds >= maxMs) break;

      final trial = _trials[i];
      setState(() {
        _trialIndex = i;
        _currentLetter = trial.letter;
        _showStimulus = true;
        _trialResponded = false;
        _trialStart = DateTime.now();
        _currentIsiMs = trial.isiMs;
      });

      await Future<void>.delayed(_letterDuration);
      if (!mounted || !_running) return;
      setState(() => _showStimulus = false);

      await Future<void>.delayed(Duration(milliseconds: trial.isiMs));

      final responded = _trialResponded;
      final rt = responded && _trialStart != null
          ? DateTime.now().difference(_trialStart!).inMilliseconds.toDouble()
          : null;

      _results.add(
        CptTrialResult(
          sessionId: 0,
          trialIndex: i,
          stimulusLetter: trial.letter,
          isTarget: trial.isTarget,
          responded: responded,
          reactionTimeMs: rt,
          isiMs: trial.isiMs,
        ),
      );
    }

    await _finishSession();
  }

  void _onTapResponse() {
    if (widget.strictResponse && !_showStimulus) return;
    if (_trialResponded) return;
    setState(() => _trialResponded = true);
  }

  Future<void> _finishSession() async {
    if (!mounted || _saving) return;
    _saving = true;
    await HapticFeedback.mediumImpact();
    await SystemSound.play(SystemSoundType.alert);

    var omissions = 0;
    var commissions = 0;
    var correct = 0;
    final rts = <double>[];

    for (final trial in _results) {
      if (!trial.isTarget && trial.responded) {
        correct++;
        if (trial.reactionTimeMs != null) rts.add(trial.reactionTimeMs!);
      } else if (!trial.isTarget && !trial.responded) {
        omissions++;
      } else if (trial.isTarget && trial.responded) {
        commissions++;
      } else {
        correct++;
      }
    }

    final accuracy = _results.isEmpty ? 0.0 : (correct / _results.length) * 100.0;
    final mean = rts.isEmpty ? 0.0 : rts.reduce((a, b) => a + b) / rts.length;
    final variance = rts.length < 2
      ? 0.0
      : rts.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) / rts.length;
    final rtv = sqrt(variance);

    final session = SessionRecord(
      startedAt: DateTime.now(),
      testType: TestType.cpt,
      protocolTag: widget.protocolTag,
      notes: widget.notes,
      excluded: false,
      nbackStartN: 0,
      nbackPeakN: 0,
      accuracyPct: accuracy,
      omissions: omissions,
      commissions: commissions,
      meanRtMs: mean,
      rtvMs: rtv,
    );

    if (!mounted) return;
    final provider = context.read<SessionProvider>();
    final id = await provider.saveCptSession(session: session, trials: _results);
    final withId = _results
        .map(
          (r) => CptTrialResult(
            sessionId: id,
            trialIndex: r.trialIndex,
            stimulusLetter: r.stimulusLetter,
            isTarget: r.isTarget,
            responded: r.responded,
            reactionTimeMs: r.reactionTimeMs,
            isiMs: r.isiMs,
          ),
        )
        .toList();
    final summaries = provider.summarizeIsi(withId);

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => SessionResultsScreen(
          session: session.copyWith(id: id),
          cptTrials: withId,
          cptIsiSummaries: summaries,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxMs = widget.durationMinutes * 60 * 1000;
    final progress = (_sessionWatch.elapsedMilliseconds / maxMs).clamp(0.0, 1.0);
    final tone = context.watch<FocusToneService>();

    return Scaffold(
      appBar: AppBar(
        title: Text('CPT • ${widget.durationMinutes} min'),
        actions: [
          IconButton(
            tooltip: tone.isPlaying ? 'Stop 40 Hz left click' : 'Start 40 Hz left click',
            onPressed: (_saving || !tone.available) ? null : tone.toggle,
            icon: Icon(tone.isPlaying ? Icons.hearing : Icons.hearing_disabled),
          ),
          IconButton(
            onPressed: _saving
                ? null
                : () {
                    _running = false;
                    Navigator.of(context).pop();
                  },
            icon: const Icon(Icons.close),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 8),
            Text('Trial ${_trialIndex + 1} • ISI $_currentIsiMs ms'),
            if (widget.strictResponse)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Strict mode: taps only count while letter is visible.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 16),
            Expanded(
              child: Center(
                child: _countdownValue != null
                    ? Text(
                        '$_countdownValue',
                        style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          fontSize: 110,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 120),
                      child: _showStimulus
                          ? Text(
                              _currentLetter,
                              key: ValueKey<String>('ltr$_trialIndex'),
                              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                                fontSize: 90,
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          : Text(
                              '+',
                              key: ValueKey<String>('blank$_trialIndex'),
                              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                                fontSize: 72,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: 132,
                      height: 132,
                      child: GestureDetector(
                        onTapDown: _saving ? null : (_) => _onTapResponse(),
                        child: ElevatedButton(
                          onPressed: _saving ? null : _onTapResponse,
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _trialResponded ? Icons.check_circle : Icons.touch_app,
                                size: 34,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _trialResponded ? 'RECORDED' : 'TAP',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Text(
              'Tap for every letter except X',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (_saving) const Padding(
              padding: EdgeInsets.only(top: 12),
              child: CircularProgressIndicator(),
            ),
          ],
        ),
      ),
    );
  }
}
