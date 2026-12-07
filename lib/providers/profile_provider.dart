import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

/// Persists and exposes the local athlete profile, units, weight, and weekly goal.
class ProfileNotifier extends Notifier<UserProfile> {
  static const _kName = 'profile_name';
  static const _kPhoto = 'profile_photo';
  static const _kWeight = 'profile_weight_kg';
  static const _kUseMiles = 'profile_use_miles';
  static const _kWeeklyGoal = 'profile_weekly_goal_km';

  @override
  UserProfile build() {
    _load();
    return const UserProfile();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = UserProfile(
        name: prefs.getString(_kName) ?? 'Athlete',
        photoPath: prefs.getString(_kPhoto),
        weightKg: prefs.getDouble(_kWeight) ?? 70.0,
        useMiles: prefs.getBool(_kUseMiles) ?? false,
        weeklyGoalKm: prefs.getDouble(_kWeeklyGoal) ?? 25.0,
      );
    } catch (_) {
      // Keep defaults if preferences cannot be read.
    }
  }

  Future<void> updateProfile({
    String? name,
    String? photoPath,
    bool clearPhoto = false,
    double? weightKg,
    bool? useMiles,
    double? weeklyGoalKm,
  }) async {
    final next = state.copyWith(
      name: name,
      photoPath: photoPath,
      clearPhoto: clearPhoto,
      weightKg: weightKg,
      useMiles: useMiles,
      weeklyGoalKm: weeklyGoalKm,
    );
    state = next;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kName, next.name);
    if (next.photoPath == null) {
      await prefs.remove(_kPhoto);
    } else {
      await prefs.setString(_kPhoto, next.photoPath!);
    }
    await prefs.setDouble(_kWeight, next.weightKg);
    await prefs.setBool(_kUseMiles, next.useMiles);
    await prefs.setDouble(_kWeeklyGoal, next.weeklyGoalKm);
  }
}

final profileProvider =
    NotifierProvider<ProfileNotifier, UserProfile>(ProfileNotifier.new);
