// pages/GradesPage.jsx + components/WhatIfSlider.jsx-ийн Dart хувилбар.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final List<_GradeComponentEdit> _components = [];
  final examName = TextEditingController(text: 'Шалгалт');
  final examMax = TextEditingController(text: '30');
  double exam = 24;
  String? _loadedFor; // аль хичээлийн утга талбарт ачаалагдсан
  Errors err = {};
  String msg = '';
  final courseName = TextEditingController();
  final credits = TextEditingController(text: '3');
  Errors addErr = {};

  @override
  void dispose() {
    for (final c in _components) {
      c.dispose();
    }
    examName.dispose();
    examMax.dispose();
    courseName.dispose();
    credits.dispose();
    super.dispose();
  }

  void _loadGrade(Grade g) {
    for (final c in _components) {
      c.dispose();
    }
    _components.clear();
    if (g.components.isEmpty) {
      _components.addAll([
        _GradeComponentEdit(name: 'Ирц', maxScore: 10, score: g.attendance),
        _GradeComponentEdit(
            name: 'Лабораторийн ажил', maxScore: 30, score: g.lab),
        _GradeComponentEdit(
            name: 'Сорил / Бие даалт', maxScore: 30, score: g.quiz),
      ]);
    } else {
      for (final c in g.components) {
        _components.add(_GradeComponentEdit(
            id: c.id, name: c.name, maxScore: c.maxScore, score: c.score));
      }
    }
    examName.text = g.examName;
    examMax.text = '${g.examMax}';
    exam = (g.exam ?? 24).clamp(0, g.examMax).toDouble();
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

  Future<void> _submitAdd(AppState app) async {
    final errors = validateCourse(courseName.text, credits.text);
    setState(() => addErr = errors);
    if (errors.isNotEmpty) return;
    final confirmed = await confirmAction(
      context,
      title: 'Хичээл нэмэх үү?',
      message: 'Шинэ хичээл дүнгийн жагсаалтанд нэмэгдэх үү?',
      confirmLabel: 'Тийм, нэмэх',
    );
    if (!confirmed || !mounted) return;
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
      for (final c in _components) {
        c.dispose();
      }
      _components
        ..clear()
        ..addAll([
          _GradeComponentEdit(name: 'Ирц', maxScore: 10, score: 0),
          _GradeComponentEdit(
              name: 'Лабораторийн ажил', maxScore: 30, score: 0),
          _GradeComponentEdit(
              name: 'Сорил / Бие даалт', maxScore: 30, score: 0),
        ]);
      examName.text = 'Шалгалт';
      examMax.text = '30';
      exam = 24;
      _loadedFor = g.id;
      err = {};
      msg = '';
    });
  }

  int? _componentMaxTotal() {
    var total = 0;
    for (final c in _components) {
      final max = int.tryParse(c.max.text.trim());
      if (max == null || max < 1 || max > 100) return null;
      total += max;
    }
    return total;
  }

  Errors _validate() {
    final e = <String, String>{};
    if (_components.isEmpty) {
      e['components'] = 'Дор хаяж нэг задаргаа нэмнэ үү';
    }
    var componentMaxTotal = 0;
    var componentMaxValid = true;
    for (var i = 0; i < _components.length; i++) {
      final c = _components[i];
      final name = c.name.text.trim();
      final max = int.tryParse(c.max.text.trim());
      final score = int.tryParse(c.score.text.trim());
      if (name.isEmpty) e['component_name_$i'] = 'Нэр оруулна уу';
      if (max == null || max < 1 || max > 100) {
        e['component_max_$i'] = 'Дээд оноо 1–100';
        componentMaxValid = false;
      } else {
        componentMaxTotal += max;
        if (score == null || score < 0 || score > max) {
          e['component_score_$i'] = '0–$max хооронд';
        }
      }
    }
    if (componentMaxValid && componentMaxTotal != 70) {
      e['components'] =
          'Задаргааны дээд онооны нийлбэр 70 байх ёстой (одоогийн: $componentMaxTotal)';
    }
    final max = int.tryParse(examMax.text.trim());
    if (examName.text.trim().isEmpty) {
      e['examName'] = 'Шалгалтын нэр оруулна уу';
    }
    if (max == null || max < 1 || max > 100) {
      e['examMax'] = 'Дээд оноо 1–100';
    } else if (exam.round() > max) {
      e['exam'] = 'Дээд оноо 0–$max';
    }
    return e;
  }

  Future<void> _save(AppState app, Grade g) async {
    final errors = _validate();
    setState(() => err = errors);
    if (errors.isNotEmpty) return;
    final confirmed = await confirmAction(
      context,
      title: 'Дүнгийн өөрчлөлт хадгалах уу?',
      message: 'Хичээлийн задаргаа болон шалгалтын таамаглал хадгалагдана.',
      confirmLabel: 'Тийм, хадгалах',
    );
    if (!confirmed || !mounted) return;
    final components = <GradeComponent>[
      for (var i = 0; i < _components.length; i++)
        GradeComponent(
          id: 'GC${g.id}_$i',
          name: _components[i].name.text.trim(),
          maxScore: int.parse(_components[i].max.text.trim()),
          score: int.parse(_components[i].score.text.trim()),
        ),
    ];
    final parsedExamMax = int.parse(examMax.text.trim());
    app.updateGrade(
      g.id,
      attendance: components.isNotEmpty ? components.first.score : 0,
      lab: components.length > 1 ? components[1].score : 0,
      quiz: components.length > 2 ? components[2].score : 0,
      exam: exam.round(),
      components: components,
      examName: examName.text.trim(),
      examMax: parsedExamMax,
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
      final components = <GradeComponent>[
        for (final c in _components)
          GradeComponent(
            id: c.id,
            name: c.name.text.trim(),
            maxScore: int.parse(c.max.text.trim()),
            score: int.parse(c.score.text.trim()),
          ),
      ];
      result = calcGradeComponents(
        components,
        exam.round(),
        examMax: int.parse(examMax.text.trim()),
      );
    }
    final courseGpa = courseGPA(
      grades,
      overrideId: g?.id,
      overrideResult: result,
    );

    Widget breakdown() {
      final grade = g!;
      return CardBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SectionTitle('Үнэлгээний задаргаа — ${grade.courseName}',
              trailing: TextButton(
                onPressed: () async {
                  final confirmed = await confirmAction(
                    context,
                    title: 'Хичээл устгах уу?',
                    message:
                        '«${grade.courseName}» хичээлийн дүнгийн мэдээлэл устгагдана.',
                    confirmLabel: 'Тийм, устгах',
                    dangerous: true,
                  );
                  if (!confirmed || !mounted) return;
                  final next =
                      grades.where((c) => c.id != grade.id).firstOrNull;
                  app.deleteGrade(grade.id);
                  setState(() {
                    selectedId = next?.id;
                    _loadedFor = null;
                    msg = '';
                  });
                },
                child: const Text('Хичээл устгах'),
              )),
          if (err['components'] != null)
            Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(err['components']!,
                    style: const TextStyle(color: C.red))),
          for (var i = 0; i < _components.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Column(children: [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  SizedBox(
                    width: 220,
                    child: FieldBox(
                      label: 'Задаргааны нэр',
                      error: err['component_name_$i'],
                      child: AppField(
                        controller: _components[i].name,
                        error: err['component_name_$i'],
                        onChanged: (_) => setState(() => msg = ''),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 110,
                    child: FieldBox(
                      label: 'Авсан оноо',
                      error: err['component_score_$i'],
                      child: AppField(
                        controller: _components[i].score,
                        error: err['component_score_$i'],
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (_) => setState(() => msg = ''),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 110,
                    child: FieldBox(
                      label: 'Авах оноо',
                      error: err['component_max_$i'],
                      child: AppField(
                        controller: _components[i].max,
                        error: err['component_max_$i'],
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (_) => setState(() => msg = ''),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Задаргаа устгах',
                    onPressed: _components.length == 1
                        ? null
                        : () async {
                            final confirmed = await confirmAction(
                              context,
                              title: 'Задаргаа устгах уу?',
                              message:
                                  'Энэ задаргаа одоогийн жагсаалтаас устгагдана.',
                              confirmLabel: 'Тийм, устгах',
                              dangerous: true,
                            );
                            if (!confirmed || !mounted) return;
                            setState(() {
                              _components[i].dispose();
                              _components.removeAt(i);
                            });
                          },
                    icon: const Icon(Icons.delete_outline),
                  ),
                ]),
                ProgressBar(
                  value: num.tryParse(_components[i].score.text.trim()) ?? 0,
                  max: num.tryParse(_components[i].max.text.trim()) ?? 1,
                ),
                const SizedBox(height: 8),
              ]),
            ),
          Builder(builder: (context) {
            final total = _componentMaxTotal();
            if (total == null || total == 70) {
              return const SizedBox.shrink();
            }
            final message = total > 70
                ? 'Алдаа: Задаргааны дээд онооны нийлбэр 70 онооноос ${total - 70} оноо хэтэрсэн. Одоогийн нийлбэр: $total.'
                : 'Алдаа: Задаргааны дээд онооны нийлбэр 70-д хүрээгүй байна. Одоогийн нийлбэр: $total / 70.';
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(message,
                  style: const TextStyle(
                      color: C.red, fontWeight: FontWeight.w600)),
            );
          }),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() {
                _components
                    .add(_GradeComponentEdit(name: '', maxScore: 10, score: 0));
              }),
              icon: const Icon(Icons.add),
              label: const Text('Задаргаа нэмэх'),
            ),
          ),
          // What-if slider
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: softPrimaryColor(context),
                borderRadius: BorderRadius.circular(12)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 12, runSpacing: 8, children: [
                SizedBox(
                  width: 220,
                  child: FieldBox(
                    label: 'Шалгалтын нэр',
                    error: err['examName'],
                    child: AppField(
                      controller: examName,
                      error: err['examName'],
                      onChanged: (_) => setState(() => msg = ''),
                    ),
                  ),
                ),
                SizedBox(
                  width: 120,
                  child: FieldBox(
                    label: 'Дээд оноо',
                    error: err['examMax'],
                    child: AppField(
                      controller: examMax,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      error: err['examMax'],
                      onChanged: (_) => setState(() {
                        msg = '';
                        final max = int.tryParse(examMax.text.trim());
                        if (max != null && exam > max) exam = max.toDouble();
                      }),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(
                    '${examName.text.trim().isEmpty ? 'Шалгалт' : examName.text.trim()} — таамаглал',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: '${exam.round()}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(
                      text: ' / ${int.tryParse(examMax.text.trim()) ?? 30}'),
                ])),
              ]),
              Slider(
                value: exam,
                min: 0,
                max: (int.tryParse(examMax.text.trim()) ?? 30).toDouble(),
                divisions:
                    (int.tryParse(examMax.text.trim()) ?? 30).clamp(1, 100),
                label: '${exam.round()}',
                onChanged: (v) => setState(() => exam = v),
              ),
              if (err['exam'] != null)
                Text(err['exam']!,
                    style: const TextStyle(color: C.red, fontSize: 12.5)),
            ]),
          ),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (msg.isNotEmpty)
              Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text(msg,
                      style: const TextStyle(
                          color: C.grn, fontWeight: FontWeight.w600))),
            FilledButton(
                onPressed: () => _save(app, grade),
                child: const Text('Хадгалах')),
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
                child: AppField(
                    controller: courseName, error: addErr['courseName'])),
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
            child: FilledButton(
                onPressed: () => _submitAdd(app), child: const Text('Нэмэх'))),
      ]),
    );

    final Widget main = g == null
        ? const CardBox(
            child: EmptyState(
                title: 'Хичээл нэмээгүй байна',
                child: Text('"Хичээл нэмэх" хэсгээр эхний хичээлээ нэмнэ үү.')))
        : breakdown();

    final left = Column(children: [
      main,
      const SizedBox(height: 16),
      addForm,
    ]);

    final right = Column(children: [
      CardBox(
        child: Column(children: [
          Text('Нийт дүн (таамаглал)',
              style: TextStyle(color: mutedColor(context), fontSize: 12.5)),
          Text(result != null ? '${result.total}' : '—',
              style:
                  const TextStyle(fontSize: 44, fontWeight: FontWeight.w800)),
          Tag(
              result != null
                  ? 'Үсгэн дүн: ${result.letter} · ${result.gradePoint.toStringAsFixed(1)}'
                  : 'Оноогоо шалгана уу',
              tone: 'pri'),
        ]),
      ),
      if (g != null && valid) ...[
        const SizedBox(height: 16),
        CardBox(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionTitle('Зорилтот дүнд хүрэхэд'),
            for (final n in neededExamForComponents(
              [
                for (final c in _components)
                  GradeComponent(
                    id: c.id,
                    name: c.name.text.trim(),
                    maxScore: int.parse(c.max.text.trim()),
                    score: int.parse(c.score.text.trim()),
                  ),
              ],
              int.parse(examMax.text.trim()),
            ))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: RowItem(
                  child: Row(children: [
                    Expanded(
                        child: Text(
                            '${n.letter} · ${n.gradePoint.toStringAsFixed(1)} (${n.min}+)',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700))),
                    Text(n.possible
                        ? '${examName.text.trim()}: ${n.exam} / ${int.parse(examMax.text.trim())}'
                        : 'Боломжгүй'),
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
          sub:
              'Хичээл бүрийн нэр, задаргаа, дээд оноо болон авах оноог өөрийнхөөрөө тохируулна',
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
            if (grades.isNotEmpty)
              CardBox(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                color: softPrimaryColor(context),
                borderless: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Нийт хичээлийн голч',
                        style: TextStyle(
                            color: mutedColor(context), fontSize: 11.5)),
                    Text(courseGpa.gpa.toStringAsFixed(2),
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800)),
                    Text(
                        '${courseGpa.credits} кредит · ${courseGpa.count} хичээл',
                        style: TextStyle(
                            color: mutedColor(context), fontSize: 11)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        // Гар утас: Оноо | Үр дүн | Хичээл нэмэх гэсэн 3 таб, дээр нь
        // нийт дүнгийн жижиг мөр (слайдер хөдөлгөхөд шууд харагдана).
        SectionTabs(
          narrowHeader: _TotalStrip(result: result),
          wide: TwoCol(left: left, right: right),
          sections: [
            TabSection('Оноо', main, icon: Icons.edit_note_rounded),
            TabSection('Үр дүн', right, icon: Icons.insights_outlined),
            TabSection('Хичээл нэмэх', addForm, icon: Icons.add_circle_outline),
          ],
        ),
      ],
    );
  }
}

class _GradeComponentEdit {
  final String id;
  final TextEditingController name;
  final TextEditingController max;
  final TextEditingController score;

  _GradeComponentEdit({
    String? id,
    required String name,
    required int maxScore,
    required int score,
  })  : id = id ?? 'GC${DateTime.now().microsecondsSinceEpoch}',
        name = TextEditingController(text: name),
        max = TextEditingController(text: '$maxScore'),
        score = TextEditingController(text: '$score');

  void dispose() {
    name.dispose();
    max.dispose();
    score.dispose();
  }
}

/// Нарийн дэлгэц дээр таб-ын дээр байнга харагдах нийт дүнгийн мөр.
class _TotalStrip extends StatelessWidget {
  final GradeCalc? result;
  const _TotalStrip({required this.result});

  @override
  Widget build(BuildContext context) {
    final r = result;
    return CardBox(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Expanded(
            child: Text('Нийт дүн (таамаглал)',
                style: TextStyle(color: mutedColor(context), fontSize: 12.5))),
        Text(r != null ? '${r.total}' : '—',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(width: 10),
        Tag(
            r != null
                ? '${r.letter} · ${r.gradePoint.toStringAsFixed(1)}'
                : 'Оноогоо шалгана уу',
            tone: 'pri'),
      ]),
    );
  }
}
