/// Locally stored single-user athlete profile and preferences.
class UserProfile {
  const UserProfile({
    this.name = 'Athlete',
    this.photoPath,
    this.weightKg = 70.0,
    this.useMiles = false,
    this.weeklyGoalKm = 25.0,
  });

  final String name;
  final String? photoPath;
  final double weightKg;
  final bool useMiles;
  final double weeklyGoalKm;

  UserProfile copyWith({
    String? name,
    String? photoPath,
    bool clearPhoto = false,
    double? weightKg,
    bool? useMiles,
    double? weeklyGoalKm,
  }) {
    return UserProfile(
      name: name ?? this.name,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      weightKg: weightKg ?? this.weightKg,
      useMiles: useMiles ?? this.useMiles,
      weeklyGoalKm: weeklyGoalKm ?? this.weeklyGoalKm,
    );
  }
}
