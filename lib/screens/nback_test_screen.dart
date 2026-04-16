import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

import '../engine/nback_engine.dart';
import '../models/session_record.dart';
import '../providers/session_provider.dart';
import '../services/focus_tone_service.dart';
import 'session_results_screen.dart';

class NBackTestScreen extends StatefulWidget {
  final ProtocolTag protocolTag;
  final String notes;
  final int startN;
  final bool adaptiveMode;

  const NBackTestScreen({
    super.key,
    required this.protocolTag,
    required this.notes,
    this.startN = 2,
    this.adaptiveMode = true,
  });

  @override
  State<NBackTestScreen> createState() => _NBackTestScreenState();
}

class _NBackTestScreenState extends State<NBackTestScreen> {
  static const int _totalBlocks = 3;
  static const Duration _stimulusDuration = Duration(milliseconds: 2000);
  static const Duration _isiDuration = Duration(milliseconds: 500);

  final NBackEngine _engine = NBackEngine();

  final List<NBackBlockResult> _blocks = [];
  List<String> _sequence = [];
  Map<int, NBackTrialResponse> _responses = {};

  int _currentBlock = 0;
  int _currentN = 2;
  int _peakN = 2;
  int _trialIndex = -1;
  String _currentLetter = '';
  bool _showStimulus = false;
  bool _running = true;
  bool _saving = false;
  int? _countdownValue;

  DateTime? _trialStart;
  bool _trialResponded = false;

