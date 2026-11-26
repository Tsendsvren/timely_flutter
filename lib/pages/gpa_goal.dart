// pages/GpaGoal.jsx-ийн Dart хувилбар.
import 'package:flutter/material.dart';
import '../core/grade_calc.dart';
import '../core/models.dart';
import '../core/validate.dart';
import '../state/app_state.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/theme.dart';

class GpaGoalPage extends StatefulWidget {
  const GpaGoalPage({super.key});

  @override
  State<GpaGoalPage> createState() => _GpaGoalPageState();
}

class _GpaGoalPageState extends State<GpaGoalPage> {
  late final List<TextEditingController> gpa;
  late final List<TextEditingController> cr;
  late final TextEditingController target;
  final Map<int, Errors> errs = {};
  String? tErr;
  String msg = '';

  @override
  void initState() {
    super.initState();
    final app = AppScope.read(context);
    final sems = app.semesters;
    gpa = [
      for (var i = 0; i < 8; i++)
        TextEditingController(text: i < sems.length && sems[i] != null ? '${sems[i]!.gpa}' : '')
    ];
    cr = [
      for (var i = 0; i < 8; i++)
        TextEditingController(
            text: i < sems.length && sems[i] != null ? '${sems[i]!.credits}' : '')
    ];
    target = TextEditingController(text: '${app.profile?.gpaTarget ?? 3.5}');
  }

  @override
  void dispose() {
    for (final c in [...gpa, ...cr, target]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _entered(int i) => gpa[i].text.isNotEmpty || cr[i].text.isNotEmpty;

  List<SemesterResult?> _parsed() => [
        for (var i = 0; i < 8; i++)
          (gpa[i].text.isNotEmpty &&
                  cr[i].text.isNotEmpty &&
                  validateSemester(gpa[i].text, cr[i].text).isEmpty)
              ? SemesterResult(
                  semester: i + 1,
                  gpa: double.parse(gpa[i].text.trim()),
                  credits: int.parse(cr[i].text.trim()))
              : null
      ];

  void _save(AppState app) {
    final e = <int, Errors>{};
    for (var i = 0; i < 8; i++) {
      if (_entered(i)) {
        final er = validateSemester(gpa[i].text, cr[i].text);
        if (er.isNotEmpty) e[i] = er;
      }
    }
    final te = validateTarget(target.text);
    setState(() {
      errs
        ..clear()
        ..addAll(e);
      tErr = te;
    });
    if (e.isNotEmpty || te != null) return;
    app.saveGpa([
      for (var i = 0; i < 8; i++)
        gpa[i].text.isEmpty
            ? null
            : SemesterResult(
                semester: i + 1,
                gpa: double.parse(gpa[i].text.trim()),
                credits: int.parse(cr[i].text.trim()))
    ], double.parse(target.text.trim()));
    setState(() => msg = 'Хадгалагдлаа');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final parsed = _parsed();
    final targetOk = validateTarget(target.text) == null;
    final cur = currentGPA(parsed);
    final req = targetOk ? requiredAverage(parsed, double.parse(target.text.trim())) : null;
    final entered = [for (var i = 0; i < 8; i++) if (_entered(i)) i];

    final bars = [
      for (var i = 0; i < 8; i++)
        () {
          final g = double.tryParse(gpa[i].text.trim());
          final ok = gpa[i].text.trim().isNotEmpty && g != null;
          final v = ok
              ? g
              : ((req?.required != null && (req?.remaining ?? 0) > 0)
                  ? req!.required!.clamp(0, 4).toDouble()
                  : 0.0);
          return BarPoint('${i + 1}-р', v, filled: ok);
        }(),
    ];

    final semesterCard = CardBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Улирал бүрийн голч'),
        if (entered.isEmpty) const EmptyState(title: 'Эхний улирлын дүнгээ оруулна уу'),
        GpaBars(points: bars),
        const SizedBox(height: 12),
        for (var i = 0; i < 8; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Wrap(crossAxisAlignment: WrapCrossAlignment.start, spacing: 12, children: [
              SizedBox(
                  width: 100,
                  height: 44,
                  child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('${i + 1}-р улирал',
                          style: const TextStyle(fontWeight: FontWeight.w700)))),
              SizedBox(
                width: 140,
                child: FieldBox(
                  label: 'Голч',
                  error: errs[i]?['gpa'],
                  child: AppField(
                    controller: gpa[i],
                    error: errs[i]?['gpa'],
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() => msg = ''),
                  ),
                ),
              ),
              SizedBox(
                width: 140,
                child: FieldBox(
                  label: 'Кредит',
                  error: errs[i]?['credits'],
                  child: AppField(
                    controller: cr[i],
                    error: errs[i]?['credits'],
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() => msg = ''),
                  ),
                ),
              ),
            ]),
          ),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          if (msg.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(msg, style: const TextStyle(color: C.grn, fontWeight: FontWeight.w600))),
          FilledButton(onPressed: () => _save(app), child: const Text('Хадгалах')),
        ]),
      ]),
    );

    final targetCard = CardBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Зорилтот голч'),
        FieldBox(
          label: '0–4.0',
          error: tErr,
          child: AppField(
            controller: target,
            error: tErr,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() => msg = ''),
          ),
        ),
        Slider(
          value: targetOk ? double.parse(target.text.trim()).clamp(0, 4).toDouble() : 0,
          min: 0,
          max: 4,
          divisions: 80,
          onChanged: (v) => setState(() {
            target.text = v.toStringAsFixed(2);
            msg = '';
          }),
        ),
      ]),
    );

    final reqCard = CardBox(
      color: (req != null && !req.feasible) ? C.ambL : C.priL,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionTitle('Үлдсэн ${req?.remaining ?? '—'} улиралд'),
        if (req != null && req.required != null) ...[
          Text(req.required!.toStringAsFixed(2),
              style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800)),
          const Text('дундаж голч авах шаардлагатай', style: TextStyle(color: C.mut)),
          if (!req.feasible)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Энэ зорилтод хүрэх боломжгүй байна, зорилтоо бууруулна уу.',
                  style: TextStyle(color: C.red)),
            ),
        ] else
          const Text('Зөв зорилт оруулна уу.', style: TextStyle(color: C.mut)),
      ]),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeader(
            title: 'Голч (GPA) зорилго',
            sub: '8 улирлын дүнг оруулж зорилтот голчид хүрэх оноог тооцоол'),
        const SizedBox(height: 16),
        StatsRow(children: [
          StatCard(
              label: 'Одоогийн голч',
              value: cur.count > 0 ? cur.gpa.toStringAsFixed(2) : '—',
              hint: '${cur.count} улирал · ${cur.credits} кр'),
          StatCard(
              label: 'Зорилтот голч',
              value: targetOk ? double.parse(target.text.trim()).toStringAsFixed(2) : '—',
              hint: '8 улирлын эцэст',
              tone: 'amb'),
          StatCard(label: 'Үлдсэн улирал', value: '${8 - cur.count}', tone: 'grn'),
        ]),
        const SizedBox(height: 16),
        TwoCol(
          left: semesterCard,
          right: Column(children: [targetCard, const SizedBox(height: 16), reqCard]),
        ),
      ],
    );
  }
}
