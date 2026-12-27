import '../algorithms/tussentaal_decoder.dart';
import '../data/vlaams_corpus.dart';
import '../models/vlaams_models.dart';

class AgentReply {
  const AgentReply({
    required this.vlaamsText,
    required this.clearDutch,
    required this.englishTranslation,
    required this.coachingTip,
    required this.decoded,
    required this.sourceTag,
    this.naturalUpgrade,
  });

  final String vlaamsText;
  final String clearDutch;
  final String englishTranslation;
  final String coachingTip;
  final DecodedSentence decoded;
  final String sourceTag;
  final String? naturalUpgrade;
}

/// Built-in intelligent Flemish conversational coach that works 100% offline.
/// Supports open Q&A about Flemish words/grammar, real-life practice dialogues
/// (market, hospital, pharmacy, bakery, transit, work), and gentle upgrades.
class OfflineVlaamsAgent {
  OfflineVlaamsAgent({TussentaalDecoder? decoder})
      : _decoder = decoder ?? TussentaalDecoder();

  final TussentaalDecoder _decoder;
  int _turnCounter = 0;

  AgentReply respond(
    String userText, {
    int tussentaalLevel = 1,
    String activeContext = 'vrij',
    String? lastTutorSentence,
  }) {
    final trimmed = userText.trim();
    final lower = trimmed.toLowerCase();
    _turnCounter += 1;

    // 1. Check if learner is asking to slow down or explain the previous sentence.
    if (_matchesAny(lower, [
      'versta het niet',
      'versta niet',
      'begrijp niet',
      'slow',
      'traag',
      'trager',
      'repeat',
      'herhaal',
      'nog eens',
      'what did you say',
    ])) {
      final prev = lastTutorSentence ?? "Goeiedag! Alles goe me u?";
      final prevDecoded = _decoder.decode(prev);
      return _buildReply(
        vlaams:
            'Geen probleem! Ik zeg het heel duidelijk: ${prevDecoded.clearStandardText}',
        clear:
            'Geen probleem! Ik zeg het heel duidelijk: ${prevDecoded.clearStandardText}',
        english:
            'No problem! I will say it very clearly: ${prevDecoded.clearStandardText}',
        tip: prevDecoded.acousticTips.isNotEmpty
            ? prevDecoded.acousticTips.first
            : 'Take your time — tap any word bubble to inspect its meaning.',
        upgrade: 'Tip: You can say "Kunde da wa trager zeggen, alstublieft?" in real life.',
        level: 0, // Always speak clearly when learner asks for repetition
      );
    }

    // 2. Check if learner asks "what does X mean?" / explains a Tussentaal rule or Belgicism.
    final vocabReply = _tryAnswerLexiconQuestion(lower, tussentaalLevel);
    if (vocabReply != null) return vocabReply;

    // 3. Check gentle upgrade for NL-isms or English mix
    final upgrade = _detectNaturalUpgrade(lower);

    // 4. Route by conversation topic (Hospital, Market, Pharmacy, Bakery, Work, Small talk)
    if (_matchesAny(lower, [
      'hospital',
      'ziekenhuis',
      'kliniek',
      'spoed',
      'dokter',
      'doctor',
      'pijn',
      'pain',
      'koorts',
      'fever',
      'buik',
      'hoofd',
      'keel',
      'ziek',
      'sick',
      'mutualiteit',
      'klever',
      'briefje',
    ])) {
      return _hospitalResponse(lower, tussentaalLevel, upgrade);
    }

    if (_matchesAny(lower, [
      'market',
      'markt',
      'patat',
      'aardappel',
      'ajuin',
      'ui',
      'witloof',
      'fruit',
      'appel',
      'aardbei',
      'kilo',
      'groenten',
      'zakje',
      'bancontact',
      'betalen',
      'pay',
      'kost',
      'prijs',
      'price',
    ])) {
      return _marketResponse(lower, tussentaalLevel, upgrade);
    }

    if (_matchesAny(lower, [
      'apotheek',
      'pharmacy',
      'voorschrift',
      'medicijn',
      'pill',
      'pil',
      'hoest',
      'siroop',
    ])) {
      return _buildReply(
        vlaams: tussentaalLevel >= 2
            ? "Awel, in d'apotheek geefde eerst uw identiteitskaart af voor uw voorschrift. Hoeveel keer per dag moete da innemen?"
            : tussentaalLevel == 1
                ? 'In de apotheek geeft ge eerst uw identiteitskaart af voor uw voorschrift. Hoeveel last hebt ge juist?'
                : 'In de apotheek geeft u eerst uw identiteitskaart voor uw voorschrift. Waar hebt u last van?',
        clear:
            'In de apotheek geeft u eerst uw identiteitskaart voor uw voorschrift. Waar hebt u last van?',
        english:
            'At the pharmacy you first hand over your ID card for your prescription. What symptoms do you have?',
        tip: 'In Belgium prescriptions ("voorschriften") live digitally on your eID card.',
        upgrade: upgrade,
        level: tussentaalLevel,
      );
    }

    if (_matchesAny(lower, [
      'bakker',
      'bakery',
      'brood',
      'pistolet',
      'koffie',
      'coffee',
      'tas',
      'supermarkt',
      'colruyt',
      'delhaize',
    ])) {
      return _buildReply(
        vlaams: tussentaalLevel >= 2
            ? 'Zeg ne keer, wilde uw brood gesneden of liever vier witte pistolets? En hebde nog goesting in een tas koffie?'
            : 'Wilt ge dat brood gesneden, of liever vier pistolets? Hebt ge ook goesting in een tas koffie?',
        clear:
            'Wilt u dat brood gesneden, of liever vier harde broodjes? Hebt u ook zin in een kopje koffie?',
        english:
            'Would you like that bread sliced, or rather four crispy rolls? Do you also fancy a cup of coffee?',
        tip: 'Notice "tas" = cup, "goesting" = craving/desire, "pistolet" = Belgian crispy roll.',
        upgrade: upgrade,
        level: tussentaalLevel,
      );
    }

    if (_matchesAny(lower, [
      'gemeente',
      'stadhuis',
      'inschrijf',
      'inschrijven',
      'adres',
      'werk',
      'work',
      'job',
      'vdab',
      'solliciteren',
      'trein',
      'bus',
      'spoor',
      'lijn',
      'nmbs',
    ])) {
      return _buildReply(
        vlaams: tussentaalLevel >= 2
            ? "Das heel goe bezig! Voor de gemeente moete meestal online een afspraak boeken, en op het werk zeggen collega's vaak 'allez, goe gedaan!'."
            : 'Dat is heel goed! Voor de gemeente maakt ge best eerst een afspraak. Vertel eens, wat zoekt ge juist op het werk of bij de gemeente?',
        clear:
            'Dat is heel goed! Voor de gemeente maakt u het best eerst een afspraak. Vertelt u eens wat u precies zoekt.',
        english:
            'That is great! For the town hall it is best to book an appointment first. Tell me what you need for work or the municipality.',
        tip: '"Ge maakt best een afspraak" = "best" means "it is best to" in Belgian Dutch.',
        upgrade: upgrade,
        level: tussentaalLevel,
      );
    }

    if (_matchesAny(lower, [
      'hallo',
      'hello',
      'hi',
      'goeiedag',
      'goedendag',
      'goeiemorgen',
      'alles goed',
      'alles goe',
      'hoe gaat',
    ])) {
      return _buildReply(
        vlaams: tussentaalLevel >= 2
            ? "Goeiedag! Alles goe me mij, merci! Zeg ne keer, wa doedegij vandaag? Gaat ge naar de markt of oefenen we voor het ziekenhuis?"
            : 'Goeiedag! Met mij is alles goe, merci! Waarover wilt ge vandaag babbelen: de markt, het ziekenhuis, of gewoon vrije conversatie?',
        clear:
            'Goedendag! Met mij gaat alles goed, dank u! Waarover wilt u vandaag praten: de markt, het ziekenhuis of gewoon vrij oefenen?',
        english:
            'Good day! Everything is great with me, thank you! What would you like to chat about today: the market, the hospital, or free practice?',
        tip: 'Flemish warm greeting: "Goeiedag, alles goe?" + "babbelen" (to chat).',
        upgrade: upgrade,
        level: tussentaalLevel,
      );
    }

    // 5. General open-ended discussion fallback with active engagement questions
    final prompts = [
      (
        v2: "Amai, interessant! Kunt ge da ne keer in uw eigen woorden uitleggen? Waarom is da belangrijk voor u in België?",
        v1: "Plezant om te horen! Vertelt ge daar wa meer over? Hoe zegt ge zoiets in het dagelijks leven?",
        v0: "Interessant! Kunt u daar wat meer over vertellen? Ik luister graag en help u met de Vlaamse woorden.",
        en: "Nice to hear! Can you tell me a bit more about that? I am listening and will help you with Belgian Dutch words.",
        tip: 'Try answering in 1 short sentence — even mixed with English is totally fine!',
      ),
      (
        v2: "Awel, das goe geprobeerd! Als iemand tegen u zegt 'Ge zijt sebiet aan de beurt', verstaat ge da meteen?",
        v1: "Goe bezig! Stel dat ge nu op de markt of bij de dokter staat — welke vraag vindt ge het moeilijkst om te verstaan?",
        v0: "Goed geprobeerd! Welke vraag in de winkel of bij de dokter vindt u het moeilijkst om te verstaan?",
        en: "Good try! Which question in a shop or at the doctor do you find hardest to understand?",
        tip: '"Goe bezig!" means "Doing great!" — you will hear Belgians encourage you with this.',
      ),
    ];
    final picked = prompts[_turnCounter % prompts.length];
    final chosenText = tussentaalLevel >= 2
        ? picked.v2
        : (tussentaalLevel == 1 ? picked.v1 : picked.v0);

    return _buildReply(
      vlaams: chosenText,
      clear: picked.v0,
      english: picked.en,
      tip: picked.tip,
      upgrade: upgrade,
      level: tussentaalLevel,
    );
  }

