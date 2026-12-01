import '../../../core/utils/nutrition_calculator.dart';

class UserProfile {
  const UserProfile({
    required this.userId,
    this.fullName,
    required this.gender,
    required this.birthDate,
    required this.heightCm,
    required this.currentWeightKg,
    required this.targetWeightKg,
    required this.lastCalibratedKg,
    required this.activityLevel,
    required this.timezone,
  });

  final String userId;
  final String? fullName;
  final Gender gender;
  final DateTime birthDate;
  final double heightCm;
  final double currentWeightKg;
  final double targetWeightKg;
  final double lastCalibratedKg;
  final ActivityLevel activityLevel;
  final String timezone;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final birthRaw = json['birthDate'] as String? ?? '1998-05-14';
    return UserProfile(
      userId: json['userId'] as String? ?? '',
      fullName: json['fullName'] as String?,
      gender: Gender.fromApi(json['gender'] as String? ?? 'MALE'),
      birthDate: DateTime.tryParse(birthRaw) ?? DateTime(1998, 5, 14),
      heightCm: (json['heightCm'] as num?)?.toDouble() ?? 170,
      currentWeightKg: (json['currentWeightKg'] as num?)?.toDouble() ?? 68,
      targetWeightKg: (json['targetWeightKg'] as num?)?.toDouble() ?? 62,
      lastCalibratedKg: (json['lastCalibratedKg'] as num?)?.toDouble() ?? 68,
      activityLevel: ActivityLevel.fromApi(
        json['activityLevel'] as String? ?? 'MODERATE',
      ),
      timezone: json['timezone'] as String? ?? 'Asia/Jakarta',
    );
  }
}
