import 'package:flutter/material.dart';

import '../../core/models/duolingo_models.dart';
import '../../core/models/vlaams_models.dart';
import '../../platform/sherpa_speech_engine.dart';
import '../../state/aura_controller.dart';
import '../theme/aura_theme.dart';
import '../widgets/phonetic_radar_painter.dart';

class ProgressSettingsScreen extends StatefulWidget {
  const ProgressSettingsScreen({super.key, required this.controller});

  final AuraController controller;

  @override
  State<ProgressSettingsScreen> createState() => _ProgressSettingsScreenState();
}

class _ProgressSettingsScreenState extends State<ProgressSettingsScreen> {
  late final TextEditingController _apiKeyCtrl;
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    _apiKeyCtrl = TextEditingController(text: widget.controller.geminiApiKey);
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    const domains = [
      ScenarioDomain.market,
      ScenarioDomain.hospital,
      ScenarioDomain.pharmacy,
      ScenarioDomain.bakery,
      ScenarioDomain.municipality,
      ScenarioDomain.transit,
    ];
    const domainLabels = [
      'Markt',
      'Ziekenhuis',
      'Apotheek',
      'Bakker',
      'Gemeente',
      'Trein/Bus',
    ];
    final values = [for (final d in domains) c.domainMastery(d)];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Text(
          'AURA Vlaams Voortgang',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),

        // 70+ Readability & Text Scale Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AuraColors.auraTeal.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.text_fields_rounded,
                    color: AuraColors.auraTealDeep,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tekstgrootte & Leesbaarheid (70+)',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in const [
                    (TextScalePreset.normal, 'Normaal'),
                    (TextScalePreset.large, 'Groot'),
                    (TextScalePreset.extraLarge, 'Extra 70+'),
                  ])
                    ChoiceChip(
                      label: Text(
                        item.$2,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      selected: c.textScalePreset == item.$1,
                      onSelected: (_) => c.setTextScalePreset(item.$1),
                    ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Belgian Neural Voice & Offline Whisper Engine Status
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color:
                  (c.hasBelgianNeuralVoice || c.hasBundledAudio
                          ? AuraColors.emeraldOk
                          : AuraColors.flandersGold)
                      .withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    c.hasBelgianNeuralVoice || c.hasBundledAudio
                        ? Icons.verified_user_rounded
                        : Icons.record_voice_over_rounded,
                    color: c.hasBelgianNeuralVoice || c.hasBundledAudio
                        ? AuraColors.emeraldOk
                        : AuraColors.flandersGoldDeep,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      c.hasBelgianNeuralVoice
                          ? 'Ingebouwde Vlaamse Stem Actief (nl-BE)'
                          : 'Audio-status: ${c.hasBundledAudio ? "Bundled Audio + TTS" : c.capabilities.activeLocale}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Chip(
                    label: Text(
                      c.hasBundledAudio ? 'MP3 Pakket Klaar' : 'MP3 Pakket',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Chip(
                    label: Text(
                      c.hasBelgianNeuralVoice
                          ? 'Piper nl-BE Neuraal'
                          : 'Systeem TTS',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Chip(
                    label: Text(
                      c.hasOfflineWhisper ? 'Offline Whisper NL' : 'Google STT',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Kies Belgische Stem:',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Nathalie (Vrouw nl-BE)'),
                    selected:
                        c.voiceProfile == BelgianVoiceProfile.nathalieFemale,
                    onSelected: (_) =>
                        c.setVoiceProfile(BelgianVoiceProfile.nathalieFemale),
                  ),
                  ChoiceChip(
                    label: const Text('RDH (Man nl-BE)'),
                    selected: c.voiceProfile == BelgianVoiceProfile.rdhMale,
                    onSelected: (_) =>
                        c.setVoiceProfile(BelgianVoiceProfile.rdhMale),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => c.speakText(
                      'Goeiedag! Alles goe me u? Welkom in Vlaanderen.',
                      overrideRate: c.speechRate,
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: const Text('Test Vlaamse Stem'),
                  ),
                  OutlinedButton.icon(
                    onPressed: c.openAndroidTtsSettings,
                    icon: const Icon(Icons.settings_voice_rounded, size: 18),
                    label: const Text('Android TTS Opties'),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Mastery Radar Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isDark ? AuraColors.borderDark : AuraColors.borderLight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Belgisch Luisterprofiel (FSRS + Scènes)',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${c.xpPoints} XP • ${c.totalTurnsPracticed}x',
                    style: const TextStyle(
                      color: AuraColors.auraTealDeep,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              MasteryRadarChart(values: values, labels: domainLabels),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (int i = 0; i < domains.length; i++)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text('${domainLabels[i]}: ${values[i].round()}%'),
                    ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Tussentaal Register, Speed & Theme Settings
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? AuraColors.borderDark : AuraColors.borderLight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Spreekregister & Vlaamse Moeilijkheid',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final reg in const [
                    (0, 'Klaar NL'),
                    (1, 'Licht Vlaams'),
                    (2, 'Tussentaal'),
                  ])
                    ChoiceChip(
                      label: Text(
                        reg.$2,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      selected: c.tussentaalLevel == reg.$1,
                      onSelected: (_) => c.setTussentaalLevel(reg.$1),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Spreektempo'),
                  Text(
                    '${c.speechRate.toStringAsFixed(2)}x',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AuraColors.auraTealDeep,
                    ),
                  ),
                ],
              ),
              Slider(
                value: c.speechRate.clamp(0.65, 1.15),
                min: 0.65,
                max: 1.15,
                divisions: 10,
                onChanged: c.setSpeechRate,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Donker Thema (Midnight Aura)'),
                subtitle: const Text(
                  'Standaard uit voor extra hoge leesbaarheid bij daglicht',
                ),
                value: c.darkMode,
                onChanged: (_) => c.toggleTheme(),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Optional Pro Gemini Live Key (Collapsed so normal users aren't confused!)
        Card(
          color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: AuraColors.auraViolet.withValues(alpha: 0.45),
            ),
          ),
          child: ExpansionTile(
            leading: const Icon(
              Icons.auto_awesome_rounded,
              color: AuraColors.auraViolet,
            ),
            title: const Text(
              'Geavanceerd: Eigen Gemini Live API (Optioneel)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
            subtitle: const Text(
              'Niet nodig! De app werkt standaard direct gratis online.',
              style: TextStyle(fontSize: 12.5),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _apiKeyCtrl,
                      obscureText: _obscureKey,
                      decoration: InputDecoration(
                        labelText: 'Optionele Gemini API Key',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureKey
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () =>
                              setState(() => _obscureKey = !_obscureKey),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        FilledButton(
                          onPressed: () async {
                            await c.setGeminiApiKey(_apiKeyCtrl.text);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  c.geminiApiKey.isEmpty
                                      ? 'Standaard gratis AURA Online AI actief.'
                                      : 'Eigen Gemini sleutel opgeslagen.',
                                ),
                              ),
                            );
                          },
                          child: const Text('Opslaan'),
                        ),
                        const SizedBox(width: 10),
                        if (c.geminiApiKey.isNotEmpty)
                          TextButton(
                            onPressed: () async {
                              _apiKeyCtrl.clear();
                              await c.setGeminiApiKey('');
                            },
                            child: const Text('Wissen'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
