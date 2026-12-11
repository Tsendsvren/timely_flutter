// mocks/data.js-ийн Dart хувилбар.
import 'package:flutter/material.dart';
import '../core/dates.dart';
import '../core/models.dart';

class SeedData {
  int seq = 100;
  int purchases = 312;
  final List<User> users;
  final Map<String, Profile> profiles;
  final List<Lesson> lessons;
  final List<Task> tasks;
  final List<Block> blocks;
  final List<Commitment> commitments;
  final List<Session> sessions;
  final List<Grade> grades;
  final Map<String, List<SemesterResult?>> semesters;
  final List<ShopItem> shopItems;

  SeedData({
    required this.users,
    required this.profiles,
    required this.lessons,
    required this.tasks,
    required this.blocks,
    required this.commitments,
    required this.sessions,
    required this.grades,
    required this.semesters,
    required this.shopItems,
  });

  /// Supabase горимд: нэвтрээгүй үеийн хоосон төлөв.
  factory SeedData.empty() => SeedData(
        users: <User>[],
        profiles: <String, Profile>{},
        lessons: <Lesson>[],
        tasks: <Task>[],
        blocks: <Block>[],
        commitments: <Commitment>[],
        sessions: <Session>[],
        grades: <Grade>[],
        semesters: <String, List<SemesterResult?>>{},
        shopItems: <ShopItem>[],
      );
}

