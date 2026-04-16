import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/app_update_service.dart';
import '../services/focus_tone_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const platform = MethodChannel('com.example.focustrace/audio');
  bool _dndAccessGranted = false;
  late final TextEditingController _updateUrlController;

  @override
  void initState() {
    super.initState();
    _updateUrlController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshDndAccessState();
      final updates = context.read<AppUpdateService>();
      _updateUrlController.text = updates.updateUrl;
    });
  }

  @override
  void dispose() {
    _updateUrlController.dispose();
    super.dispose();
  }

  Future<void> _refreshDndAccessState() async {
    try {
      final granted =
          await platform.invokeMethod<bool>('isDndPolicyAccessGranted') ?? false;
      if (!mounted) return;
      setState(() => _dndAccessGranted = granted);
    } catch (e) {
      debugPrint('Could not check DND access: $e');
    }
  }

  Future<void> _openDndAccessSettings() async {
    try {
      await platform.invokeMethod('openDndPolicySettings');
    } catch (e) {
      debugPrint('Could not open DND settings: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open DND access settings on this device.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tone = context.watch<FocusToneService>();
    final updates = context.watch<AppUpdateService>();

    if (_updateUrlController.text != updates.updateUrl) {
      _updateUrlController.value = TextEditingValue(
        text: updates.updateUrl,
        selection: TextSelection.collapsed(offset: updates.updateUrl.length),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile.adaptive(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            title: const Text('Override DND for Tone'),
            subtitle: Text(
              tone.dndOverrideEnabled
                  ? 'Use stronger audio routing so tone can play during DND.'
                  : 'Use Spotify-safe routing (less aggressive during DND).',
            ),
            value: tone.dndOverrideEnabled,
            onChanged: (value) async {
              final messenger = ScaffoldMessenger.of(context);
              await tone.setDndOverrideEnabled(value);
              if (!mounted) return;
              if (value && !_dndAccessGranted) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Grant DND access in system settings for best override behavior.'),
                  ),
                );
                await _openDndAccessSettings();
              }
            },
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(
                    _dndAccessGranted ? Icons.verified_user : Icons.warning_amber,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _dndAccessGranted
                          ? 'DND policy access granted.'
                          : 'DND policy access not granted.',
                    ),
                  ),
                  TextButton(
                    onPressed: _refreshDndAccessState,
                    child: const Text('Refresh'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _openDndAccessSettings,
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open DND Access Settings'),
          ),
          const SizedBox(height: 20),
          Text('App Updates', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Current Version: ${updates.versionLabel}'),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _updateUrlController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Update URL',
                      border: OutlineInputBorder(),
                      hintText: 'https://github.com/<owner>/<repo>/releases/latest',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Recommended: point this to your GitHub Releases page or direct APK download link.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      ElevatedButton(
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          await updates.setUpdateUrl(_updateUrlController.text);
                          if (!mounted) return;
                          messenger.showSnackBar(
                            const SnackBar(content: Text('Update URL saved.')),
                          );
                        },
                        child: const Text('Save Update URL'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: updates.hasUpdateUrl
                            ? () async {
                                final messenger = ScaffoldMessenger.of(context);
                                final opened = await updates.openUpdateUrl();
                                if (!mounted) return;
                                if (!opened) {
                                  messenger.showSnackBar(
                                    const SnackBar(content: Text('Unable to open update URL.')),
                                  );
                                }
                              }
                            : null,
                        icon: const Icon(Icons.system_update),
                        label: const Text('Open Update Link'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
