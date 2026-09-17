part of '../health.dart';

enum ActivityMoveMode { activeEnergy, appleMoveTime }

/// Daily HealthKit totals in kcal, minutes, and stand-hour counts. Missing
/// quantities remain null; values above the goal are deliberately not clamped.
@immutable
class ActivitySummary {
  const ActivitySummary({
    required this.moveMode,
    this.activeEnergyBurned,
    this.activeEnergyBurnedGoal,
    this.appleMoveTime,
    this.appleMoveTimeGoal,
    this.appleExerciseTime,
    this.exerciseTimeGoal,
    this.appleStandHours,
    this.standHoursGoal,
  });

  final ActivityMoveMode moveMode;
  final double? activeEnergyBurned, activeEnergyBurnedGoal;
  final double? appleMoveTime, appleMoveTimeGoal;
  final double? appleExerciseTime, exerciseTimeGoal;
  final double? appleStandHours, standHoursGoal;

  factory ActivitySummary.fromMap(Map<String, dynamic> map) {
    double? value(String key) => (map[key] as num?)?.toDouble();
    return ActivitySummary(
      moveMode: ActivityMoveMode.values.byName(map['moveMode'] as String),
      activeEnergyBurned: value('activeEnergyBurned'),
      activeEnergyBurnedGoal: value('activeEnergyBurnedGoal'),
      appleMoveTime: value('appleMoveTime'),
      appleMoveTimeGoal: value('appleMoveTimeGoal'),
      appleExerciseTime: value('appleExerciseTime'),
      exerciseTimeGoal: value('exerciseTimeGoal'),
      appleStandHours: value('appleStandHours'),
      standHoursGoal: value('standHoursGoal'),
    );
  }

  Map<String, dynamic> toMap() => {
    'moveMode': moveMode.name,
    'activeEnergyBurned': activeEnergyBurned,
    'activeEnergyBurnedGoal': activeEnergyBurnedGoal,
    'appleMoveTime': appleMoveTime,
    'appleMoveTimeGoal': appleMoveTimeGoal,
    'appleExerciseTime': appleExerciseTime,
    'exerciseTimeGoal': exerciseTimeGoal,
    'appleStandHours': appleStandHours,
    'standHoursGoal': standHoursGoal,
  };
}