  AgentReply? _tryAnswerLexiconQuestion(String lower, int level) {
    final isQuestion = _matchesAny(lower, [
      'betekent',
      'meaning',
      'what is',
      'what does',
      'wat is',
      'wat betekent',
      'leg uit',
      'explain',
      'verschil',
      'difference',
      'waarom',
      'why',
      'hoe zeg',
      'how do i say',
    ]);
    if (!isQuestion) return null;

    for (final rule in VlaamsCorpus.tussentaalRules) {
      final key = rule.spokenForm.replaceAll("'", '').toLowerCase();
      if (key.length >= 2 && RegExp('\\b$key\\b').hasMatch(lower.replaceAll("'", ''))) {
        return _buildReply(
          vlaams:
              'Awel, "${rule.spokenForm}" is typisch Vlaams voor "${rule.standardDutch}" (${rule.english}). Voorbeeld: "${rule.exampleVlaams}"',
          clear:
              '"${rule.spokenForm}" betekent in Standaardnederlands "${rule.standardDutch}" (${rule.english}). Bijvoorbeeld: "${rule.exampleStandard}"',
          english:
              '"${rule.spokenForm}" means "${rule.standardDutch}" (${rule.english}). ${rule.phoneticTip}',
          tip: rule.phoneticTip,
          level: level,
        );
      }
    }

    for (final b in VlaamsCorpus.belgicisms) {
      final word = b.vlaams.split(' ').first.toLowerCase();
      if (word.length >= 3 && lower.contains(word)) {
        return _buildReply(
          vlaams:
              'In Vlaanderen zeggen wij "${b.vlaams}" in plaats van "${b.nederlands}" (Engels: ${b.english}). Uitspraak: ${b.phoneticGuide}.',
          clear:
              'In België gebruikt men "${b.vlaams}" in plaats van "${b.nederlands}" (${b.english}).',
          english:
              'In Belgium people say "${b.vlaams}" instead of Northern "${b.nederlands}" (${b.english}). ${b.usageNote}',
          tip: '${b.usageNote} (${b.phoneticGuide})',
          level: level,
        );
      }
    }
    return null;
  }

