// pages/GradesPage.jsx + components/WhatIfSlider.jsx-ийн Dart хувилбар.
import 'package:flutter/material.dart';
import '../core/grade_calc.dart';
import '../core/models.dart';
import '../core/validate.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/theme.dart';

class GradesPage extends StatefulWidget {
  const GradesPage({super.key});

  @override
  State<GradesPage> createState() => _GradesPageState();
}

class _GradesPageState extends State<GradesPage> {
  String? selectedId;
  final _bd = {
    'attendance': TextEditingController(),
    'lab': TextEditingController(),
    'quiz': TextEditingController(),
  };
  double exam = 24;
  String? _loadedFor; // аль хичээлийн утга талбарт ачаалагдсан
  Errors err = {};
  String msg = '';
  final courseName = TextEditingController();
  final credits = TextEditingController(text: '3');
  Errors addErr = {};

  @override
  void dispose() {
    for (final c in _bd.values) {
      c.dispose();
    }
    courseName.dispose();
    credits.dispose();
    super.dispose();
  }

  void _loadGrade(Grade g) {
    _bd['attendance']!.text = '${g.attendance}';
    _bd['lab']!.text = '${g.lab}';
    _bd['quiz']!.text = '${g.quiz}';
    exam = (g.exam ?? 24).toDouble();
    _loadedFor = g.id;
    err = {};
    msg = '';
  }

  void _select(String id, AppState app) {
    final g = app.grades.firstWhere((x) => x.id == id);
    setState(() {
      selectedId = id;
      _loadGrade(g);
    });
  }

  void _submitAdd(AppState app) {
    final errors = validateCourse(courseName.text, credits.text);
    setState(() => addErr = errors);
    if (errors.isNotEmpty) return;
    final r = app.addGrade(courseName.text, int.parse(credits.text.trim()));
    if (!r.ok) {
      setState(() => addErr = {r.field ?? 'courseName': r.error!});
      return;
    }
    final g = r.data as Grade;
    setState(() {
      courseName.clear();
      credits.text = '3';
      addErr = {};
      selectedId = g.id;
      _bd['attendance']!.text = '0';
      _bd['lab']!.text = '0';
      _bd['quiz']!.text = '0';
      exam = 24;
      _loadedFor = g.id;
      err = {};
      msg = '';
    });
  }

  /// Талбарын утгыг бүхэл оноо болгоно (validate нь аравтыг зөвшөөрдөг).
  int _n(String k) => num.parse(_bd[k]!.text.trim()).round();

  Errors _validate() => validateBreakdown(
        attendance: _bd['attendance']!.text,
        lab: _bd['lab']!.text,
        quiz: _bd['quiz']!.text,
        exam: exam.round().toString(),
      );

