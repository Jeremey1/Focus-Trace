import 'dart:math';

import '../models/cpt_trial_result.dart';

class CptTrial {
  final String letter;
  final bool isTarget;
  final int isiMs;

  const CptTrial({required this.letter, required this.isTarget, required this.isiMs});
}

class CptEngine {
  final Random _rng = Random();

  List<CptTrial> generateTrials({required int minutes}) {
    const nonTargetLetters = 'ABCDEFGHIJKLMNOPQRSTUVWYZ';
    const minIsiMs = 1000;
    const maxIsiMs = 4000;

    final estimatedTrials = max(80, (minutes * 60 / 2.7).round());
    final trials = <CptTrial>[];

    for (var i = 0; i < estimatedTrials; i++) {
      final isTarget = _rng.nextDouble() < 0.18;
      final letter = isTarget
          ? 'X'
          : nonTargetLetters[_rng.nextInt(nonTargetLetters.length)];
      final isi = minIsiMs + _rng.nextInt(maxIsiMs - minIsiMs + 1);
      trials.add(CptTrial(letter: letter, isTarget: isTarget, isiMs: isi));
    }
    return trials;
  }

  List<CptIsiSummary> summarizeByIsi(List<CptTrialResult> trials) {
    final bins = <String, List<CptTrialResult>>{
      'short_1_to_2s': [],
      'medium_2_to_3s': [],
      'long_3_to_4s': [],
    };

    for (final trial in trials) {
      bins[trial.isiBin]!.add(trial);
    }

    return bins.entries.map((entry) {
      var omissions = 0;
      var commissions = 0;
      final rts = <double>[];
      for (final trial in entry.value) {
        if (!trial.isTarget && !trial.responded) omissions++;
        if (trial.isTarget && trial.responded) commissions++;
        if (!trial.isTarget && trial.responded && trial.reactionTimeMs != null) {
          rts.add(trial.reactionTimeMs!);
        }
      }
      final mean = rts.isEmpty ? 0.0 : rts.reduce((a, b) => a + b) / rts.length;
      final variance = rts.length < 2
          ? 0.0
          : rts.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) / rts.length;
      return CptIsiSummary(
        isiBin: entry.key,
        omissions: omissions,
        commissions: commissions,
        meanRtMs: mean,
        rtvMs: sqrt(variance),
      );
    }).toList();
  }
}