  AgentReply _marketResponse(String lower, int level, String? upgrade) {
    if (_matchesAny(lower, ['kost', 'prijs', 'hoeveel', 'euro', 'how much'])) {
      return _buildReply(
        vlaams: level >= 2
            ? "Die patatten zijn twee euro vijftig de kilo, en vers witloof vier euro. Mag da wa meer zijn of ist goe azoe?"
            : "De patatten kosten twee euro vijftig per kilo. Mag dat wat meer zijn of is het goed zo?",
        clear:
            "De aardappelen kosten twee euro vijftig per kilo. Mag dat wat meer zijn of is het goed zo?",
        english:
            "The potatoes cost two euros fifty per kilo. Can that be a bit more or is it fine like this?",
        tip: 'Listen for the classic market rhythm: "Mag da wa meer zijn?" → reply "Das goe azoe, merci!"',
        upgrade: upgrade,
        level: level,
      );
    }
    return _buildReply(
      vlaams: level >= 2
          ? "Op de markt gaat het snel hè! Zeg gerust: 'Doe mij maar ne kilo patatten en nen halven kilo ajuin.' Hebde ook e zakje en Bancontact bij?"
          : "Op de markt gebruikt ge handige Vlaamse woorden zoals patatten, ajuin en witloof. Zeg eens wat ge wilt kopen op de markt!",
      clear:
          "Op de markt gebruikt u handige Belgische woorden zoals patatten, ajuin en witloof. Vertelt u eens wat u wilt kopen!",
      english:
          "At the market you use handy Belgian words like patatten (potatoes), ajuin (onions), and witloof. Tell me what you want to buy!",
      tip: 'In Flanders ask for "e zakje" (a bag) and pay with "Bancontact" (never say pinnen).',
      upgrade: upgrade,
      level: level,
    );
  }

