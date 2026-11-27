/// Model for tracking user daily login activity
class ActivityModel {
  final String userId;
  final Map<String, bool> activeDates; // 'yyyy-MM-dd' -> true

  ActivityModel({
    required this.userId,
    required this.activeDates,
  });

  factory ActivityModel.fromJson(String uid, Map<dynamic, dynamic>? json) {
    if (json == null) {
      return ActivityModel(userId: uid, activeDates: {});
    }
    
    final Map<String, bool> parsedDates = {};
    for (final key in json.keys) {
      if (key is String && json[key] == true) {
        parsedDates[key] = true;
      }
    }
    
    return ActivityModel(
      userId: uid,
      activeDates: parsedDates,
    );
  }

  Map<String, dynamic> toJson() {
    return activeDates;
  }
}
