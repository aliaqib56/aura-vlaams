import 'package:flutter/material.dart';

import '../../core/models/vlaams_models.dart';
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
                    '${c.totalTurnsPracticed} beurten',
                    style: const TextStyle(
                      color: AuraColors.auraTeal,
                      fontWeight: FontWeight.w700,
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

        // Belgian Voice & Acoustic Hardware Diagnostics
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: (c.capabilities.hasBelgianVoice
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
                    c.capabilities.hasBelgianVoice
                        ? Icons.verified_user_rounded
                        : Icons.record_voice_over_rounded,
                    color: c.capabilities.hasBelgianVoice
                        ? AuraColors.emeraldOk
                        : AuraColors.flandersGold,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      c.capabilities.hasBelgianVoice
                          ? 'Belgisch-Nederlands (nl-BE) stem actief'
                          : 'Actieve TTS-taal: ${c.capabilities.activeLocale}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                c.capabilities.hasBelgianVoice
                    ? 'Android gebruikt een echte Vlaamse (nl-BE) stem met woord-voor-woord synchronisatie.'
                    : 'Tip: Download gratis "Nederlands (België)" spraakdata in Android TTS-instellingen voor het meest authentieke Vlaamse accent.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: c.openAndroidTtsSettings,
                    icon: const Icon(Icons.settings_voice_rounded, size: 17),
                    label: const Text('Android nl-BE Stem Instellen'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => c.speakText(
                      'Goeiedag! Alles goe me u? Welkom in Vlaanderen.',
                      overrideRate: c.speechRate,
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 17),
                    label: const Text('Test Vlaamse Stem'),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Tussentaal Register & Theme Settings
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
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  segments: const [
                    ButtonSegment(
                      value: 0,
                      label: Text('Klaar NL', style: TextStyle(fontSize: 12)),
                    ),
                    ButtonSegment(
                      value: 1,
                      label: Text('Licht Vlaams', style: TextStyle(fontSize: 12)),
                    ),
                    ButtonSegment(
                      value: 2,
                      label: Text('Tussentaal', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                  selected: {c.tussentaalLevel},
                  onSelectionChanged: (s) => c.setTussentaalLevel(s.first),
                ),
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
                      color: AuraColors.auraTeal,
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
                title: const Text('Belgian Midnight Donker Thema'),
                subtitle: const Text('Zet uit voor Flemish Daylight bij fel zonlicht op de markt'),
                value: c.darkMode,
                onChanged: (_) => c.toggleTheme(),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Gemini AI & Live Voice Studio (Optional)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AuraColors.auraViolet.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: AuraColors.auraViolet),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'AURA Live AI Studio (Gemini Live API)',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'De app werkt 100% zonder sleutel via de ingebouwde Vlaamse coach. Voeg optioneel uw eigen Gemini API-sleutel toe voor grenzeloze vrije discussies en live full-duplex Gemini spraak.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _apiKeyCtrl,
                obscureText: _obscureKey,
                decoration: InputDecoration(
                  labelText: 'Gemini API Key (optioneel, enkel lokaal bewaard)',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureKey ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _obscureKey = !_obscureKey),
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
                                ? 'Sleutel gewist — Offline Vlaams Coach actief.'
                                : 'Gemini sleutel opgeslagen op dit toestel!',
                          ),
                        ),
                      );
                    },
                    child: const Text('Sleutel opslaan'),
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
    );
  }
}
