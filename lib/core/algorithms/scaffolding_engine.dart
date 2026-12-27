import '../models/vlaams_models.dart';

enum ListeningOutcome {
  understoodQuickly,
  understoodAfterReplay,
  requestedSlowOrXray,
  missedCheck,
}

class AcousticZoomStep {
  const AcousticZoomStep({
    required this.stepIndex,
    required this.title,
    required this.speechRate,
    required this.textToSpeak,
    required this.visualFocusHint,
  });

  final int stepIndex; // 1, 2, or 3
  final String title;
  final double speechRate;
  final String textToSpeak;
  final String visualFocusHint;
}

/// Adaptive listening scaffolding engine grounded in Vandergrift's
/// metacognitive listening cycle: calibrates speech rate, Tussentaal density,
/// and automatic visual X-Ray support based on real-time comprehension signals.
class ScaffoldingEngine {
  ScaffoldingEngine({double initialRate = 0.88, int initialTussentaalLevel = 1})
    : _currentRate = initialRate.clamp(0.68, 1.12),
      _tussentaalLevel = initialTussentaalLevel.clamp(0, 2);

  final List<ListeningOutcome> _history = [];
  double _currentRate;
  int _tussentaalLevel;

  double get currentRate => _currentRate;
  int get tussentaalLevel => _tussentaalLevel;
  List<ListeningOutcome> get history => List.unmodifiable(_history);

  /// Rolling comprehension rate in [0.0, 1.0].
  double get rollingAccuracy {
    if (_history.isEmpty) return 0.78;
    final window = _history.length > 10
        ? _history.sublist(_history.length - 10)
        : _history;
    double score = 0.0;
    for (final e in window) {
      switch (e) {
        case ListeningOutcome.understoodQuickly:
          score += 1.0;
        case ListeningOutcome.understoodAfterReplay:
          score += 0.7;
        case ListeningOutcome.requestedSlowOrXray:
          score += 0.25;
        case ListeningOutcome.missedCheck:
          score += 0.0;
      }
    }
    return (score / window.length).clamp(0.0, 1.0);
  }

  ScaffoldRecommendation recordOutcome(ListeningOutcome outcome) {
    _history.add(outcome);
    final acc = rollingAccuracy;

    String reason;
    switch (outcome) {
      case ListeningOutcome.understoodQuickly:
        _currentRate = (_currentRate + 0.03).clamp(0.68, 1.10);
        if (acc >= 0.84 && _tussentaalLevel < 2) {
          _tussentaalLevel += 1;
          reason = 'Sterk begrip! Snelheid & echt Vlaams lichtjes verhoogd.';
        } else {
          reason = 'Vlot begrepen — tempo klimt richting natuurlijk Vlaams.';
        }
      case ListeningOutcome.understoodAfterReplay:
        reason = 'Goed opgepikt na herhaling; huidig tempo blijft stabiel.';
      case ListeningOutcome.requestedSlowOrXray:
        _currentRate = (_currentRate - 0.08).clamp(0.68, 1.10);
        if (_tussentaalLevel > 0 && acc < 0.60) {
          _tussentaalLevel -= 1;
        }
        reason =
            'Akoestische Zoom actief: trager tempo + reducties uitgelicht.';
      case ListeningOutcome.missedCheck:
        _currentRate = (_currentRate - 0.10).clamp(0.68, 1.10);
        if (_tussentaalLevel > 0) {
          _tussentaalLevel -= 1;
        }
        reason = 'Teruggeschakeld naar helderder Standaardvlaams om vertrouwen op te bouwen.';
    }

    final autoXray =
        acc < 0.65 || outcome == ListeningOutcome.requestedSlowOrXray;
    final pauseMs = acc < 0.55 ? 320 : (acc < 0.78 ? 160 : 0);

    return ScaffoldRecommendation(
      speechRate: double.parse(_currentRate.toStringAsFixed(2)),
      tussentaalLevel: _tussentaalLevel,
      autoShowXray: autoXray,
      chunkPauseMs: pauseMs,
      reason: reason,
    );
  }

  /// Generates a 3-Step Acoustic Zoom progression for the "Ik versta het niet" button.
  AcousticZoomStep buildZoomStep(int step, DecodedSentence decoded) {
    final safeStep = step.clamp(1, 3);
    switch (safeStep) {
      case 1:
        return AcousticZoomStep(
          stepIndex: 1,
          title: 'Stap 1 • Traag in ademgroepen',
          speechRate: (_currentRate - 0.14).clamp(0.65, 0.85),
          textToSpeak: decoded.prosodicChunks.join(' ... '),
          visualFocusHint: 'Luister naar de pauzes tussen betekenisblokken.',
        );
      case 2:
        return AcousticZoomStep(
          stepIndex: 2,
          title: 'Stap 2 • Uitgesproken Standaardnederlands',
          speechRate: 0.82,
          textToSpeak: decoded.clearStandardText,
          visualFocusHint:
              'Alle ingekorte Vlaamse vormen zijn volledig uitgeschreven.',
        );
      default:
        return AcousticZoomStep(
          stepIndex: 3,
          title: 'Stap 3 • Terug op echt Vlaams tempo',
          speechRate: _currentRate.clamp(0.88, 1.02),
          textToSpeak: decoded.rawText,
          visualFocusHint:
              'Hoor nu hoe de woorden aan elkaar kleven in Vlaanderen.',
        );
    }
  }
}
