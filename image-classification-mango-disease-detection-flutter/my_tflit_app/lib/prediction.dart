const leafLabels = ['Gall Midge', 'Healthy', 'Sooty Mould'];
// Provisional operating policy, not a calibrated correctness guarantee.
const confidenceThreshold = 0.70;
const minimumMargin = 0.15;

class Prediction {
  Prediction.fromScores(List<double> values)
      : scores = List.unmodifiable(values) {
    if (scores.length != leafLabels.length ||
        scores.any((v) => !v.isFinite || v < 0 || v > 1) ||
        (scores.fold<double>(0, (sum, v) => sum + v) - 1).abs() > 0.02) {
      throw const FormatException('Expected three finite class probabilities');
    }
  }
  final List<double> scores;
  int get index {
    var best = 0;
    for (var i = 1; i < scores.length; i++) {
      if (scores[i] > scores[best]) best = i;
    }
    return best;
  }

  String get label => leafLabels[index];
  double get confidence => scores[index];
  double get margin {
    final sorted = [...scores]..sort();
    return sorted.last - sorted[sorted.length - 2];
  }

  bool get accepted =>
      confidence >= confidenceThreshold && margin >= minimumMargin;
}
