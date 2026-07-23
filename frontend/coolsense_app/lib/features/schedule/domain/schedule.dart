import 'package:flutter/material.dart';

class Schedule {
  final int id;
  final int userId;
  final List<int> acIds;
  final String scheduleName;
  final List<int> daysOfWeek; // 0=Mon ... 6=Sun
  final String startTime; // "HH:mm:ss.000Z"
  final String endTime;
  final bool isPowerOn;
  final double temperature;
  final String fanSpeed;
  final String mode;
  final bool ecoMode;
  final bool isActive;
  final DateTime createdAt;

  Schedule({
    required this.id,
    required this.userId,
    required this.acIds,
    required this.scheduleName,
    required this.daysOfWeek,
    required this.startTime,
    required this.endTime,
    required this.isPowerOn,
    required this.temperature,
    required this.fanSpeed,
    required this.mode,
    required this.ecoMode,
    required this.isActive,
    required this.createdAt,
  });

  factory Schedule.fromJson(Map<String, dynamic> json) => Schedule(
        id: json['id'] as int,
        userId: json['user_id'] as int,
        acIds: List<int>.from(json['ac_ids'] as List),
        scheduleName: json['schedule_name'] as String,
        daysOfWeek: List<int>.from(json['days_of_week'] as List),
        startTime: json['start_time'] as String,
        endTime: json['end_time'] as String,
        isPowerOn: json['is_power_on'] as bool? ?? false,
        temperature: (json['temperature'] as num).toDouble(),
        fanSpeed: json['fan_speed'] as String,
        mode: json['mode'] as String,
        ecoMode: json['eco_mode'] as bool? ?? false,
        isActive: json['is_active'] as bool? ?? true,
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  List<bool> get daysAsBoolList =>
      List.generate(7, (i) => daysOfWeek.contains(i));
}

class ScheduleWriteRequest {
  final List<int> acIds;
  final String scheduleName;
  final List<int> daysOfWeek;
  final String startTime;
  final String endTime;
  final bool isPowerOn;
  final double temperature;
  final String fanSpeed;
  final String mode;
  final bool ecoMode;
  final bool? isActive; // only meaningful on update

  ScheduleWriteRequest({
    required this.acIds,
    required this.scheduleName,
    required this.daysOfWeek,
    required this.startTime,
    required this.endTime,
    required this.isPowerOn,
    required this.temperature,
    required this.fanSpeed,
    required this.mode,
    required this.ecoMode,
    this.isActive,
  });

  Map<String, dynamic> toJson() => {
        'ac_ids': acIds,
        'schedule_name': scheduleName,
        'days_of_week': daysOfWeek,
        'start_time': startTime,
        'end_time': endTime,
        'is_power_on': isPowerOn,
        'temperature': temperature,
        'fan_speed': fanSpeed,
        'mode': mode,
        'eco_mode': ecoMode,
        if (isActive != null) 'is_active': isActive,
      };
}

/// Helpers for the "HH:mm:ss.000Z" wire format <-> TimeOfDay used by pickers.
class ScheduleTimeUtils {
  ScheduleTimeUtils._();

  static String toApi(TimeOfDay t) {
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return '$hh:$mm:00.000Z';
  }

  static TimeOfDay fromApi(String s) {
    final parts = s.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  static String display(TimeOfDay t) {
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}