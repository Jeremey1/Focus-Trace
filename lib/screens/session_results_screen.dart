import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/cpt_trial_result.dart';
import '../models/session_record.dart';
import '../providers/session_provider.dart';
import '../services/export_service.dart';

class StoredSessionResultsScreen extends StatelessWidget {
  final SessionRecord session;

  const StoredSessionResultsScreen({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_StoredSessionPayload>(
      future: _load(context),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final payload = snapshot.data!;
        return SessionResultsScreen(
          session: session,
          nbackBlocks: payload.nbackBlocks,
          cptTrials: payload.cptTrials,
          cptIsiSummaries: payload.cptIsiSummaries,
        );
      },
    );
  }

  Future<_StoredSessionPayload> _load(BuildContext context) async {
    final provider = context.read<SessionProvider>();
    final nbackBlocks = session.testType == TestType.nback
        ? await provider.loadBlocksForSession(session.id!)
        : <NBackBlockResult>[];
    final cptTrials = session.testType == TestType.cpt
        ? await provider.loadCptTrialsForSession(session.id!)
        : <CptTrialResult>[];
    final cptIsiSummaries = cptTrials.isEmpty ? <CptIsiSummary>[] : provider.summarizeIsi(cptTrials);
    return _StoredSessionPayload(
      nbackBlocks: nbackBlocks,
      cptTrials: cptTrials,
      cptIsiSummaries: cptIsiSummaries,
    );
  }
}

class _StoredSessionPayload {
  final List<NBackBlockResult> nbackBlocks;
  final List<CptTrialResult> cptTrials;
  final List<CptIsiSummary> cptIsiSummaries;

  const _StoredSessionPayload({
    required this.nbackBlocks,
    required this.cptTrials,
    required this.cptIsiSummaries,
  });
}

class SessionResultsScreen extends StatelessWidget {
  final SessionRecord session;
  final List<NBackBlockResult> nbackBlocks;
  final List<CptTrialResult> cptTrials;
  final List<CptIsiSummary> cptIsiSummaries;

  const SessionResultsScreen({
    super.key,
    required this.session,
    this.nbackBlocks = const [],
    this.cptTrials = const [],
    this.cptIsiSummaries = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Session Results')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${session.testType.name.toUpperCase()} • ${session.protocolTag.name}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  _MetricLine(label: 'Accuracy', value: '${session.accuracyPct.toStringAsFixed(1)}%'),
                  _MetricLine(label: 'Omissions', value: '${session.omissions}'),
                  _MetricLine(label: 'Commissions', value: '${session.commissions}'),
                  _MetricLine(label: 'Mean RT', value: '${session.meanRtMs.toStringAsFixed(1)} ms'),
                  _MetricLine(label: 'RT Variability', value: '${session.rtvMs.toStringAsFixed(1)} ms'),
                  if (session.testType == TestType.nback)
                    _MetricLine(label: 'N Level', value: 'Start ${session.nbackStartN} → Peak ${session.nbackPeakN}'),
                ],
              ),
            ),
          ),
          if (nbackBlocks.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('N-Back Blocks', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            ...nbackBlocks.map(
              (b) => Card(
                child: ListTile(
                  title: Text('Block ${b.blockIndex + 1} • N=${b.nLevel}'),
                  subtitle: Text('Acc ${b.accuracyPct.toStringAsFixed(1)}% • O ${b.omissions} • C ${b.commissions} • RTV ${b.rtvMs.toStringAsFixed(1)} ms'),
                ),
              ),
            ),
          ],
          if (cptIsiSummaries.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('CPT ISI Breakdown', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            ...cptIsiSummaries.map(
              (s) => Card(
                child: ListTile(
                  title: Text(s.isiBin.replaceAll('_', ' ')),
                  subtitle: Text('O ${s.omissions} • C ${s.commissions} • Mean RT ${s.meanRtMs.toStringAsFixed(1)} • RTV ${s.rtvMs.toStringAsFixed(1)}'),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => ExportService.shareCsv(
              session: session,
              nbackBlocks: nbackBlocks,
              cptTrials: cptTrials,
            ),
            icon: const Icon(Icons.table_chart),
            label: const Text('Export CSV'),
          ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed: () => ExportService.sharePdf(
              session: session,
              nbackBlocks: nbackBlocks,
              cptTrials: cptTrials,
            ),
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Export PDF'),
          ),
        ],
      ),
    );
  }
}

class _MetricLine extends StatelessWidget {
  final String label;
  final String value;

  const _MetricLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
