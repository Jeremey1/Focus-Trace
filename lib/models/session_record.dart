enum TestType { nback, cpt }

enum ProtocolTag { on40Hz, off40Hz, other }

class SessionRecord {
  final int? id;
  final DateTime startedAt;
  final TestType testType;
  final ProtocolTag protocolTag;
  final String notes;
  final bool excluded;
  final int nbackStartN;
  final int nbackPeakN;
  final double accuracyPct;
  final int omissions;
  final int commissions;
  final double meanRtMs;
  final double rtvMs;

  const SessionRecord({
    this.id,
    required this.startedAt,
    required this.testType,
    required this.protocolTag,
    required this.notes,
    required this.excluded,
    required this.nbackStartN,
    required this.nbackPeakN,
    required this.accuracyPct,
    required this.omissions,
    required this.commissions,
    required this.meanRtMs,
    required this.rtvMs,
  });

  SessionRecord copyWith({
    int? id,
    DateTime? startedAt,
    TestType? testType,
    ProtocolTag? protocolTag,
    String? notes,
    bool? excluded,
    int? nbackStartN,
    int? nbackPeakN,
    double? accuracyPct,
    int? omissions,
    int? commissions,
    double? meanRtMs,
    double? rtvMs,
  }) {
    return SessionRecord(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      testType: testType ?? this.testType,
      protocolTag: protocolTag ?? this.protocolTag,
      notes: notes ?? this.notes,
      excluded: excluded ?? this.excluded,
      nbackStartN: nbackStartN ?? this.nbackStartN,
      nbackPeakN: nbackPeakN ?? this.nbackPeakN,
      accuracyPct: accuracyPct ?? this.accuracyPct,
      omissions: omissions ?? this.omissions,
      commissions: commissions ?? this.commissions,
      meanRtMs: meanRtMs ?? this.meanRtMs,
      rtvMs: rtvMs ?? this.rtvMs,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'started_at': startedAt.toIso8601String(),
      'test_type': testType.name,
      'protocol_tag': protocolTag.name,
      'notes': notes,
      'excluded': excluded ? 1 : 0,
      'nback_start_n': nbackStartN,
      'nback_peak_n': nbackPeakN,
      'accuracy_pct': accuracyPct,
      'omissions': omissions,
      'commissions': commissions,
      'mean_rt_ms': meanRtMs,
      'rtv_ms': rtvMs,
    };
  }

  factory SessionRecord.fromMap(Map<String, Object?> map) {
    return SessionRecord(
      id: map['id'] as int?,
      startedAt: DateTime.parse(map['started_at'] as String),
      testType: TestType.values.byName(map['test_type'] as String),
      protocolTag: ProtocolTag.values.byName(map['protocol_tag'] as String),
      notes: (map['notes'] as String?) ?? '',
      excluded: ((map['excluded'] as num?) ?? 0).toInt() == 1,
      nbackStartN: ((map['nback_start_n'] as num?) ?? 0).toInt(),
      nbackPeakN: ((map['nback_peak_n'] as num?) ?? 0).toInt(),
      accuracyPct: ((map['accuracy_pct'] as num?) ?? 0).toDouble(),
      omissions: ((map['omissions'] as num?) ?? 0).toInt(),
      commissions: ((map['commissions'] as num?) ?? 0).toInt(),
      meanRtMs: ((map['mean_rt_ms'] as num?) ?? 0).toDouble(),
      rtvMs: ((map['rtv_ms'] as num?) ?? 0).toDouble(),
    );
  }
}

class NBackBlockResult {
  final int blockIndex;
  final int nLevel;
  final int hits;
  final int targets;
  final int nonTargets;
  final int omissions;
  final int commissions;
  final double accuracyPct;
  final double meanRtMs;
  final double rtvMs;

  const NBackBlockResult({
    required this.blockIndex,
    required this.nLevel,
    required this.hits,
    required this.targets,
    required this.nonTargets,
    required this.omissions,
    required this.commissions,
    required this.accuracyPct,
    required this.meanRtMs,
    required this.rtvMs,
  });

  Map<String, Object?> toMap(int sessionId) {
    return {
      'session_id': sessionId,
      'block_index': blockIndex,
      'n_level': nLevel,
      'hits': hits,
      'targets': targets,
      'non_targets': nonTargets,
      'omissions': omissions,
      'commissions': commissions,
      'accuracy_pct': accuracyPct,
      'mean_rt_ms': meanRtMs,
      'rtv_ms': rtvMs,
    };
  }

  factory NBackBlockResult.fromMap(Map<String, Object?> map) {
    return NBackBlockResult(
      blockIndex: (map['block_index'] as num).toInt(),
      nLevel: (map['n_level'] as num).toInt(),
      hits: (map['hits'] as num).toInt(),
      targets: (map['targets'] as num).toInt(),
      nonTargets: (map['non_targets'] as num).toInt(),
      omissions: (map['omissions'] as num).toInt(),
      commissions: (map['commissions'] as num).toInt(),
      accuracyPct: (map['accuracy_pct'] as num).toDouble(),
      meanRtMs: (map['mean_rt_ms'] as num).toDouble(),
      rtvMs: (map['rtv_ms'] as num).toDouble(),
    );
  }
}
