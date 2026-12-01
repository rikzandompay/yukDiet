import '../../onboarding/domain/daily_target.dart';

class WeightLogEntry {
  const WeightLogEntry({
    required this.id,
    required this.weightKg,
    this.note,
    required this.loggedAt,
  });

  final String id;
  final double weightKg;
  final String? note;
  final DateTime loggedAt;

  factory WeightLogEntry.fromJson(Map<String, dynamic> json) {
    return WeightLogEntry(
      id: json['id'] as String? ?? '',
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 0,
      note: json['note'] as String?,
      loggedAt:
          DateTime.tryParse(json['loggedAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}

class WeightPostResult {
  const WeightPostResult({
    required this.log,
    required this.shouldRecalibrate,
    required this.deltaFromCalibrationKg,
    this.proposedTarget,
  });

  final WeightLogEntry log;
  final bool shouldRecalibrate;
  final double deltaFromCalibrationKg;
  final DailyTarget? proposedTarget;

  factory WeightPostResult.fromJson(Map<String, dynamic> json) {
    final targetRaw = json['proposedTarget'];
    return WeightPostResult(
      log: WeightLogEntry.fromJson(json['log'] as Map<String, dynamic>? ?? {}),
      shouldRecalibrate: json['shouldRecalibrate'] as bool? ?? false,
      deltaFromCalibrationKg:
          (json['deltaFromCalibrationKg'] as num?)?.toDouble() ?? 0,
      proposedTarget: targetRaw is Map<String, dynamic>
          ? DailyTarget.fromJson(targetRaw)
          : null,
    );
  }
}
