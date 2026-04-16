import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/session_record.dart';
import '../providers/session_provider.dart';
import 'session_results_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  TestType? _filter;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SessionProvider>();
    final chartSessions = provider.activeSessions;
    final sessions = _filter == null
        ? provider.sessions
        : provider.sessions.where((s) => s.testType == _filter).toList();
    final filteredChartSessions = _filter == null
        ? chartSessions
        : chartSessions.where((s) => s.testType == _filter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('History & Trends'),
        actions: [
          IconButton(
            tooltip: 'Clear all data',
            onPressed: () => _confirmClearAll(context),
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<TestType?>(
            segments: const [
              ButtonSegment<TestType?>(value: null, label: Text('All')),
              ButtonSegment<TestType?>(value: TestType.nback, label: Text('N-Back')),
              ButtonSegment<TestType?>(value: TestType.cpt, label: Text('CPT')),
            ],
            selected: {_filter},
            onSelectionChanged: (values) => setState(() => _filter = values.first),
          ),
          const SizedBox(height: 16),
          _MetricChart(
            title: 'Accuracy %',
            points: filteredChartSessions
                .asMap()
                .entries
                .map((e) => FlSpot(e.key.toDouble(), e.value.accuracyPct))
                .toList()
                .reversed
                .toList(),
          ),
          const SizedBox(height: 14),
          _MetricChart(
            title: 'RT Variability (ms)',
            points: filteredChartSessions
                .asMap()
                .entries
                .map((e) => FlSpot(e.key.toDouble(), e.value.rtvMs))
                .toList()
                .reversed
                .toList(),
          ),
          if (filteredChartSessions.any((s) => s.testType == TestType.nback)) ...[
            const SizedBox(height: 14),
            _MetricChart(
              title: 'Peak N Level',
              points: filteredChartSessions
                  .where((s) => s.testType == TestType.nback)
                  .toList()
                  .asMap()
                  .entries
                  .map((e) => FlSpot(e.key.toDouble(), e.value.nbackPeakN.toDouble()))
                  .toList()
                  .reversed
                  .toList(),
            ),
          ],
          const SizedBox(height: 16),
          ...sessions.map(
            (s) => Card(
              child: ListTile(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => StoredSessionResultsScreen(session: s),
                    ),
                  );
                },
                title: Text('${s.testType.name.toUpperCase()} • ${s.protocolTag.name}'),
                subtitle: Text(
                  s.excluded
                      ? 'Excluded from trends • Acc ${s.accuracyPct.toStringAsFixed(1)}% • O ${s.omissions} • C ${s.commissions}'
                      : 'Acc ${s.accuracyPct.toStringAsFixed(1)}% • O ${s.omissions} • C ${s.commissions} • RTV ${s.rtvMs.toStringAsFixed(1)} ms',
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) => _handleSessionAction(context, s, value),
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'view', child: Text('Open Results')),
                    PopupMenuItem(
                      value: s.excluded ? 'include' : 'exclude',
                      child: Text(s.excluded ? 'Include in Trends' : 'Exclude from Trends'),
                    ),
                    const PopupMenuItem(value: 'delete', child: Text('Delete Session')),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSessionAction(BuildContext context, SessionRecord session, String value) async {
    final provider = context.read<SessionProvider>();
    if (value == 'view') {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => StoredSessionResultsScreen(session: session)),
      );
      return;
    }

    if (value == 'exclude' || value == 'include') {
      await provider.setSessionExcluded(session.id!, value == 'exclude');
      return;
    }

    if (value == 'delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete session?'),
          content: const Text('This permanently removes the session and its detailed data.'),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Delete')),
          ],
        ),
      );
      if (confirmed == true) {
        await provider.deleteSession(session.id!);
      }
    }
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final provider = context.read<SessionProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all data?'),
        content: const Text('This removes all saved sessions, results, and raw trial data.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Clear All')),
        ],
      ),
    );
    if (confirmed == true) {
      await provider.clearAllData();
    }
  }
}

class _MetricChart extends StatelessWidget {
  final String title;
  final List<FlSpot> points;

  const _MetricChart({required this.title, required this.points});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SizedBox(
              height: 180,
              child: points.isEmpty
                  ? const Center(child: Text('No data yet'))
                  : LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: true),
                        borderData: FlBorderData(show: false),
                        titlesData: const FlTitlesData(
                          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: points,
                            isCurved: true,
                            barWidth: 3,
                            dotData: const FlDotData(show: true),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
