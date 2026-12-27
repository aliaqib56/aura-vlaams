import 'package:flutter/material.dart';

import '../../state/aura_controller.dart';
import 'listening_lab_screen.dart';
import 'scenarios_screen.dart';

/// Unified senior-friendly Situaties & Vlaams Code Hub combining:
/// 1) 6 Visual Situational Roleplays (Market, Hospital, Pharmacy, Bakery, Municipality, Transit)
/// 2) FSRS Listening Quiz & Sound Lab
/// 3) Vlaams <-> Standaard NL <-> Engels Dictionary
class SituationsHubScreen extends StatefulWidget {
  const SituationsHubScreen({super.key, required this.controller});

  final AuraController controller;

  @override
  State<SituationsHubScreen> createState() => _SituationsHubScreenState();
}

class _SituationsHubScreenState extends State<SituationsHubScreen> {
  int _section = 0; // 0 = Situaties, 1 = Kraak Code & Woordenboek

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: SizedBox(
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
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '6 Praktijksituaties',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                ButtonSegment(
                  value: 1,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Quiz & Woordenboek',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
              selected: {_section},
              onSelectionChanged: (s) => setState(() => _section = s.first),
            ),
          ),
        ),
        Expanded(
          child: _section == 0
              ? ScenariosScreen(controller: widget.controller)
              : ListeningLabScreen(controller: widget.controller),
        ),
      ],
    );
  }
}
