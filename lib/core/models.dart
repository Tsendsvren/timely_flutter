import 'package:flutter/material.dart';

class User {
  String id, name, email, password, role;
  User({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    this.role = 'member',
  });
}

class PointEntry {
  String date;
  int amount;
  String reason;
  String? key;
  String? sourceId;
  PointEntry({
    required this.date,
    required this.amount,
    required this.reason,
    this.key,
    this.sourceId,
  });
}

class Profile {
  List<PointEntry> pointsLog;
  List<PointEntry> spendLog;
  List<String> owned;
  List<String> equipped;
  double gpaTarget;
  int? targetCredits;
  int? targetSemesters;
  Profile({
    List<PointEntry>? pointsLog,
    List<PointEntry>? spendLog,
    List<String>? owned,
    List<String>? equipped,
    this.gpaTarget = 3.5,
    this.targetCredits = 130,
    this.targetSemesters = 9,
  })  : pointsLog = pointsLog ?? [],
        spendLog = spendLog ?? [],
        owned = owned ?? [],
        equipped = equipped ?? [];
}

class Lesson {
  String id, title, room, start, end, userId;
  int weekday;
  Lesson({
    required this.id,
    required this.weekday,
    required this.start,
    required this.end,
    required this.title,
    required this.room,
    this.userId = 'U01',
  });
}

class Commitment {
  String id, userId, title, type, start, end;
  List<int> days;
  Commitment({
    required this.id,
    required this.userId,
    required this.title,
    required this.type,
    required this.days,
    required this.start,
    required this.end,
  });
}

class Task {
  String id, userId, title, course, kind, deadline, priority, status, notes;
  int estimatedMinutes, actualMinutes;
  String? completedAt;
  bool pointsRewarded;
  Task({
    required this.id,
    required this.userId,
    required this.title,
    this.course = '',
    this.kind = 'assignment',
    required this.deadline,
    required this.priority,
    required this.estimatedMinutes,
    this.actualMinutes = 0,
    this.status = 'pending',
    this.notes = '',
    this.completedAt,
    this.pointsRewarded = false,
  });
}

class Block {
  String id, userId, taskId, date, start, end, status;
  bool pointsRewarded;
  Block({
    required this.id,
    required this.userId,
    required this.taskId,
    required this.date,
    required this.start,
    required this.end,
    this.status = 'scheduled',
    this.pointsRewarded = false,
  });
}

class Session {
  String id, userId, taskId, date, status;
  String? blockId;
  int startedAt, plannedMinutes, minutes, pointsEarned;
  int? endedAt;
  Session({
    required this.id,
    required this.userId,
    required this.taskId,
    this.blockId,
    required this.date,
    this.startedAt = 0,
    this.plannedMinutes = 0,
    this.minutes = 0,
    this.pointsEarned = 0,
    this.status = 'stopped',
    this.endedAt,
  });
}

class Grade {
  String id, userId, courseName;
  int credits, attendance, lab, quiz;
  int? exam;
  String? examEnteredAt;
  String examName;
  int examMax;
  List<GradeComponent> components;
  Grade({
    required this.id,
    required this.userId,
    required this.courseName,
    required this.credits,
    this.attendance = 0,
    this.lab = 0,
    this.quiz = 0,
    this.exam,
    this.examEnteredAt,
    this.examName = 'Шалгалт',
    this.examMax = 30,
    List<GradeComponent>? components,
  }) : components = components ?? [];
}

class GradeComponent {
  String id, name;
  int maxScore, score;
  GradeComponent({
    required this.id,
    required this.name,
    required this.maxScore,
    required this.score,
  });
}

class SemesterResult {
  int semester;
  double gpa;
  int credits;
  SemesterResult(
      {required this.semester, required this.gpa, required this.credits});
}

class Look {
  final Color? color;
  final Color? hat;
  final bool glasses;
  final Color? glassesColor;
  final bool crown;
  const Look({
    this.color,
    this.hat,
    this.glasses = false,
    this.glassesColor,
    this.crown = false,
  });

  Look merge(Look o) => Look(
        color: o.color ?? color,
        hat: o.hat ?? hat,
        glasses: o.glasses || glasses,
        glassesColor: o.glassesColor ?? glassesColor,
        crown: o.crown || crown,
      );

  static Look of(Iterable<ShopItem> items) =>
      items.fold(const Look(), (a, i) => a.merge(i.look));
}

class ShopItem {
  String id, name, type;
  int pricePoints;
  bool isActive;
  Look look;
  ShopItem({
    required this.id,
    required this.name,
    required this.type,
    required this.pricePoints,
    this.isActive = true,
    this.look = const Look(),
  });
}

class ActionResult {
  final bool ok;
  final String? error;
  final String? field;
  final int code;
  final int pointsEarned;
  final Object? data;
  const ActionResult.ok({this.code = 200, this.pointsEarned = 0, this.data})
      : ok = true,
        error = null,
        field = null;
  const ActionResult.err(this.error, {this.field, this.code = 422})
      : ok = false,
        pointsEarned = 0,
        data = null;
}
