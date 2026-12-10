import 'dates.dart';

final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
bool isEmail(String s) => _email.hasMatch(s);

bool _int(String v) => v.trim().isNotEmpty && int.tryParse(v.trim()) != null;

typedef Errors = Map<String, String>;

Errors validateAuth(
    {String name = '',
    required String email,
    required String password,
    String confirm = '',
    required bool signup}) {
  final e = <String, String>{};
  if (signup && name.trim().length < 2) e['name'] = 'Нэр оруулна уу';
  if (!isEmail(email)) e['email'] = 'Имэйл хаяг буруу байна';
  if (password.length < 8) e['password'] = 'Нууц үг 8-аас дээш тэмдэгт байна';
  if (signup && password != confirm) e['confirm'] = 'Нууц үг таарахгүй байна';
  return e;
}

Errors validateTask({
  required String title,
  required String deadline,
  required String estimatedMinutes,
  required String priority,
  String? todayDate,
  bool allowPast = false,
}) {
  final e = <String, String>{};
  if (title.trim().isEmpty) {
    e['title'] = 'Гарчиг заавал оруулна уу';
  } else if (title.trim().length > 120) {
    e['title'] = 'Гарчиг 120 тэмдэгтээс хэтрэхгүй';
  }
  if (deadline.isEmpty) {
    e['deadline'] = 'Deadline сонгоно уу';
  } else if (!isDate(deadline)) {
    e['deadline'] = 'Огноо буруу байна';
  } else if (!allowPast &&
      todayDate != null &&
      deadline.compareTo(todayDate) < 0) {
    e['deadline'] = 'Deadline өнгөрсөн байна';
  }
  final m = int.tryParse(estimatedMinutes.trim());
  if (!_int(estimatedMinutes) || m! < 1 || m > 1440) {
    e['estimatedMinutes'] = 'Хугацаа 1–1440 минут байна';
  }
  if (!['high', 'med', 'low'].contains(priority)) {
    e['priority'] = 'Ач холбогдол сонгоно уу';
  }
  return e;
}

Errors validateCommitment({
  required String title,
  required String type,
  required List<int> days,
  required String start,
  required String end,
}) {
  final e = <String, String>{};
  if (title.trim().isEmpty) e['title'] = 'Нэр оруулна уу';
  if (!['job', 'club', 'habit'].contains(type)) e['type'] = 'Төрөл сонгоно уу';
  if (days.isEmpty) e['days'] = 'Дор хаяж нэг өдөр сонгоно уу';
  if (!isTime(start)) e['start'] = 'Эхлэх цаг буруу (HH:mm)';
  if (!isTime(end)) e['end'] = 'Дуусах цаг буруу (HH:mm)';
  if (!e.containsKey('start') &&
      !e.containsKey('end') &&
      toMin(end) <= toMin(start)) {
    e['end'] = 'Дуусах цаг эхлэх цагаас хойш байна';
  }
  return e;
}

const Map<String, int> gradeMax = {
  'attendance': 10,
  'lab': 30,
  'quiz': 30,
  'exam': 30
};

Errors validateBreakdown(
    {required String attendance,
    required String lab,
    required String quiz,
    String? exam}) {
  final e = <String, String>{};
  final vals = {'attendance': attendance, 'lab': lab, 'quiz': quiz};
  vals.forEach((k, v) {
    final n = num.tryParse(v.trim());
    if (v.trim().isEmpty || n == null || n < 0 || n > gradeMax[k]!) {
      e[k] = 'Оноо 0–${gradeMax[k]} хооронд байна';
    }
  });
  if (exam != null && exam.trim().isNotEmpty) {
    final n = num.tryParse(exam.trim());
    if (n == null || n < 0 || n > 30) e['exam'] = 'Шалгалтын оноо 0–30 байна';
  }
  if (!e.containsKey('attendance') &&
      !e.containsKey('lab') &&
      !e.containsKey('quiz')) {
    final sum = num.parse(attendance.trim()) +
        num.parse(lab.trim()) +
        num.parse(quiz.trim());
    if (sum > 70) e['breakdown'] = 'Нийт задаргаа 70 оноо хэтэрсэн';
  }
  return e;
}

Errors validateCourse(String courseName, String credits) {
  final e = <String, String>{};
  if (courseName.trim().isEmpty) e['courseName'] = 'Хичээлийн нэр оруулна уу';
  final c = int.tryParse(credits.trim());
  if (!_int(credits) || c! < 1 || c > 10) e['credits'] = 'Кредит 1–10 байна';
  return e;
}

Errors validateSemester(String gpa, String credits) {
  final e = <String, String>{};
  final g = double.tryParse(gpa.trim());
  if (gpa.trim().isEmpty || g == null || g < 0 || g > 4) {
    e['gpa'] = 'Голч 0–4.0 байна';
  }
  final c = int.tryParse(credits.trim());
  if (!_int(credits) || c! < 1 || c > 40) e['credits'] = 'Кредит 1–40 байна';
  return e;
}

String? validateTarget(String t) {
  final n = double.tryParse(t.trim());
  return (t.trim().isEmpty || n == null || n < 0 || n > 4)
      ? 'Зорилтот голч 0–4.0 байна'
      : null;
}

Errors validateShopItem(
    {required String name, required String type, required String pricePoints}) {
  final e = <String, String>{};
  if (name.trim().length < 2) {
    e['name'] = 'Нэр оруулна уу';
  } else if (name.trim().length > 60) {
    e['name'] = 'Нэр 60 тэмдэгтээс хэтрэхгүй';
  }
  if (!['clothes', 'color', 'accessory'].contains(type)) {
    e['type'] = 'Төрөл сонгоно уу';
  }
  final p = int.tryParse(pricePoints.trim());
  if (!_int(pricePoints) || p! < 1) e['pricePoints'] = 'Үнэ 0-ээс их байна';
  return e;
}

Errors validateProfile(String name, String email) {
  final e = <String, String>{};
  if (name.trim().length < 2) e['name'] = 'Нэр оруулна уу';
  if (!isEmail(email)) e['email'] = 'Имэйл хаяг буруу байна';
  return e;
}
