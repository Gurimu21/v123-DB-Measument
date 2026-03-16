int countPositivePulses(List<int> data) {
  int pulseCount = 0;
  bool inPulse = false;

  for (int value in data) {
    if (value > 0) {
      if (!inPulse) {
        pulseCount++;
        inPulse = true;
      }
    } else {
      inPulse = false;
    }
  }
  return pulseCount;
}

List<double> aggregateFx({required List<int> data}) {
  if (data.isEmpty) {
    return [0.0, 0.0, 0.0, 0.0]; // Return default values for an empty list
  }

  List<double> pulseAverages = [];
  int pulseCount = 0;
  bool inPulse = false;
  int sumPulse = 0;
  int pulseSize = 0;

  for (int value in data) {
    if (value > 0) {
      if (!inPulse) {
        // New pulse started
        inPulse = true;
        pulseCount++;
        sumPulse = 0;
        pulseSize = 0;
      }
      sumPulse += value;
      pulseSize++;
    } else {
      if (inPulse) {
        // End of pulse, calculate average
        pulseAverages.add(sumPulse / pulseSize);
        inPulse = false;
      }
    }
  }

  // Handle case where last pulse was not added
  if (inPulse && pulseSize > 0) {
    pulseAverages.add(sumPulse / pulseSize);
  }

  // Calculate max, min from pulse averages
  double maxData = pulseAverages.isNotEmpty
      ? pulseAverages.reduce((a, b) => a > b ? a : b)
      : 0.0;
  double minData = pulseAverages.isNotEmpty
      ? pulseAverages.reduce((a, b) => a < b ? a : b)
      : 0.0;
  double averageData = pulseAverages.isNotEmpty
      ? pulseAverages.reduce((a, b) => a + b) / pulseAverages.length
      : 0.0;

  return [maxData, minData, averageData, pulseCount.toDouble()];
}
