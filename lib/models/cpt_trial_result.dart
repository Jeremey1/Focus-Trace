class CptTrialResult {
  final int? id;
  final int sessionId;
  final int trialIndex;
  final String stimulusLetter;
  final bool isTarget;
  final bool responded;
  final double? reactionTimeMs;
  final int isiMs;

  const CptTrialResult({
    this.id,
    required this.sessionId,
    required this.trialIndex,
    required this.stimulusLetter,
    required this.isTarget,
    required this.responded,
    required this.reactionTimeMs,
    required this.isiMs,
  });

  String get isiBin {
    if (isiMs < 2000) return 'short_1_to_2s';
    if (isiMs < 3000) return 'medium_2_to_3s';
    return 'long_3_to_4s';
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'session_id': sessionId,
      'trial_index': trialIndex,
      'stimulus_letter': stimulusLetter,
      'is_target': isTarget ? 1 : 0,
      'responded': responded ? 1 : 0,
      'reaction_time_ms': reactionTimeMs,
      'isi_ms': isiMs,
    };
  }

  factory CptTrialResult.fromMap(Map<String, Object?> map) {
    return CptTrialResult(
      id: map['id'] as int?,
      sessionId: (map['session_id'] as num).toInt(),
      trialIndex: (map['trial_index'] as num).toInt(),
      stimulusLetter: map['stimulus_letter'] as String,
      isTarget: ((map['is_target'] as num?) ?? 0).toInt() == 1,
      responded: ((map['responded'] as num?) ?? 0).toInt() == 1,
      reactionTimeMs: (map['reaction_time_ms'] as num?)?.toDouble(),
      isiMs: (map['isi_ms'] as num).toInt(),
    );
  }
}

class CptIsiSummary {
  final String isiBin;
  final int omissions;
  final int commissions;
  final double meanRtMs;
  final double rtvMs;

  const CptIsiSummary({
    required this.isiBin,
    required this.omissions,
    required this.commissions,
    required this.meanRtMs,
    required this.rtvMs,
  });
}
