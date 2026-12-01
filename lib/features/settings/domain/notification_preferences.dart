class NotificationPreferences {
  const NotificationPreferences({
    this.mealReminderOn = true,
    this.breakfastTime = '07:30',
    this.lunchTime = '12:30',
    this.dinnerTime = '18:30',
    this.waterReminderOn = true,
    this.waterIntervalHours = 2,
    this.weighInReminderOn = true,
    this.weighInDayOfWeek = 1,
    this.workoutReminderOn = true,
    this.quotaAlertOn = true,
    this.reEngagementOn = true,
    this.quietHoursStart = '22:00',
    this.quietHoursEnd = '06:00',
  });

  final bool mealReminderOn;
  final String breakfastTime;
  final String lunchTime;
  final String dinnerTime;
  final bool waterReminderOn;
  final int waterIntervalHours;
  final bool weighInReminderOn;
  final int weighInDayOfWeek;
  final bool workoutReminderOn;
  final bool quotaAlertOn;
  final bool reEngagementOn;
  final String quietHoursStart;
  final String quietHoursEnd;

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      mealReminderOn: json['mealReminderOn'] as bool? ?? true,
      breakfastTime: json['breakfastTime'] as String? ?? '07:30',
      lunchTime: json['lunchTime'] as String? ?? '12:30',
      dinnerTime: json['dinnerTime'] as String? ?? '18:30',
      waterReminderOn: json['waterReminderOn'] as bool? ?? true,
      waterIntervalHours: (json['waterIntervalHours'] as num?)?.toInt() ?? 2,
      weighInReminderOn: json['weighInReminderOn'] as bool? ?? true,
      weighInDayOfWeek: (json['weighInDayOfWeek'] as num?)?.toInt() ?? 1,
      workoutReminderOn: json['workoutReminderOn'] as bool? ?? true,
      quotaAlertOn: json['quotaAlertOn'] as bool? ?? true,
      reEngagementOn: json['reEngagementOn'] as bool? ?? true,
      quietHoursStart: json['quietHoursStart'] as String? ?? '22:00',
      quietHoursEnd: json['quietHoursEnd'] as String? ?? '06:00',
    );
  }

  Map<String, dynamic> toJson() => {
    'mealReminderOn': mealReminderOn,
    'breakfastTime': breakfastTime,
    'lunchTime': lunchTime,
    'dinnerTime': dinnerTime,
    'waterReminderOn': waterReminderOn,
    'waterIntervalHours': waterIntervalHours,
    'weighInReminderOn': weighInReminderOn,
    'weighInDayOfWeek': weighInDayOfWeek,
    'workoutReminderOn': workoutReminderOn,
    'quotaAlertOn': quotaAlertOn,
    'reEngagementOn': reEngagementOn,
    'quietHoursStart': quietHoursStart,
    'quietHoursEnd': quietHoursEnd,
  };

  NotificationPreferences copyWith({
    bool? mealReminderOn,
    String? breakfastTime,
    String? lunchTime,
    String? dinnerTime,
    bool? waterReminderOn,
    int? waterIntervalHours,
    bool? weighInReminderOn,
    int? weighInDayOfWeek,
    bool? workoutReminderOn,
    bool? quotaAlertOn,
    bool? reEngagementOn,
    String? quietHoursStart,
    String? quietHoursEnd,
  }) {
    return NotificationPreferences(
      mealReminderOn: mealReminderOn ?? this.mealReminderOn,
      breakfastTime: breakfastTime ?? this.breakfastTime,
      lunchTime: lunchTime ?? this.lunchTime,
      dinnerTime: dinnerTime ?? this.dinnerTime,
      waterReminderOn: waterReminderOn ?? this.waterReminderOn,
      waterIntervalHours: waterIntervalHours ?? this.waterIntervalHours,
      weighInReminderOn: weighInReminderOn ?? this.weighInReminderOn,
      weighInDayOfWeek: weighInDayOfWeek ?? this.weighInDayOfWeek,
      workoutReminderOn: workoutReminderOn ?? this.workoutReminderOn,
      quotaAlertOn: quotaAlertOn ?? this.quotaAlertOn,
      reEngagementOn: reEngagementOn ?? this.reEngagementOn,
      quietHoursStart: quietHoursStart ?? this.quietHoursStart,
      quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
    );
  }
}