  void _save(AppState app, Grade g) {
    final errors = _validate();
    setState(() => err = errors);
    if (errors.isNotEmpty) return;
    app.updateGrade(
      g.id,
      attendance: _n('attendance'),
      lab: _n('lab'),
      quiz: _n('quiz'),
      exam: exam.round(),
    );
    setState(() => msg = 'Хадгалагдлаа');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final grades = app.grades;
    Grade? g = grades.where((x) => x.id == selectedId).firstOrNull ??
        (grades.isEmpty ? null : grades.first);
    if (g != null && _loadedFor != g.id) {
      selectedId = g.id;
      _loadGrade(g);
    }
    if (g == null) _loadedFor = null;

    final valid = g != null && _validate().isEmpty;
    GradeCalc? result;
    if (valid) {
      result = calcGrade(
        _n('attendance'),
        _n('lab'),
        _n('quiz'),
        exam.round(),
      );
    }

    Widget breakdown() {
      final grade = g!;
      const rows = [('attendance', 'Ирц'), ('lab', 'Лабораторийн ажил'), ('quiz', 'Сорил / Бие даалт')];
      return CardBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SectionTitle('70 онооны задаргаа — ${grade.courseName}',
              trailing: TextButton(
                onPressed: () {
                  final next = grades.where((c) => c.id != grade.id).firstOrNull;
                  app.deleteGrade(grade.id);
                  setState(() {
                    selectedId = next?.id;
                    _loadedFor = null;
                    msg = '';
                  });
                },
                child: const Text('Хичээл устгах'),
              )),
          if (err['breakdown'] != null)
            Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(err['breakdown']!, style: const TextStyle(color: C.red))),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Column(children: [
                FieldBox(
                  label: '${r.$2} (дээд ${gradeMax[r.$1]})',
                  error: err[r.$1],
                  child: AppField(
                    controller: _bd[r.$1]!,
                    error: err[r.$1],
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() => msg = ''),
                  ),
                ),
                ProgressBar(
                    value: (num.tryParse(_bd[r.$1]!.text.trim()) ?? 0),
                    max: gradeMax[r.$1]!),
                const SizedBox(height: 8),
              ]),
            ),
          // What-if slider
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: C.priL, borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('30 онооны шалгалт — таамаглал',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: '${exam.round()}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const TextSpan(text: ' / 30'),
                ])),
              ]),
              Slider(
                value: exam,
                min: 0,
                max: 30,
                divisions: 30,
                label: '${exam.round()}',
                onChanged: (v) => setState(() => exam = v),
              ),
              if (err['exam'] != null)
                Text(err['exam']!, style: const TextStyle(color: C.red, fontSize: 12.5)),
            ]),
          ),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (msg.isNotEmpty)
              Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text(msg, style: const TextStyle(color: C.grn, fontWeight: FontWeight.w600))),
            FilledButton(onPressed: () => _save(app, grade), child: const Text('Хадгалах')),
          ]),
        ]),
      );
    }

    final addForm = CardBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Хичээл нэмэх'),
        Wrap(spacing: 12, children: [
          SizedBox(
            width: 280,
            child: FieldBox(
                label: 'Хичээлийн нэр',
                error: addErr['courseName'],
                child: AppField(controller: courseName, error: addErr['courseName'])),
          ),
          SizedBox(
            width: 120,
            child: FieldBox(
                label: 'Кредит',
                error: addErr['credits'],
                child: AppField(
                    controller: credits,
                    keyboardType: TextInputType.number,
                    error: addErr['credits'])),
          ),
        ]),
        Align(
            alignment: Alignment.centerRight,
            child: FilledButton(onPressed: () => _submitAdd(app), child: const Text('Нэмэх'))),
      ]),
    );

    final left = Column(children: [
      if (g == null)
        const CardBox(
            child: EmptyState(
                title: 'Хичээл нэмээгүй байна',
                child: Text('Доорх маягтаар эхний хичээлээ нэмнэ үү.')))
      else
        breakdown(),
      const SizedBox(height: 16),
      addForm,
    ]);

    final right = Column(children: [
      CardBox(
        child: Column(children: [
          const Text('Нийт дүн (таамаглал)', style: TextStyle(color: C.mut, fontSize: 12.5)),
          Text(result != null ? '${result.total}' : '—',
              style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w800)),
          Tag(
              result != null
                  ? 'Үсгэн дүн: ${result.letter} · ${result.gradePoint.toStringAsFixed(1)}'
                  : 'Оноогоо шалгана уу',
              tone: 'pri'),
        ]),
      ),
      if (g != null && _bdValid()) ...[
        const SizedBox(height: 16),
        CardBox(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionTitle('Зорилтот дүнд хүрэхэд'),
            for (final n in neededExam(
              _n('attendance'),
              _n('lab'),
              _n('quiz'),
            ))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: RowItem(
                  child: Row(children: [
                    Expanded(
                        child: Text('${n.letter} · ${n.gradePoint.toStringAsFixed(1)} (${n.min}+)',
                            style: const TextStyle(fontWeight: FontWeight.w700))),
                    Text(n.possible ? 'Шалгалтаас ${n.exam} / 30' : 'Боломжгүй'),
                  ]),
                ),
              ),
          ]),
        ),
      ],
    ]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(
          title: 'Дүнгийн "What-if" тооцоолуур',
          sub: 'Хичээл бүрийн 70 оноо (ирц, лаб, сорил) + 30 оноо (шалгалт)',
          actions: [
            if (grades.isNotEmpty)
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String>(
                  key: ValueKey(g?.id),
                  initialValue: g?.id,
                  isExpanded: true,
                  items: [
                    for (final c in grades)
                      DropdownMenuItem(
                          value: c.id,
                          child: Text('${c.courseName} · ${c.credits} кр',
                              overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) {
                    if (v != null) _select(v, app);
                  },
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        TwoCol(left: left, right: right),
      ],
    );
  }

  /// Задаргааны 3 талбар зөв тоо эсэх (neededExam-д зөвхөн эдгээр хэрэгтэй).
  bool _bdValid() {
    final e = validateBreakdown(
        attendance: _bd['attendance']!.text,
        lab: _bd['lab']!.text,
        quiz: _bd['quiz']!.text);
    return !(e.containsKey('attendance') || e.containsKey('lab') || e.containsKey('quiz'));
  }
}
