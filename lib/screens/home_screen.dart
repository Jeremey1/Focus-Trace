import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/session_record.dart';
import '../providers/session_provider.dart';
import '../services/focus_tone_service.dart';
import 'guide_screen.dart';
import 'history_screen.dart';
import 'pre_session_screen.dart';
import 'settings_screen.dart';
import 'session_results_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SessionProvider>().loadHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SessionProvider>();
    final tone = context.watch<FocusToneService>();
    final recent = provider.activeSessions.take(5).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('FocusTrace'),
        actions: [
          IconButton(
            tooltip: 'Guide',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const GuideScreen()),
              );
            },
            icon: const Icon(Icons.help_outline),
          ),
          IconButton(
            tooltip: 'History',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              );
            },
            icon: const Icon(Icons.insights),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'TRAIN FOCUS\nTRACK CHANGE',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.05,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Use adaptive N-Back and CPT, tag 40 Hz ON/OFF sessions, and compare trends over time.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(tone.isPlaying ? Icons.hearing : Icons.hearing_disabled, size: 20),
                      const SizedBox(width: 8),
                      Text('40 Hz Left Click', style: Theme.of(context).textTheme.titleMedium),
                      const Spacer(),
                      Switch.adaptive(
                        value: tone.isPlaying,
                        onChanged: tone.available ? (_) => tone.toggle() : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tone.available
                        ? 'Quick toggle. Left speaker only. Tries to mix with Spotify.'
                        : (tone.lastError ?? 'Audio unavailable on this target.'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.volume_down, size: 18),
                      Expanded(
                        child: Slider(
                          value: tone.volume,
                          min: 0.05,
                          max: 1.0,
                          divisions: 19,
                          onChanged: tone.available ? tone.setVolume : null,
                        ),
                      ),
                      const Icon(Icons.volume_up, size: 18),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Start a Session'),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PreSessionScreen(testType: TestType.nback),
                        ),
                      );
                    },
                    icon: const Icon(Icons.memory),
                    label: const Text('Start N-Back'),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PreSessionScreen(testType: TestType.cpt),
                        ),
                      );
                    },
                    icon: const Icon(Icons.timer),
                    label: const Text('Start CPT (X-NoGo)'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Recent Sessions', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          if (provider.loading)
            const Center(child: Padding(
              padding: EdgeInsets.all(18),
              child: CircularProgressIndicator(),
            ))
          else if (recent.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No sessions yet. Start a baseline run today.'),
              ),
            )
          else
            ...recent.map(
              (s) => Card(
                child: ListTile(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => StoredSessionResultsScreen(session: s),
                      ),
                    );
                  },
                  title: Text('${s.testType.name.toUpperCase()}  •  ${s.protocolTag.name}'),
                  subtitle: Text('Acc ${s.accuracyPct.toStringAsFixed(1)}% • Omissions ${s.omissions} • RTV ${s.rtvMs.toStringAsFixed(1)} ms'),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('${s.startedAt.month}/${s.startedAt.day}'),
                      const Icon(Icons.chevron_right, size: 18),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
