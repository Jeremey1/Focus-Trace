import 'dart:math';

import '../models/session_record.dart';

class NBackTrialResponse {
  final bool responded;
  final double? reactionTimeMs;

  const NBackTrialResponse({required this.responded, required this.reactionTimeMs});
}

class NBackEngine {
  final Random _rng = Random();

  List<String> generateSequence({
    required int length,
    required int n,
    double matchProbability = 0.33,
  }) {
    const letters = 'ABCDEFGH';
    final seq = <String>[];
    for (var i = 0; i < length; i++) {
      if (i < n) {
        seq.add(letters[_rng.nextInt(letters.length)]);
        continue;
      }
      final shouldMatch = _rng.nextDouble() < matchProbability;
      if (shouldMatch) {
        seq.add(seq[i - n]);
      } else {
        var choice = letters[_rng.nextInt(letters.length)];
        if (choice == seq[i - n]) {
          choice = letters[(letters.indexOf(choice) + 1) % letters.length];
        }
        seq.add(choice);
      }
    }
    return seq;
  }

  NBackBlockResult scoreBlock({
    required int blockIndex,
    required List<String> sequence,
    required int n,
    required Map<int, NBackTrialResponse> responses,
  }) {
    var targets = 0;
    var nonTargets = 0;
    var hits = 0;
    var omissions = 0;
    var commissions = 0;
    final hitRts = <double>[];

    for (var i = n; i < sequence.length; i++) {
      final isTarget = sequence[i] == sequence[i - n];
      final response = responses[i];
      final responded = response?.responded ?? false;
      if (isTarget) {
        targets++;
        if (responded) {
          hits++;
          if (response?.reactionTimeMs != null) {
            hitRts.add(response!.reactionTimeMs!);
          }
        } else {
          omissions++;
        }
      } else {
        nonTargets++;
        if (responded) {
          commissions++;
        }
      }
    }

    final totalJudged = targets + nonTargets;
    final accuracy = totalJudged == 0
        ? 0.0
        : ((hits + (nonTargets - commissions)) / totalJudged) * 100.0;

    final meanRt = hitRts.isEmpty
        ? 0.0
        : hitRts.reduce((a, b) => a + b) / hitRts.length;
    final rtv = _stdDev(hitRts, meanRt);

    return NBackBlockResult(
      blockIndex: blockIndex,
      nLevel: n,
      hits: hits,
      targets: targets,
      nonTargets: nonTargets,
      omissions: omissions,
      commissions: commissions,
      accuracyPct: accuracy,
      meanRtMs: meanRt,
      rtvMs: rtv,
    );
  }

  int nextNLevel(int currentN, double blockAccuracyPct) {
    if (blockAccuracyPct >= 90.0) {
      return min(6, currentN + 1);
    }
    if (blockAccuracyPct < 50.0) {
      return max(1, currentN - 1);
    }
    return currentN;
  }

  double _stdDev(List<double> values, double mean) {
    if (values.length < 2) return 0.0;
    final variance = values
            .map((v) => (v - mean) * (v - mean))
            .reduce((a, b) => a + b) /
        values.length;
    return sqrt(variance);
  }
}