SeedData buildSeed() {
  final y = addDays(today, -1);
  final t1 = addDays(today, 1);

  final lessons = <Lesson>[
    Lesson(
        id: 'L1',
        weekday: 0,
        start: '09:00',
        end: '10:30',
        title: 'Дискрет математик',
        room: 'Б-203'),
    Lesson(
        id: 'L2',
        weekday: 0,
        start: '14:00',
        end: '15:30',
        title: 'Өгөгдлийн сан',
        room: 'Б-105'),
    Lesson(
        id: 'L3',
        weekday: 1,
        start: '08:30',
        end: '10:00',
        title: 'Алгоритм',
        room: 'А-301'),
    Lesson(
        id: 'L4',
        weekday: 2,
        start: '09:00',
        end: '10:30',
        title: 'Дискрет математик',
        room: 'Б-203'),
    Lesson(
        id: 'L5',
        weekday: 2,
        start: '14:00',
        end: '15:30',
        title: 'Өгөгдлийн сан',
        room: 'Б-105'),
    Lesson(
        id: 'L6',
        weekday: 3,
        start: '08:30',
        end: '10:00',
        title: 'Алгоритм',
        room: 'А-301'),
    Lesson(
        id: 'L7',
        weekday: 3,
        start: '13:00',
        end: '14:30',
        title: 'Вэб программчлал',
        room: 'Л-12'),
    Lesson(
        id: 'L8',
        weekday: 4,
        start: '09:00',
        end: '10:30',
        title: 'Вэб программчлал',
        room: 'Л-12'),
  ];

  final sessions = <Session>[
    Session(
        id: 'F01',
        userId: 'U01',
        taskId: 'T02',
        date: y,
        minutes: 142,
        pointsEarned: 85),
  ];

  // U01-ийн өмнөх 1250 онооноос өмнөх focus session-ы 85-ыг тусад нь тэмдэглэнэ (AppContext-тэй адил).
  final u01Log = <PointEntry>[
    for (final s
        in sessions.where((s) => s.userId == 'U01' && s.pointsEarned > 0))
      PointEntry(
        date: s.date,
        amount: s.pointsEarned,
        reason: 'Өмнөх focus session',
        key: 'legacy-session:${s.id}',
        sourceId: s.id,
      ),
  ];
  final legacy = 1250 - u01Log.fold<int>(0, (a, e) => a + e.amount);
  if (legacy > 0) {
    u01Log.add(PointEntry(
        date: today,
        amount: legacy,
        reason: 'Өмнөх онооны үлдэгдэл',
        key: 'legacy-balance'));
  }

  return SeedData(
    users: [
      User(
          id: 'U01',
          name: 'Болормаа Батаа',
          email: 'bolormaa@must.edu.mn',
          password: 'Secret123'),
      User(
          id: 'U99',
          name: 'Админ',
          email: 'admin@must.edu.mn',
          password: 'Admin1234',
          role: 'admin'),
    ],
    profiles: {
      'U01': Profile(
          pointsLog: u01Log,
          owned: ['S01', 'S02'],
          equipped: ['S01'],
          gpaTarget: 3.6),
      'U99': Profile(gpaTarget: 3.6),
    },
    lessons: lessons,
    tasks: [
      Task(
          id: 'T01',
          userId: 'U01',
          title: 'Өгөгдлийн сангийн лаб 3 — тайлан',
          course: 'Өгөгдлийн сан',
          kind: 'lab',
          deadline: t1,
          priority: 'high',
          estimatedMinutes: 90,
          actualMinutes: 54),
      Task(
          id: 'T02',
          userId: 'U01',
          title: 'Алгоритмын сорилын бэлтгэл',
          course: 'Алгоритм',
          kind: 'quiz',
          deadline: addDays(today, 4),
          priority: 'med',
          estimatedMinutes: 60,
          actualMinutes: 45),
      Task(
          id: 'T03',
          userId: 'U01',
          title: 'Дискрет математикийн бие даалт',
          course: 'Дискрет математик',
          kind: 'assignment',
          deadline: addDays(today, 8),
          priority: 'low',
          estimatedMinutes: 120),
      Task(
          id: 'T04',
          userId: 'U01',
          title: 'Вэб төслийн ноорог',
          course: 'Вэб программчлал',
          kind: 'assignment',
          deadline: addDays(today, -2),
          priority: 'med',
          estimatedMinutes: 180,
          actualMinutes: 175,
          status: 'completed'),
    ],
    blocks: [
      Block(
          id: 'B01',
          userId: 'U01',
          taskId: 'T01',
          date: today,
          start: '11:00',
          end: '12:30'),
      Block(
          id: 'B02',
          userId: 'U01',
          taskId: 'T02',
          date: today,
          start: '19:30',
          end: '21:00'),
      Block(
          id: 'B03',
          userId: 'U01',
          taskId: 'T01',
          date: y,
          start: '14:00',
          end: '15:30',
          status: 'missed'),
      Block(
          id: 'B04',
          userId: 'U01',
          taskId: 'T03',
          date: t1,
          start: '11:00',
          end: '13:00'),
      Block(
          id: 'B05',
          userId: 'U01',
          taskId: 'T02',
          date: y,
          start: '11:00',
          end: '12:00',
          status: 'done'),
      Block(
          id: 'B06',
          userId: 'U01',
          taskId: 'T04',
          date: y,
          start: '16:00',
          end: '18:00',
          status: 'done'),
      Block(
          id: 'B07',
          userId: 'U01',
          taskId: 'T03',
          date: y,
          start: '19:00',
          end: '20:30',
          status: 'done'),
    ],
    commitments: [
      Commitment(
          id: 'C01',
          userId: 'U01',
          title: 'Part-time ажил — кофе шоп',
          type: 'job',
          days: [1],
          start: '13:00',
          end: '17:00'),
      Commitment(
          id: 'C02',
          userId: 'U01',
          title: 'Робот клубын уулзалт',
          type: 'club',
          days: [0, 3],
          start: '16:00',
          end: '18:00'),
      Commitment(
          id: 'C03',
          userId: 'U01',
          title: 'Өглөөний гүйлт',
          type: 'habit',
          days: [0, 1, 2, 3, 4, 5, 6],
          start: '07:00',
          end: '07:30'),
      Commitment(
          id: 'C04',
          userId: 'U01',
          title: 'Англи хэлний дадал',
          type: 'habit',
          days: [5],
          start: '10:00',
          end: '12:00'),
    ],
    sessions: sessions,
    grades: [
      Grade(
          id: 'G01',
          userId: 'U01',
          courseName: 'Өгөгдлийн сан',
          credits: 3,
          attendance: 10,
          lab: 27,
          quiz: 25),
      Grade(
          id: 'G02',
          userId: 'U01',
          courseName: 'Алгоритм',
          credits: 3,
          attendance: 9,
          lab: 24,
          quiz: 20),
      Grade(
          id: 'G03',
          userId: 'U01',
          courseName: 'Вэб программчлал',
          credits: 2,
          attendance: 10,
          lab: 28,
          quiz: 26,
          exam: 27),
    ],
    semesters: {
      'U01': [
        SemesterResult(semester: 1, gpa: 3.2, credits: 15),
        SemesterResult(semester: 2, gpa: 3.4, credits: 16),
        SemesterResult(semester: 3, gpa: 3.5, credits: 16),
        SemesterResult(semester: 4, gpa: 3.6, credits: 15),
        null,
        null,
        null,
        null,
      ],
    },
    shopItems: [
      ShopItem(
          id: 'S01',
          name: 'Улаан малгай',
          type: 'clothes',
          pricePoints: 200,
          look: Look(hat: const Color(0xFFEF4444))),
      ShopItem(
          id: 'S02',
          name: 'Нил ягаан өнгө',
          type: 'color',
          pricePoints: 150,
          look: Look(color: const Color(0xFF8B5CF6))),
      ShopItem(
          id: 'S03',
          name: 'Нарны шил',
          type: 'accessory',
          pricePoints: 300,
          look: const Look(glasses: true)),
      ShopItem(
          id: 'S04',
          name: 'Ягаан өнгө',
          type: 'color',
          pricePoints: 150,
          look: Look(color: const Color(0xFFEC4899))),
      ShopItem(
          id: 'S05',
          name: 'Оюутны титэм',
          type: 'accessory',
          pricePoints: 1200,
          look: const Look(crown: true)),
      ShopItem(
          id: 'S06',
          name: 'Ногоон өнгө',
          type: 'color',
          pricePoints: 150,
          look: Look(color: const Color(0xFF22C55E))),
      ShopItem(
          id: 'S07',
          name: 'Цэнхэр малгай',
          type: 'clothes',
          pricePoints: 250,
          look: Look(hat: const Color(0xFF3B82F6))),
      ShopItem(
          id: 'S08',
          name: 'Алтан малгай',
          type: 'clothes',
          pricePoints: 500,
          look: Look(hat: const Color(0xFFF5A524))),
    ],
  );
}
