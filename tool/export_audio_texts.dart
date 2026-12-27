import 'dart:convert';
import 'dart:io';

import '../lib/core/data/duolingo_curriculum.dart';
import '../lib/core/data/scenarios_data.dart';
import '../lib/core/data/vlaams_corpus.dart';

/// Exports every spoken Flemish phrase in the curriculum, scenarios, rules,
/// belgicisms, and starter conversations so CI pre-renders crisp nl-BE audio.
void main() {
  final seen = <String>{};
  final items = <Map<String, String>>[];

  void addPhrase(String raw, String category) {
    final clean = raw.trim();
    if (clean.isEmpty || seen.contains(clean)) return;
    seen.add(clean);
    items.add({
      'id': 'au_${items.length.toString().padLeft(4, '0')}',
      'text': clean,
      'category': category,
    });
  }

  // Welcome & common coach phrases
  addPhrase(
    'Goeiedag! Ik ben AURA, uw Vlaamse spraakcoach. Waarover wilt ge vandaag babbelen: de markt, het ziekenhuis, of gewoon vrij oefenen?',
    'coach',
  );
  addPhrase('Goeiedag! Alles goe me u? Welkom in Vlaanderen.', 'coach');
  addPhrase('Geen probleem! Ik spreek graag wa trager voor u.', 'coach');
  addPhrase('Spreek maar rustig, ik luister naar u.', 'coach');

  // Tussentaal rules & examples
  for (final r in VlaamsCorpus.tussentaalRules) {
    addPhrase(r.spokenForm, 'rule');
    addPhrase(r.exampleVlaams, 'rule_example');
    addPhrase(r.exampleStandard, 'rule_std');
  }

  // Belgicisms
  for (final b in VlaamsCorpus.belgicisms) {
    addPhrase(b.vlaams, 'vocab');
  }

  // Listening deck
  for (final card in VlaamsCorpus.listeningDeck) {
    addPhrase(card.tussentaalAudioText, 'quiz');
    addPhrase(card.clearStandardText, 'quiz_std');
  }

  // All 6 scenarios (hotspots, turns, suggested replies)
  for (final sc in ScenariosData.all) {
    for (final hs in sc.hotspots) {
      addPhrase(hs.quickPhraseVlaams, 'hotspot');
      addPhrase(hs.tussentaalSample, 'hotspot_sample');
    }
    for (final turn in sc.turns.values) {
      addPhrase(turn.tussentaalText, 'scenario_turn');
      addPhrase(turn.clearText, 'scenario_clear');
      for (final rep in turn.suggestedReplies) {
        addPhrase(rep.labelVlaams, 'scenario_reply');
      }
    }
  }

  // All Duolingo curriculum exercises
  for (final unit in DuolingoCurriculum.units) {
    for (final lesson in unit.lessons) {
      for (final ex in lesson.exercises) {
        addPhrase(ex.vlaamsTarget, 'lesson');
        addPhrase(ex.clearDutch, 'lesson_std');
      }
    }
  }

  // Extra conversational & senior-friendly survival phrases
  const extraPhrases = [
    'Goed gedaan! Ge zijt goe bezig.',
    'Dag meneer, dag mevrouw, hoe kan ik u vandaag helpen?',
    'Zeg ne keer, verstaat ge dit nu beter?',
    'Waar is de dichtstbijzijnde apotheek van wacht?',
    'Ik moet een afspraak maken bij de huisarts.',
    'Kan ik hier met Bancontact betalen?',
    'Het weer in België is vandaag een beetje regenachtig, maar toch plezant.',
    'Op welke verdieping is de dienst radiologie?',
    'Neemt u plaats in de wachtzaal, alstublieft.',
    'Kunt u dat opschrijven op een papiertje voor mij?',
    'Ik woon nog niet zo lang in Vlaanderen en ik leer Nederlands.',
    'Hoe laat vertrekt de volgende bus naar het centrum?',
    'Een grote zak patatten en zes tomaten, alstublieft.',
    'Ik zoek brood dat goed zacht is.',
    'Mag ik uw identiteitskaart even zien?',
    'Tot ziens en nog een hele fijne dag verder!',
  ];
  for (final p in extraPhrases) {
    addPhrase(p, 'extra');
  }

  final outFile = File('tool/audio_texts.json');
  outFile.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(items));
  stdout.writeln(
    'Exported ${items.length} unique nl-BE phrases to tool/audio_texts.json',
  );
}