  AgentReply _hospitalResponse(String lower, int level, String? upgrade) {
    if (_matchesAny(lower, ['pijn', 'pain', 'buik', 'hoofd', 'koorts', 'keel', 'borst'])) {
      return _buildReply(
        vlaams: level >= 2
            ? "Amai, das ambetant! Zeg ne keer aan den dokter: 'Waar doet het juist pijn?' en 'Sinds wanneer hebde da?'. Kunde ook vragen achter een doktersbriefje?"
            : "Wat vervelend dat ge pijn hebt! De dokter vraagt vaak: 'Waar doet het juist pijn?' en 'Hebde koorts?'. Hebde uw klever van de mutualiteit bij?",
        clear:
            "Wat vervelend dat u pijn hebt! De dokter vraagt vaak: 'Waar doet het precies pijn?' en 'Hebt u koorts?'. Hebt u uw kaart van het ziekenfonds bij u?",
        english:
            "I am sorry you have pain! The doctor often asks: 'Where exactly does it hurt?' and 'Do you have a fever?'. Do you have your mutualiteit sticker with you?",
        tip: 'Key Belgian medical words: "juist" (exactly), "ambetant" (uncomfortable), "doktersbriefje" (sick note).',
        upgrade: upgrade,
        level: level,
      );
    }
    return _buildReply(
      vlaams: level >= 2
          ? "In het ziekenhuis begint ge aan de inschrijfbalie met uw identiteitskaart en klevers van de mutualiteit. Als ze te snel spreken, zegt ge: 'Kunde da wa trager zeggen?'"
          : "In het ziekenhuis vragen ze aan de balie uw identiteitskaart en mutualiteit. Waar wilt ge voor oefenen: spoed, de dokter of een afspraak?",
      clear:
          "In het ziekenhuis vraagt men aan de balie om uw identiteitskaart en ziekenfonds. Waarvoor wilt u oefenen: spoedgevallen, de dokter of een afspraak?",
      english:
          "At the hospital reception they ask for your ID card and health fund (mutualiteit). What do you want to practice: ER, doctor, or appointment?",
      tip: 'Always say "spoed" for ER and "voorschrift" for a prescription in Belgium.',
      upgrade: upgrade,
      level: level,
    );
  }

  String? _detectNaturalUpgrade(String lower) {
    if (lower.contains('aardappelen')) {
      return 'In Flemish markets people usually say "patatten" (aardappelen is also understood).';
    }
    if (lower.contains('pinnen') || lower.contains('pinpas')) {
      return 'Belgian tip: Say "met Bancontact betalen" instead of Northern "pinnen".';
    }
    if (lower.contains('recept') && (lower.contains('dokter') || lower.contains('apotheek'))) {
      return 'Belgian tip: Say "voorschrift" at the pharmacy ("recept" is for cooking recipes in Belgium!).';
    }
    if (lower.contains('tasje')) {
      return 'Belgian tip: Say "zakje" for a shopping bag ("tas" means cup of coffee in Flanders!).';
    }
    if (lower.contains('alsjeblieft')) {
      return 'Flemish warmth: People in Belgium mostly say "alstublieft" even in casual shops.';
    }
    return null;
  }

  AgentReply _buildReply({
    required String vlaams,
    required String clear,
    required String english,
    required String tip,
    required int level,
    String? upgrade,
  }) {
    final decoded = _decoder.decode(
      vlaams,
      knownClearDutch: clear,
      knownEnglish: english,
    );
    return AgentReply(
      vlaamsText: vlaams,
      clearDutch: clear,
      englishTranslation: english,
      coachingTip: tip,
      decoded: decoded,
      sourceTag: 'offline-vlaams',
      naturalUpgrade: upgrade,
    );
  }

  bool _matchesAny(String text, List<String> keywords) {
    return keywords.any((k) => text.contains(k));
  }
}