  @override
  void initState() {
    super.initState();
    _currentN = widget.startN;
    _peakN = widget.startN;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startSessionWithIntro();
    });
  }

  Future<void> _startSessionWithIntro() async {
    final prefs = await SharedPreferences.getInstance();
    final seenIntro = prefs.getBool('seen_nback_intro') ?? false;

    if (!seenIntro && mounted) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('How N-Back Works'),
          content: const Text(
            'You will see one letter at a time.\n\n'
            'Tap MATCH only when the current letter matches the one N steps back.\n\n'
            'In Adaptive mode, accuracy >= 90% increases difficulty and accuracy < 50% lowers it.\n\n'
            'Tip: Keep Do Not Disturb ON to reduce distractions, and enable "Override DND for Tone" in Settings if needed.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Start N-Back'),
            ),
          ],
        ),
      );
      await prefs.setBool('seen_nback_intro', true);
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
    for (var block = 0; block < _totalBlocks; block++) {
      if (!mounted) return;
      _currentBlock = block;
      _sequence = _engine.generateSequence(length: 22 + _currentN, n: _currentN);
      _responses = {};

      for (var i = 0; i < _sequence.length; i++) {
        if (!mounted || !_running) return;
        setState(() {
          _trialIndex = i;
          _currentLetter = _sequence[i];
          _showStimulus = true;
          _trialStart = DateTime.now();
          _trialResponded = false;
        });

        await Future<void>.delayed(_stimulusDuration);
        if (!mounted || !_running) return;

        setState(() {
          _showStimulus = false;
        });
        await Future<void>.delayed(_isiDuration);
      }

      final result = _engine.scoreBlock(
        blockIndex: block,
        sequence: _sequence,
        n: _currentN,
        responses: _responses,
      );
      _blocks.add(result);
      final completedN = _currentN;
      if (widget.adaptiveMode) {
        _currentN = _engine.nextNLevel(_currentN, result.accuracyPct);
      }
      if (_currentN > _peakN) _peakN = _currentN;

      if (mounted && block < _totalBlocks - 1) {
        await _playTransitionCue(
          fromN: completedN,
          toN: _currentN,
          increased: _currentN > completedN,
        );
      }
    }

    await _finishSession();
  }

  Future<void> _playTransitionCue({
    required int fromN,
    required int toN,
    required bool increased,
  }) async {
    // Strong fallback vibration pattern for Android devices where lightImpact is subtle.
    await HapticFeedback.vibrate();
    await Future<void>.delayed(const Duration(milliseconds: 120));
    await HapticFeedback.vibrate();
    await SystemSound.play(SystemSoundType.click);

    if (!mounted) return;
    final levelMessage = toN == fromN
        ? 'Next block: stay at $toN-back'
        : (increased
            ? 'Level up: $fromN-back -> $toN-back'
            : 'Level down: $fromN-back -> $toN-back');
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(levelMessage),
          duration: const Duration(milliseconds: 1400),
          behavior: SnackBarBehavior.floating,
        ),
      );

    await Future<void>.delayed(const Duration(milliseconds: 650));
  }

  Future<void> _playFinishCue() async {
    await HapticFeedback.mediumImpact();
    await SystemSound.play(SystemSoundType.alert);
  }

  void _onMatchPressed() {
    if (!_showStimulus || _trialResponded || _trialIndex < 0 || _trialStart == null) return;
    final rt = DateTime.now().difference(_trialStart!).inMilliseconds.toDouble();
    _responses[_trialIndex] = NBackTrialResponse(responded: true, reactionTimeMs: rt);
    setState(() => _trialResponded = true);
  }

  Future<void> _finishSession() async {
    if (_saving || !mounted) return;
    setState(() => _saving = true);
    await _playFinishCue();

    final totalTargets = _blocks.fold<int>(0, (p, b) => p + b.targets);
    final totalNonTargets = _blocks.fold<int>(0, (p, b) => p + b.nonTargets);
    final totalHits = _blocks.fold<int>(0, (p, b) => p + b.hits);
    final omissions = _blocks.fold<int>(0, (p, b) => p + b.omissions);
    final commissions = _blocks.fold<int>(0, (p, b) => p + b.commissions);

    final judged = totalTargets + totalNonTargets;
    final correct = totalHits + (totalNonTargets - commissions);
    final accuracyPct = judged == 0 ? 0.0 : (correct / judged) * 100.0;

    final meanRt = _blocks.where((b) => b.meanRtMs > 0).isEmpty
        ? 0.0
        : _blocks.where((b) => b.meanRtMs > 0).map((b) => b.meanRtMs).reduce((a, b) => a + b) /
            _blocks.where((b) => b.meanRtMs > 0).length;

    final rtv = _blocks.where((b) => b.rtvMs > 0).isEmpty
        ? 0.0
        : _blocks.where((b) => b.rtvMs > 0).map((b) => b.rtvMs).reduce((a, b) => a + b) /
            _blocks.where((b) => b.rtvMs > 0).length;

    final session = SessionRecord(
      startedAt: DateTime.now(),
      testType: TestType.nback,
      protocolTag: widget.protocolTag,
      notes: widget.notes,
      excluded: false,
      nbackStartN: widget.startN,
      nbackPeakN: _peakN,
      accuracyPct: accuracyPct,
      omissions: omissions,
      commissions: commissions,
      meanRtMs: meanRt,
      rtvMs: rtv,
    );

    if (!mounted) return;
    final provider = context.read<SessionProvider>();
    final id = await provider.saveNBackSession(session: session, blocks: _blocks);
    final saved = session.copyWith(id: id);

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => SessionResultsScreen(
          session: saved,
          nbackBlocks: _blocks,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tone = context.watch<FocusToneService>();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.adaptiveMode
            ? 'N-Back Adaptive • Block ${_currentBlock + 1}/$_totalBlocks'
            : 'N-Back ${widget.startN}-Back • Block ${_currentBlock + 1}/$_totalBlocks'),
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
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.adaptiveMode ? 'Mode: Adaptive' : 'Mode: Fixed ${widget.startN}-Back',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Current Level',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        Text(
                          '$_currentN-back',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Peak',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        Text(
                          '$_peakN-back',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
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
                      duration: const Duration(milliseconds: 160),
                      child: _showStimulus
                          ? Text(
                              _currentLetter,
                              key: ValueKey<String>(_currentLetter + _trialIndex.toString()),
                              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                                fontSize: (Theme.of(context).textTheme.displayLarge?.fontSize ?? 56) * 2,
                              ),
                            )
                          : Text(
                              '+',
                              key: ValueKey<String>('blank$_trialIndex'),
                              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                                fontSize: (Theme.of(context).textTheme.displayMedium?.fontSize ?? 45) * 2,
                              ),
                            ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: 132,
                      height: 132,
                      child: ElevatedButton(
                        onPressed: (_saving || !_showStimulus) ? null : _onMatchPressed,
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
                              _trialResponded ? 'RECORDED' : 'MATCH',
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
                  ],
                ),
              ),
            ),
            Text(
              'Tap MATCH if this letter matches the one $_currentN steps back.',
              textAlign: TextAlign.center,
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
