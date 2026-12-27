import '../models/duolingo_models.dart';
import '../models/vlaams_models.dart';

/// Complete 8-Unit, 24-Lesson Belgian Flemish Duolingo-style learning path.
/// Every phrase is automatically included in the pre-rendered nl-BE audio pack.
class DuolingoCurriculum {
  const DuolingoCurriculum._();

  static const List<LearningUnit> units = [
    LearningUnit(
      id: 'u1_groeten',
      unitNumber: 1,
      title: 'Eenheid 1 • Goeiedag in Vlaanderen',
      description: 'Beleefd groeten, merci zeggen & eerste Vlaamse zinnen',
      domain: ScenarioDomain.daily,
      accentHex: 0xFF18D2B4,
      lessons: [
        LessonDefinition(
          id: 'u1_l1',
          unitId: 'u1_groeten',
          title: 'Groeten & Beleefdheid',
          subtitle: 'Goeiedag, merci & alstublieft',
          xpReward: 25,
          exercises: [
            LessonExercise(
              id: 'u1_l1_e1',
              type: ExerciseType.listenPick,
              promptTitle:
                  'Luister naar de Vlaamse begroeting. Wat betekent dit?',
              vlaamsTarget: 'Goeiedag! Alles goe me u?',
              clearDutch: 'Goedendag! Alles goed met u?',
              englishMeaning: 'Good day! Is everything good with you?',
              options: [
                'Good day! How are you doing?',
                'Where is the train station?',
                'Can I have the receipt please?',
              ],
              correctIndex: 0,
              phoneticHint: 'KHOO-yuh-dakh! AH-lus khoo meh oo?',
              tip: 'In Vlaanderen hoort ge overal "Goeiedag" en "Alles goe?".',
            ),
            LessonExercise(
              id: 'u1_l1_e2',
              type: ExerciseType.buildSentence,
              promptTitle: 'Zet de woorden in de juiste volgorde:',
              vlaamsTarget: 'Spreek alstublieft een beetje trager.',
              clearDutch: 'Spreekt u alstublieft een beetje langzamer.',
              englishMeaning: 'Please speak a little slower.',
              wordBank: [
                'een beetje',
                'Spreek',
                'trager.',
                'alstublieft',
                'morgen',
              ],
              correctWordOrder: [
                'Spreek',
                'alstublieft',
                'een beetje',
                'trager.',
              ],
              tip: 'Uw belangrijkste zin in Vlaanderen als iemand te snel praat!',
            ),
            LessonExercise(
              id: 'u1_l1_e3',
              type: ExerciseType.matchPairs,
              promptTitle: 'Koppel elk Vlaams woord aan de betekenis:',
              vlaamsTarget: 'Merci! Alstublieft!',
              clearDutch: 'Dank u wel! Alsjeblieft!',
              englishMeaning: 'Thank you! Please!',
              matchLeft: ['Merci', 'Alstublieft', 'Plezant', 'Goesting'],
              matchRight: [
                'Thank you',
                'Please / Here you go',
                'Fun / Nice',
                'Craving / Mood',
              ],
              tip: 'Deze 4 woorden hoort ge elke dag in heel België.',
            ),
            LessonExercise(
              id: 'u1_l1_e4',
              type: ExerciseType.speakRepeat,
              promptTitle: 'Spreek nu zelf in de microfoon:',
              vlaamsTarget: 'Goeiedag, merci en tot volgende week!',
              clearDutch: 'Goedendag, dank u wel en tot volgende week!',
              englishMeaning: 'Good day, thank you and see you next week!',
              phoneticHint: 'KHOO-yuh-dakh, mehr-SEE!',
              tip:
                  'Spreek rustig en duidelijk. Het hoeft niet perfect te zijn.',
            ),
          ],
        ),
        LessonDefinition(
          id: 'u1_l2',
          unitId: 'u1_groeten',
          title: 'Koffie & Small Talk',
          subtitle: 'Een tas koffie & goesting hebben',
          xpReward: 25,
          exercises: [
            LessonExercise(
              id: 'u1_l2_e1',
              type: ExerciseType.listenPick,
              promptTitle: 'Wat vraagt uw buurman aan u?',
              vlaamsTarget: 'Hebde goesting in een tas koffie?',
              clearDutch: 'Heb je zin in een kopje koffie?',
              englishMeaning: 'Do you feel like a cup of coffee?',
              options: [
                'Do you feel like a cup of coffee?',
                'Did you bring your suitcase?',
                'What time does the bus arrive?',
              ],
              correctIndex: 0,
              tip: 'In België is "tas" een kopje (mug/cup), en "goesting" = zin!',
            ),
            LessonExercise(
              id: 'u1_l2_e2',
              type: ExerciseType.visualChoice,
              promptTitle: 'Iemand geeft u een warme tas koffie. Wat zegt ge?',
              vlaamsTarget: 'Ja graag, merci! Das heel vriendelijk.',
              clearDutch: 'Ja graag, dank u! Dat is heel vriendelijk.',
              englishMeaning: 'Yes please, thank you! That is very kind.',
              visualIconKey: 'coffee',
              options: [
                'Ja graag, merci! Das heel vriendelijk.',
                'Waar is de spoedgevallen?',
                'Mag dat brood gesneden zijn?',
              ],
              correctIndex: 0,
            ),
            LessonExercise(
              id: 'u1_l2_e3',
              type: ExerciseType.buildSentence,
              promptTitle: 'Bouw de Vlaamse zin:',
              vlaamsTarget:
                  'Ik heb vandaag veel goesting om Nederlands te oefenen.',
              clearDutch: 'Ik heb vandaag veel zin om Nederlands te oefenen.',
              englishMeaning: 'Today I feel very motivated to practice Dutch.',
              wordBank: [
                'vandaag',
                'Ik heb',
                'om Nederlands',
                'veel goesting',
                'te oefenen.',
              ],
              correctWordOrder: [
                'Ik heb',
                'vandaag',
                'veel goesting',
                'om Nederlands',
                'te oefenen.',
              ],
            ),
          ],
        ),
        LessonDefinition(
          id: 'u1_l3',
          unitId: 'u1_groeten',
          title: 'Hulp Vragen',
          subtitle: 'Verstaan & herhalen vragen',
          xpReward: 30,
          exercises: [
            LessonExercise(
              id: 'u1_l3_e1',
              type: ExerciseType.listenPick,
              promptTitle: 'Luister goed. Wat betekent deze beleefde vraag?',
              vlaamsTarget: 'Kunde da nog ne keer herhalen, alstublieft?',
              clearDutch: 'Kunt u dat nog een keer herhalen, alstublieft?',
              englishMeaning: 'Could you repeat that one more time, please?',
              options: [
                'Could you repeat that one more time?',
                'How much do the onions cost?',
                'Is the doctor coming tomorrow?',
              ],
              correctIndex: 0,
              tip: '"Kunde" = kunt ge; "ne keer" = een keer.',
            ),
            LessonExercise(
              id: 'u1_l3_e2',
              type: ExerciseType.speakRepeat,
              promptTitle: 'Zeg hardop dat ge het niet goed verstaat:',
              vlaamsTarget: 'Sorry, ik spreek een beetje Nederlands. Kunde wa trager spreken?',
              clearDutch: 'Sorry, ik spreek een beetje Nederlands. Kunt u wat langzamer spreken?',
              englishMeaning:
                  'Sorry, I speak a little Dutch. Can you speak a bit slower?',
              phoneticHint: 'SOH-ree, ik sprayk uhn BAYT-yuh NAY-dur-lahnts.',
            ),
          ],
        ),
      ],
    ),
    LearningUnit(
      id: 'u2_markt',
      unitNumber: 2,
      title: 'Eenheid 2 • Op de Weekmarkt',
      description: 'Patatten, ajuin, witloof, prijzen & betalen met Bancontact',
      domain: ScenarioDomain.market,
      accentHex: 0xFFF5B74F,
      lessons: [
        LessonDefinition(
          id: 'u2_l1',
          unitId: 'u2_markt',
          title: 'Groenten & Fruit in Vlaanderen',
          subtitle: 'Patatten, ajuin & witloof',
          xpReward: 30,
          exercises: [
            LessonExercise(
              id: 'u2_l1_e1',
              type: ExerciseType.matchPairs,
              promptTitle: 'Koppel de Vlaamse marktwoorden:',
              vlaamsTarget: 'Patatten en ajuin',
              clearDutch: 'Aardappelen en uien',
              englishMeaning: 'Potatoes and onions',
              matchLeft: ['Patatten', 'Ajuin', 'Witloof', 'Appelsien'],
              matchRight: ['Potatoes', 'Onion', 'Belgian chicory', 'Orange'],
              tip: 'Op elke Vlaamse markt gebruikt iedereen deze woorden.',
            ),
            LessonExercise(
              id: 'u2_l1_e2',
              type: ExerciseType.listenPick,
              promptTitle: 'Wat bestelt de klant aan het kraam?',
              vlaamsTarget:
                  'Doe mij maar ne kilo patatten en nen halven kilo ajuin.',
              clearDutch:
                  'Geef mij maar een kilo aardappelen en een halve kilo uien.',
              englishMeaning:
                  'Give me a kilo of potatoes and half a kilo of onions.',
              options: [
                'A kilo of potatoes and half a kilo of onions.',
                'Four bread rolls and a dark loaf.',
                'A train ticket to Ghent.',
              ],
              correctIndex: 0,
            ),
            LessonExercise(
              id: 'u2_l1_e3',
              type: ExerciseType.buildSentence,
              promptTitle: 'Bestel aardbeien op de markt:',
              vlaamsTarget: 'Mag ik een bakje aardbeien van hier?',
              clearDutch: 'Mag ik een bakje aardbeien van hier?',
              englishMeaning: 'May I have a punnet of strawberries from here?',
              wordBank: ['aardbeien', 'Mag ik', 'van hier?', 'een bakje'],
              correctWordOrder: [
                'Mag ik',
                'een bakje',
                'aardbeien',
                'van hier?',
              ],
            ),
          ],
        ),
        LessonDefinition(
          id: 'u2_l2',
          unitId: 'u2_markt',
          title: 'De Weegschaal & Vragen',
          subtitle: 'Mag da wa meer zijn?',
          xpReward: 30,
          exercises: [
            LessonExercise(
              id: 'u2_l2_e1',
              type: ExerciseType.listenPick,
              promptTitle: 'De verkoper weegt uw groenten en vraagt iets. Wat bedoelt hij?',
              vlaamsTarget: 'Mag da wa meer zijn of ist goe azoe?',
              clearDutch: 'Mag dat wat meer zijn, of is het goed zo?',
              englishMeaning: 'Can it be a bit more, or is it fine like this?',
              options: [
                'Is a little extra weight okay, or keep it as is?',
                'Would you like me to slice your bread?',
                'Do you have your hospital sticker?',
              ],
              correctIndex: 0,
              tip: 'Antwoord vlot: "Das goe azoe, merci!" of "Ja, das zeker goe!"',
            ),
            LessonExercise(
              id: 'u2_l2_e2',
              type: ExerciseType.speakRepeat,
              promptTitle: 'Antwoord de marktkramer:',
              vlaamsTarget: 'Das goe azoe, merci! Hebde ook e zakje?',
              clearDutch: 'Dat is goed zo, dank u! Hebt u ook een tasje?',
              englishMeaning:
                  'That is fine like this, thank you! Do you also have a bag?',
              phoneticHint: 'dahs KHOO ah-ZOO, mehr-SEE!',
            ),
          ],
        ),
        LessonDefinition(
          id: 'u2_l3',
          unitId: 'u2_markt',
          title: 'Afrekenen & Bancontact',
          subtitle: 'Prijzen verstaan & betalen',
          xpReward: 35,
          exercises: [
            LessonExercise(
              id: 'u2_l3_e1',
              type: ExerciseType.listenPick,
              promptTitle: 'Hoeveel moet ge betalen?',
              vlaamsTarget:
                  'Dat maakt samen zes euro twintig. Betaalde me Bancontact?',
              clearDutch:
                  'Dat is samen zes euro twintig. Betaalt u met Bancontact?',
              englishMeaning:
                  'Together that is 6.20 euros. Are you paying by Bancontact?',
              options: [
                '6.20 euros, paying with debit card (Bancontact).',
                '16.20 euros, cash only.',
                '2.60 euros, receipt inside.',
              ],
              correctIndex: 0,
            ),
            LessonExercise(
              id: 'u2_l3_e2',
              type: ExerciseType.visualChoice,
              promptTitle:
                  'Ge wilt met uw bankkaart betalen in België. Wat zegt ge?',
              vlaamsTarget: 'Kan ik met Bancontact betalen, alstublieft?',
              clearDutch: 'Kan ik met Bancontact betalen, alstublieft?',
              englishMeaning: 'Can I pay with Bancontact, please?',
              visualIconKey: 'card',
              options: [
                'Kan ik met Bancontact betalen, alstublieft?',
                'Waar is mijn doktersbriefje?',
                'Ik zoek bus drie naar het plein.',
              ],
              correctIndex: 0,
            ),
          ],
        ),
      ],
    ),
    LearningUnit(
      id: 'u3_bakker',
      unitNumber: 3,
      title: 'Eenheid 3 • Bakker & Supermarkt',
      description: 'Pistolets, koffiekoeken, gesneden brood & Colruyt kassa',
      domain: ScenarioDomain.bakery,
      accentHex: 0xFFF472B6,
      lessons: [
        LessonDefinition(
          id: 'u3_l1',
          unitId: 'u3_bakker',
          title: 'Bij de Warme Bakker',
          subtitle: 'Pistolets & gesneden brood',
          xpReward: 30,
          exercises: [
            LessonExercise(
              id: 'u3_l1_e1',
              type: ExerciseType.listenPick,
              promptTitle:
                  'De bakkerin stelt een snelle vraag. Wat bedoelt ze?',
              vlaamsTarget: 'Mag da wit brood gesneden zijn of heel laten?',
              clearDutch:
                  'Moet dat witte brood gesneden worden, of heel blijven?',
              englishMeaning:
                  'Should that white bread be sliced or left whole?',
              options: [
                'Do you want the loaf sliced or left whole?',
                'Do you want four croissants instead?',
                'Would you like a plastic bag?',
              ],
              correctIndex: 0,
            ),
            LessonExercise(
              id: 'u3_l1_e2',
              type: ExerciseType.buildSentence,
              promptTitle: 'Bestel voor het ontbijt:',
              vlaamsTarget:
                  'Vier witte pistolets en één bruin brood, gesneden graag.',
              clearDutch:
                  'Vier witte broodjes en één bruin brood, gesneden graag.',
              englishMeaning:
                  'Four white rolls and one brown loaf, sliced please.',
              wordBank: [
                'en één bruin brood,',
                'Vier witte pistolets',
                'gesneden graag.',
              ],
              correctWordOrder: [
                'Vier witte pistolets',
                'en één bruin brood,',
                'gesneden graag.',
              ],
            ),
            LessonExercise(
              id: 'u3_l1_e3',
              type: ExerciseType.speakRepeat,
              promptTitle: 'Zeg dat het genoeg is:',
              vlaamsTarget: 'Ja, graag gesneden! Voor de rest niets, merci.',
              clearDutch: 'Ja, graag gesneden! Verder niets, dank u.',
              englishMeaning: 'Yes, sliced please! Nothing else, thank you.',
            ),
          ],
        ),
        LessonDefinition(
          id: 'u3_l2',
          unitId: 'u3_bakker',
          title: 'Aan de Kassa (Colruyt / Delhaize)',
          subtitle: 'Kassaticket & zakje',
          xpReward: 30,
          exercises: [
            LessonExercise(
              id: 'u3_l2_e1',
              type: ExerciseType.listenPick,
              promptTitle: 'Wat vraagt de kassierster aan het einde?',
              vlaamsTarget:
                  'Wilt u uw kassaticket erbij en hebde een zakje mee?',
              clearDutch: 'Wilt u uw kassabon erbij en hebt u een tas mee?',
              englishMeaning:
                  'Do you want your receipt and did you bring a bag?',
              options: [
                'Do you want the receipt and do you have a bag?',
                'Do you have your residence card?',
                'Where does it hurt?',
              ],
              correctIndex: 0,
            ),
            LessonExercise(
              id: 'u3_l2_e2',
              type: ExerciseType.matchPairs,
              promptTitle: 'Koppel supermarktwoorden:',
              vlaamsTarget: 'Kassaticket & Zakje',
              clearDutch: 'Kassabon & Tasje',
              englishMeaning: 'Receipt & Bag',
              matchLeft: ['Kassaticket', 'Zakje', 'Pistolet', 'Koffiekoek'],
              matchRight: [
                'Receipt',
                'Shopping bag',
                'Crispy roll',
                'Sweet pastry',
              ],
            ),
          ],
        ),
      ],
    ),
    LearningUnit(
      id: 'u4_ziekenhuis',
      unitNumber: 4,
      title: 'Eenheid 4 • Dokter & Ziekenhuis',
      description:
          'Spoed, mutualiteit, klever, pijn uitleggen & doktersbriefje',
      domain: ScenarioDomain.hospital,
      accentHex: 0xFF38BDF8,
      lessons: [
        LessonDefinition(
          id: 'u4_l1',
          unitId: 'u4_ziekenhuis',
          title: 'Aan de Inschrijfbalie',
          subtitle: 'Identiteitskaart, klever & spoed',
          xpReward: 35,
          exercises: [
            LessonExercise(
              id: 'u4_l1_e1',
              type: ExerciseType.listenPick,
              promptTitle: 'De verpleegkundige aan de balie vraagt u iets:',
              vlaamsTarget: 'Hebde uw identiteitskaart en ne klever van de mutualiteit bij?',
              clearDutch: 'Hebt u uw identiteitskaart en een sticker van het ziekenfonds bij u?',
              englishMeaning:
                  'Do you have your ID card and health fund sticker with you?',
              options: [
                'Do you have your ID card and mutualiteit sticker?',
                'How many pills do you take daily?',
                'Is the waiting room upstairs?',
              ],
              correctIndex: 0,
              tip: 'Neem in België altijd uw eID én een gele/roze klever van het ziekenfonds mee.',
            ),
            LessonExercise(
              id: 'u4_l1_e2',
              type: ExerciseType.buildSentence,
              promptTitle: 'Meld u aan op de spoed:',
              vlaamsTarget: 'Ik kom voor spoed. Hier is mijn identiteitskaart.',
              clearDutch:
                  'Ik kom voor spoedgevallen. Hier is mijn identiteitskaart.',
              englishMeaning: 'I am here for emergency. Here is my ID card.',
              wordBank: [
                'Hier is',
                'Ik kom',
                'mijn identiteitskaart.',
                'voor spoed.',
              ],
              correctWordOrder: [
                'Ik kom',
                'voor spoed.',
                'Hier is',
                'mijn identiteitskaart.',
              ],
            ),
          ],
        ),
        LessonDefinition(
          id: 'u4_l2',
          unitId: 'u4_ziekenhuis',
          title: 'Pijn & Symptomen Beschrijven',
          subtitle: 'Waar doet het juist pijn?',
          xpReward: 35,
          exercises: [
            LessonExercise(
              id: 'u4_l2_e1',
              type: ExerciseType.listenPick,
              promptTitle: 'Wat vraagt de dokter tijdens het onderzoek?',
              vlaamsTarget: 'Zeg ne keer, waar doet het juist pijn en sinds wanneer hebde koorts?',
              clearDutch: 'Vertelt u eens, waar doet het precies pijn en sinds wanneer hebt u koorts?',
              englishMeaning: 'Tell me, where exactly does it hurt and since when do you have fever?',
              options: [
                'Where exactly does it hurt and since when do you have fever?',
                'Did you come by train or by bus?',
                'Would you like a receipt for the pharmacy?',
              ],
              correctIndex: 0,
            ),
            LessonExercise(
              id: 'u4_l2_e2',
              type: ExerciseType.speakRepeat,
              promptTitle: 'Oefen uw klacht bij de dokter:',
              vlaamsTarget: 'Ik heb sinds gisteren pijn in mijn buik en ik voel mij ambetant.',
              clearDutch: 'Ik heb sinds gisteren pijn in mijn buik en ik voel mij naar.',
              englishMeaning:
                  'I have had stomach pain since yesterday and feel unwell.',
              tip: '"Ambetant" betekent ongemakkelijk / niet lekker.',
            ),
          ],
        ),
        LessonDefinition(
          id: 'u4_l3',
          unitId: 'u4_ziekenhuis',
          title: 'Doktersbriefje & Geruststelling',
          subtitle: 'De dokter komt sebiet',
          xpReward: 35,
          exercises: [
            LessonExercise(
              id: 'u4_l3_e1',
              type: ExerciseType.listenPick,
              promptTitle: 'Luister naar de geruststelling in de wachtzaal:',
              vlaamsTarget:
                  'Ge moet nie bang zijn, de dokter roept u sebiet binnen.',
              clearDutch: 'U hoeft niet bang te zijn, de dokter roept u zo meteen binnen.',
              englishMeaning:
                  'Do not worry, the doctor will call you in shortly.',
              options: [
                'Do not worry, the doctor will call you in shortly.',
                'The hospital is closing in five minutes.',
                'You must go to the town hall first.',
              ],
              correctIndex: 0,
            ),
            LessonExercise(
              id: 'u4_l3_e2',
              type: ExerciseType.buildSentence,
              promptTitle: 'Vraag om een attest voor uw werkgever:',
              vlaamsTarget:
                  'Kunde mij een doktersbriefje voor mijn werk geven?',
              clearDutch: 'Kunt u mij een ziektebriefje voor mijn werk geven?',
              englishMeaning: 'Can you give me a sick note for my work?',
              wordBank: [
                'voor mijn werk',
                'Kunde mij',
                'geven?',
                'een doktersbriefje',
              ],
              correctWordOrder: [
                'Kunde mij',
                'een doktersbriefje',
                'voor mijn werk',
                'geven?',
              ],
            ),
          ],
        ),
      ],
    ),
    LearningUnit(
      id: 'u5_apotheek',
      unitNumber: 5,
      title: 'Eenheid 5 • De Apotheek',
      description: 'Voorschrift op eID, frigo, pillekes & apotheek van wacht',
      domain: ScenarioDomain.pharmacy,
      accentHex: 0xFF60A5FA,
      lessons: [
        LessonDefinition(
          id: 'u5_l1',
          unitId: 'u5_apotheek',
          title: 'Voorschrift & Dosering',
          subtitle: 'Geen recept maar voorschrift!',
          xpReward: 30,
          exercises: [
            LessonExercise(
              id: 'u5_l1_e1',
              type: ExerciseType.listenPick,
              promptTitle: 'Wat legt de apotheker uit?',
              vlaamsTarget: 'Neemt er eentje smorgens en eentje savonds, en zet de siroop in de frigo.',
              clearDutch: "Neem er één 's morgens en één 's avonds, en zet de siroop in de koelkast.",
              englishMeaning: 'Take one in the morning and one in the evening, and put the syrup in the fridge.',
              options: [
                'One morning, one evening, keep syrup in the fridge.',
                'Take three pills before driving only.',
                'Come back next month with your receipt.',
              ],
              correctIndex: 0,
            ),
            LessonExercise(
              id: 'u5_l1_e2',
              type: ExerciseType.matchPairs,
              promptTitle: 'Koppel apotheekwoorden:',
              vlaamsTarget: 'Voorschrift & Frigo',
              clearDutch: 'Recept & Koelkast',
              englishMeaning: 'Prescription & Fridge',
              matchLeft: [
                'Voorschrift',
                'Frigo',
                'Pilleke',
                'Apotheek van wacht',
              ],
              matchRight: [
                'Prescription',
                'Refrigerator',
                'Small pill',
                'On-duty pharmacy',
              ],
            ),
          ],
        ),
      ],
    ),
    LearningUnit(
      id: 'u6_gemeente_vervoer',
      unitNumber: 6,
      title: 'Eenheid 6 • Gemeente, Werk & Vervoer',
      description: 'Inschrijven, wijkagent, NMBS spoor & De Lijn bus',
      domain: ScenarioDomain.municipality,
      accentHex: 0xFFA78BFA,
      lessons: [
        LessonDefinition(
          id: 'u6_l1',
          unitId: 'u6_gemeente_vervoer',
          title: 'Gemeentehuis & Wijkagent',
          subtitle: 'Inschrijving & afspraak',
          xpReward: 35,
          exercises: [
            LessonExercise(
              id: 'u6_l1_e1',
              type: ExerciseType.listenPick,
              promptTitle: 'Wat zegt de loketbediende van de gemeente?',
              vlaamsTarget: 'De wijkagent komt binnen de twee weken langs op uw nieuw adres.',
              clearDutch: 'De wijkagent komt binnen twee weken langs op uw nieuwe adres.',
              englishMeaning: 'The neighborhood police officer will visit your new address within two weeks.',
              options: [
                'The local officer will verify your new address within two weeks.',
                'You must pay fifty euros at the supermarket.',
                'Your train departs from track four.',
              ],
              correctIndex: 0,
            ),
            LessonExercise(
              id: 'u6_l1_e2',
              type: ExerciseType.speakRepeat,
              promptTitle: 'Spreek aan het loket:',
              vlaamsTarget:
                  'Goeiedag, ik heb een afspraak om mij in te schrijven.',
              clearDutch:
                  'Goedendag, ik heb een afspraak om mij in te schrijven.',
              englishMeaning: 'Good day, I have an appointment to register.',
            ),
          ],
        ),
        LessonDefinition(
          id: 'u6_l2',
          unitId: 'u6_gemeente_vervoer',
          title: 'Trein & Bus (NMBS / De Lijn)',
          subtitle: 'Spoor, vertraging & overstappen',
          xpReward: 35,
          exercises: [
            LessonExercise(
              id: 'u6_l2_e1',
              type: ExerciseType.listenPick,
              promptTitle: 'Luister naar de omroep op het station:',
              vlaamsTarget: 'Den trein naar Gent heeft tien minuten vertraging en vertrekt op spoor vier.',
              clearDutch: 'De trein naar Gent heeft tien minuten vertraging en vertrekt van spoor vier.',
              englishMeaning: 'The train to Ghent has a 10-minute delay and departs on track 4.',
              options: [
                'Train to Ghent is 10 mins delayed, track 4.',
                'Train to Antwerp is cancelled.',
                'Bus 3 stops at the bakery.',
              ],
              correctIndex: 0,
            ),
          ],
        ),
      ],
    ),
    LearningUnit(
      id: 'u7_tussentaal',
      unitNumber: 7,
      title: 'Eenheid 7 • Kraak de Tussentaal',
      description:
          'Versta snelle spreektaal: wa doedegij, hebde, das, nie, sebiet',
      domain: ScenarioDomain.daily,
      accentHex: 0xFF34D399,
      lessons: [
        LessonDefinition(
          id: 'u7_l1',
          unitId: 'u7_tussentaal',
          title: 'Gij / Ge & Enclitische Werkwoorden',
          subtitle: 'Hebde, kunde, moete & doedegij',
          xpReward: 40,
          exercises: [
            LessonExercise(
              id: 'u7_l1_e1',
              type: ExerciseType.matchPairs,
              promptTitle: 'Koppel Vlaamse spreektaal aan Standaardnederlands:',
              vlaamsTarget: 'Wa doedegij?',
              clearDutch: 'Wat doe jij?',
              englishMeaning: 'What are you doing?',
              matchLeft: ['Hebde', 'Kunde', 'Ge zijt', 'Doedegij'],
              matchRight: ['Heb jij', 'Kun jij', 'Jij bent', 'Doe jij'],
            ),
            LessonExercise(
              id: 'u7_l1_e2',
              type: ExerciseType.listenPick,
              promptTitle: 'Versta de snelle zin in volle Tussentaal:',
              vlaamsTarget:
                  'Awel, wa doedegij sebiet? Hebde tijd voor een babbelke?',
              clearDutch:
                  'Nou, wat doe jij zo meteen? Heb jij tijd voor een praatje?',
              englishMeaning: 'Well, what are you doing shortly? Do you have time for a chat?',
              options: [
                'What are you doing shortly? Time for a chat?',
                'Where did you park your car today?',
                'Please show your identity card at the counter.',
              ],
              correctIndex: 0,
            ),
          ],
        ),
        LessonDefinition(
          id: 'u7_l2',
          unitId: 'u7_tussentaal',
          title: 'Samentrekkingen & Ne/Nen',
          subtitle: 'Das nie erg, \'k heb, \'t is',
          xpReward: 40,
          exercises: [
            LessonExercise(
              id: 'u7_l2_e1',
              type: ExerciseType.listenPick,
              promptTitle: 'Wat zegt uw collega?',
              vlaamsTarget:
                  "'t Is nie erg zenne, 'k heb da zelf al ne keer gedaan.",
              clearDutch:
                  'Het is niet erg hoor, ik heb dat zelf al eens gedaan.',
              englishMeaning:
                  'It is fine really, I have already done that myself once.',
              options: [
                'No worries at all, I have done that myself before.',
                'I am very angry because it is late.',
                'We need to buy two kilos of onions.',
              ],
              correctIndex: 0,
            ),
            LessonExercise(
              id: 'u7_l2_e2',
              type: ExerciseType.speakRepeat,
              promptTitle: 'Zeg op z’n Vlaams:',
              vlaamsTarget: 'Das heel plezant, merci!',
              clearDutch: 'Dat is heel leuk, dank u!',
              englishMeaning: 'That is very nice, thank you!',
            ),
          ],
        ),
      ],
    ),
    LearningUnit(
      id: 'u8_verhalen',
      unitNumber: 8,
      title: 'Eenheid 8 • Vlaamse Verhalen & Gesprekken',
      description:
          'Lange luisterfragmenten, buren, weer & vloeiend converseren',
      domain: ScenarioDomain.daily,
      accentHex: 0xFFFB7185,
      lessons: [
        LessonDefinition(
          id: 'u8_l1',
          unitId: 'u8_verhalen',
          title: 'Een Weekend op de Markt & Bakker',
          subtitle: 'Verhaal beluisteren en begrijpen',
          xpReward: 50,
          exercises: [
            LessonExercise(
              id: 'u8_l1_e1',
              type: ExerciseType.listenPick,
              promptTitle: 'Luister naar het korte verhaal van Sofie in Gent:',
              vlaamsTarget: 'Op zaterdagmorgen ga ekik altijd eerst naar de warme bakker voor vier pistolets, en daarna koop ik verse patatten op de markt.',
              clearDutch: 'Op zaterdagochtend ga ik altijd eerst naar de bakker voor vier broodjes, en daarna koop ik verse aardappelen op de markt.',
              englishMeaning: 'On Saturday morning I always go to the bakery first for four bread rolls, and afterwards I buy fresh potatoes at the market.',
              options: [
                'First bakery for rolls, then fresh potatoes at the market.',
                'First hospital for a sticker, then the train to Brussels.',
                'First pharmacy for medicine, then town hall.',
              ],
              correctIndex: 0,
            ),
            LessonExercise(
              id: 'u8_l1_e2',
              type: ExerciseType.speakRepeat,
              promptTitle: 'Vertel zelf over uw dag in Vlaanderen:',
              vlaamsTarget:
                  'Vandaag ga ik naar de markt en ik oefen Vlaams met AURA.',
              clearDutch:
                  'Vandaag ga ik naar de markt en ik oefen Vlaams met AURA.',
              englishMeaning:
                  'Today I go to the market and practice Flemish with AURA.',
            ),
          ],
        ),
      ],
    ),
  ];

  static int get totalLessonsCount =>
      units.fold(0, (sum, u) => sum + u.lessons.length);
}
