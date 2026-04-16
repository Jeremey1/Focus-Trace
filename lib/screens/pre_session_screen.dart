import 'package:flutter/material.dart';

import '../models/session_record.dart';
import 'cpt_test_screen.dart';
import 'nback_test_screen.dart';

class PreSessionScreen extends StatefulWidget {
  final TestType testType;

  const PreSessionScreen({super.key, required this.testType});

  @override
  State<PreSessionScreen> createState() => _PreSessionScreenState();
}

class _PreSessionScreenState extends State<PreSessionScreen> {
  ProtocolTag _protocolTag = ProtocolTag.other;
  final TextEditingController _notesController = TextEditingController();
  int _cptMinutes = 10;
  int _nbackStartLevel = 2;
  bool _nbackAdaptive = true;
  bool _cptStrictResponse = true;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCpt = widget.testType == TestType.cpt;

    return Scaffold(
      appBar: AppBar(
        title: Text(isCpt ? 'Prepare CPT Session' : 'Prepare N-Back Session'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Tag this session before starting',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text('This lets you compare 40 Hz ON versus OFF days in history trends.'),
          const SizedBox(height: 14),
          SegmentedButton<ProtocolTag>(
            segments: const [
              ButtonSegment(value: ProtocolTag.on40Hz, label: Text('40 Hz ON')),
              ButtonSegment(value: ProtocolTag.off40Hz, label: Text('40 Hz OFF')),
              ButtonSegment(value: ProtocolTag.other, label: Text('Other')),
            ],
            selected: {_protocolTag},
            onSelectionChanged: (values) => setState(() => _protocolTag = values.first),
          ),
          const SizedBox(height: 14),
          if (isCpt) ...[
            const SizedBox(height: 14),
            const Text('CPT Duration'),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 10, label: Text('10 min')),
                ButtonSegment(value: 20, label: Text('20 min')),
              ],
              selected: {_cptMinutes},
              onSelectionChanged: (values) => setState(() => _cptMinutes = values.first),
            ),
            const SizedBox(height: 14),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Strict Response Window'),
              subtitle: const Text('Only count taps while the letter is visible.'),
              value: _cptStrictResponse,
              onChanged: (v) => setState(() => _cptStrictResponse = v),
            ),
          ] else ...[
            Text(
              'Choose N-Back Mode',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Pick Adaptive or lock the session to a fixed level before you start.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Adaptive'),
                  selected: _nbackAdaptive,
                  onSelected: (_) {
                    setState(() {
                      _nbackAdaptive = true;
                      _nbackStartLevel = 2;
                    });
                  },
                ),
                ChoiceChip(
                  label: const Text('2-Back'),
                  selected: !_nbackAdaptive && _nbackStartLevel == 2,
                  onSelected: (_) {
                    setState(() {
                      _nbackAdaptive = false;
                      _nbackStartLevel = 2;
                    });
                  },
                ),
                ChoiceChip(
                  label: const Text('3-Back'),
                  selected: !_nbackAdaptive && _nbackStartLevel == 3,
                  onSelected: (_) {
                    setState(() {
                      _nbackAdaptive = false;
                      _nbackStartLevel = 3;
                    });
                  },
                ),
                ChoiceChip(
                  label: const Text('4-Back'),
                  selected: !_nbackAdaptive && _nbackStartLevel == 4,
                  onSelected: (_) {
                    setState(() {
                      _nbackAdaptive = false;
                      _nbackStartLevel = 4;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _nbackAdaptive
                      ? 'Selected: Adaptive mode. Starts at 2-back and changes level between blocks based on accuracy.'
                      : 'Selected: Fixed $_nbackStartLevel-back. Level stays the same for the full session.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Optional notes',
              border: OutlineInputBorder(),
              hintText: 'Sleep, caffeine, stress, medication timing...',
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              if (isCpt) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => CptTestScreen(
                      protocolTag: _protocolTag,
                      notes: _notesController.text.trim(),
                      durationMinutes: _cptMinutes,
                      strictResponse: _cptStrictResponse,
                    ),
                  ),
                );
              } else {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => NBackTestScreen(
                      protocolTag: _protocolTag,
                      notes: _notesController.text.trim(),
                      startN: _nbackStartLevel,
                      adaptiveMode: _nbackAdaptive,
                    ),
                  ),
                );
              }
            },
            child: Text(isCpt ? 'Start CPT' : 'Start N-Back'),
          ),
        ],
      ),
    );
  }
}
