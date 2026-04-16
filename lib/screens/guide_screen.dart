import 'package:flutter/material.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('FocusTrace Guide'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'How To Use'),
              Tab(text: 'Results'),
              Tab(text: '40 Hz'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _HowToUsePane(),
            _GuidePane(
              title: 'Understanding Results',
              bullets: [
                'Omissions: missed responses where you should have responded.',
                'Commissions: responses when you should not have responded.',
                'RTV (reaction time variability): lower values mean steadier attention.',
                'N-Back peak level: highest level reached in adaptive mode.',
                'For CPT, review short/medium/long ISI bins to spot boredom-window lapses.',
              ],
            ),
            _GuidePane(
              title: '40 Hz Experiment Notes',
              bullets: [
                'Compare ON vs OFF by filtering session history.',
                'Look for lower omissions and lower RTV on ON days.',
                'Long-ISI CPT performance is often the most sensitive fatigue/inattention marker.',
                'This app supports self-tracking and is not a diagnostic tool.',
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HowToUsePane extends StatelessWidget {
  const _HowToUsePane();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        _GuideSectionTitle('How To Use'),
        SizedBox(height: 8),
        _GuideBullet('Pick a test: Adaptive N-Back or CPT.'),
        _GuideBullet('Tag session as 40 Hz ON, 40 Hz OFF, or Other before you start.'),
        _GuideBullet('Run tests at similar times each day for cleaner trend comparisons.'),
        SizedBox(height: 12),
        _TestGuideCard(
          title: 'Adaptive N-Back',
          whatItTests: 'Working memory, active updating, and focus under mental load.',
          howItWorks: 'Tap MATCH when the current letter matches the one N steps back. You can now choose Adaptive, Fixed 2-Back, Fixed 3-Back, or Fixed 4-Back before starting.',
          credibility: 'N-Back tasks are widely used in psychology and cognitive neuroscience research around the world as a standard working-memory challenge.',
        ),
        SizedBox(height: 12),
        _TestGuideCard(
          title: 'CPT (X-NoGo)',
          whatItTests: 'Sustained attention, vigilance, and impulse control.',
          howItWorks: 'Tap for every letter except X. Random timing gaps make attention lapses easier to detect. Strict response mode can limit responses to the visible-letter window only.',
          credibility: 'CPT-style tasks are commonly used in neuropsychology and attention testing, including ADHD-related assessment batteries, though this app itself is for self-tracking rather than diagnosis.',
        ),
      ],
    );
  }
}

class _GuidePane extends StatelessWidget {
  final String title;
  final List<String> bullets;

  const _GuidePane({required this.title, required this.bullets});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        ...bullets.map(
          (b) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('• '),
                Expanded(child: Text(b)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GuideSectionTitle extends StatelessWidget {
  final String title;

  const _GuideSectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(title, style: Theme.of(context).textTheme.titleLarge);
  }
}

class _GuideBullet extends StatelessWidget {
  final String text;

  const _GuideBullet(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• '),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _TestGuideCard extends StatelessWidget {
  final String title;
  final String whatItTests;
  final String howItWorks;
  final String credibility;

  const _TestGuideCard({
    required this.title,
    required this.whatItTests,
    required this.howItWorks,
    required this.credibility,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text('What it tests', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(whatItTests),
            const SizedBox(height: 10),
            Text('How it works', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(howItWorks),
            const SizedBox(height: 10),
            Text('Credibility', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(credibility),
          ],
        ),
      ),
    );
  }
}
