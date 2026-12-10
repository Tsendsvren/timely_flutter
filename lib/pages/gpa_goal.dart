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
  late final TextEditingController targetCredits;
  late final TextEditingController targetSemesters;
  String? targetCreditsError;
  String? targetSemestersError;
  final Map<int, Errors> errs = {};
  String? tErr;
  String msg = '';

  @override
  void initState() {
    super.initState();
    final app = AppScope.read(context);
    final sems = app.semesters;
    gpa = [
      for (var i = 0; i < 12; i++)
        TextEditingController(
            text: i < sems.length && sems[i] != null ? '${sems[i]!.gpa}' : '')
    ];
    cr = [
      for (var i = 0; i < 12; i++)
        TextEditingController(
            text:
                i < sems.length && sems[i] != null ? '${sems[i]!.credits}' : '')
    ];
    target = TextEditingController(text: '${app.profile?.gpaTarget ?? 3.6}');
    targetCredits =
        TextEditingController(text: '${app.profile?.targetCredits ?? 130}');
    targetSemesters =
        TextEditingController(text: '${app.profile?.targetSemesters ?? 9}');
  }

  @override
  void dispose() {
    for (final c in [...gpa, ...cr, target, targetCredits, targetSemesters]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _entered(int i) => gpa[i].text.isNotEmpty || cr[i].text.isNotEmpty;

  int _semesterCount() {
    final n = int.tryParse(targetSemesters.text.trim());
    if (n == null || n < 1) return 1;
    return n > 12 ? 12 : n;
  }

  List<SemesterResult?> _parsed() => [
        for (var i = 0; i < 12; i++)
          (gpa[i].text.isNotEmpty &&
                  cr[i].text.isNotEmpty &&
                  validateSemester(gpa[i].text, cr[i].text).isEmpty)
              ? SemesterResult(
                  semester: i + 1,
                  gpa: double.parse(gpa[i].text.trim()),
                  credits: int.parse(cr[i].text.trim()))
              : null
      ];

  Future<void> _save(AppState app) async {
    final e = <int, Errors>{};
    for (var i = 0; i < 12; i++) {
      if (_entered(i)) {
        final er = validateSemester(gpa[i].text, cr[i].text);
        if (er.isNotEmpty) e[i] = er;
      }
    }
    final te = validateTarget(target.text);
    final tc = int.tryParse(targetCredits.text.trim());
    final ts = int.tryParse(targetSemesters.text.trim());
    setState(() {
      errs
        ..clear()
        ..addAll(e);
      tErr = te;
      targetCreditsError =
          tc == null || tc < 1 || tc > 300 ? 'Нийт кредит 1–300 байна' : null;
      targetSemestersError =
          ts == null || ts < 1 || ts > 12 ? 'Улирал 1–12 байна' : null;
    });
    if (e.isNotEmpty ||
        te != null ||
        targetCreditsError != null ||
        targetSemestersError != null) {
      return;
    }
    final confirmed = await confirmAction(
      context,
      title: 'GPA зорилго хадгалах уу?',
      message: 'Нийт кредит, улирал, голчийн зорилт хадгалагдана.',
      confirmLabel: 'Тийм, хадгалах',
    );
    if (!confirmed || !mounted) return;
    app.saveGpa([
      for (var i = 0; i < 12; i++)
        gpa[i].text.isEmpty
            ? null
            : SemesterResult(
                semester: i + 1,
                gpa: double.parse(gpa[i].text.trim()),
                credits: int.parse(cr[i].text.trim()))
    ], double.parse(target.text.trim()),
        targetCredits: tc!, targetSemesters: ts!);
    setState(() => msg = 'Хадгалагдлаа');
  }

  /// Улирлын нэг талбар: шошгогүй (hint-тэй), алдаа гарвал доор нь жижиг мөр.
  Widget _semField(
      TextEditingController c, String hint, String? error, TextInputType kb) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      AppField(
        controller: c,
        error: error,
        hintText: hint,
        keyboardType: kb,
        onChanged: (_) => setState(() => msg = ''),
      ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child:
              Text(error, style: const TextStyle(color: C.red, fontSize: 11.5)),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final parsed = _parsed();
    final targetOk = validateTarget(target.text) == null;
    final cur = currentGPA(parsed);
    final targetCreditsValue = int.tryParse(targetCredits.text.trim()) ?? 130;
    final targetSemestersValue = int.tryParse(targetSemesters.text.trim()) ?? 9;
    final semesterCount = _semesterCount();
    final req = targetOk
        ? requiredAverage(
            parsed,
            double.parse(target.text.trim()),
            totalSemesters: targetSemestersValue,
            totalCredits: targetCreditsValue,
          )
        : null;
    final entered = [
      for (var i = 0; i < semesterCount; i++)
        if (_entered(i)) i
    ];

    final bars = [
      for (var i = 0; i < semesterCount; i++)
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
        if (entered.isEmpty)
          const EmptyState(title: 'Эхний улирлын дүнгээ оруулна уу'),
        GpaBars(points: bars),
        const SizedBox(height: 12),
        for (var i = 0; i < semesterCount; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                    width: 76,
                    height: 48,
                    child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text('${i + 1}-р улирал',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13)))),
                Expanded(
                    child: _semField(gpa[i], 'Голч', errs[i]?['gpa'],
                        const TextInputType.numberWithOptions(decimal: true))),
                const SizedBox(width: 10),
                Expanded(
                    child: _semField(cr[i], 'Кредит', errs[i]?['credits'],
                        TextInputType.number)),
              ]),
            ),
          ),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          if (msg.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(msg,
                    style: const TextStyle(
                        color: C.grn, fontWeight: FontWeight.w600))),
          FilledButton(
              onPressed: () => _save(app), child: const Text('Хадгалах')),
        ]),
      ]),
    );

    final targetCard = CardBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Зорилтот голч'),
        Wrap(spacing: 12, runSpacing: 8, children: [
          SizedBox(
            width: 150,
            child: FieldBox(
              label: 'Нийт кредит',
              error: targetCreditsError,
              child: AppField(
                controller: targetCredits,
                error: targetCreditsError,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() => msg = ''),
              ),
            ),
          ),
          SizedBox(
            width: 150,
            child: FieldBox(
              label: 'Нийт улирал',
              error: targetSemestersError,
              child: AppField(
                controller: targetSemesters,
                error: targetSemestersError,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() => msg = ''),
              ),
            ),
          ),
        ]),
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
          value: targetOk
              ? double.parse(target.text.trim()).clamp(0, 4).toDouble()
              : 0,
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
      color: (req != null && !req.feasible)
          ? softAmberColor(context)
          : softPrimaryColor(context),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionTitle('Үлдсэн ${req?.remaining ?? '—'} улиралд'),
        if (req != null && req.required != null) ...[
          Text(req.required!.toStringAsFixed(2),
              style:
                  const TextStyle(fontSize: 36, fontWeight: FontWeight.w800)),
          Text('дундаж голч авах шаардлагатай',
              style: TextStyle(color: mutedColor(context))),
          Text('Үлдсэн кредит: ${req.remainingCredits}',
              style: TextStyle(color: mutedColor(context))),
          if (!req.feasible)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                  'Энэ зорилтод хүрэх боломжгүй байна, зорилтоо бууруулна уу.',
                  style: TextStyle(color: C.red)),
            ),
        ] else
          Text('Зөв зорилт оруулна уу.',
              style: TextStyle(color: mutedColor(context))),
      ]),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeader(
            title: 'Голч (GPA) зорилго',
            sub:
                'Нийт кредит, улирал болон улирлын дүнгээ оруулж зорилтот голчид хүрэх оноог тооцоол'),
        const SizedBox(height: 16),
        StatsRow(children: [
          StatCard(
              label: 'Одоогийн голч',
              value: cur.count > 0 ? cur.gpa.toStringAsFixed(2) : '—',
              hint: '${cur.count} улирал · ${cur.credits} кр'),
          StatCard(
              label: 'Зорилтот голч',
              value: targetOk
                  ? double.parse(target.text.trim()).toStringAsFixed(2)
                  : '—',
              hint: '$targetSemestersValue улирлын эцэст',
              tone: 'amb'),
          StatCard(
              label: 'Үлдсэн улирал',
              value: '${req?.remaining ?? 0}',
              hint: '${req?.remainingCredits ?? 0} кредит үлдлээ',
              tone: 'grn'),
        ]),
        const SizedBox(height: 16),
        // Гар утас: Улирал | Зорилго гэсэн 2 таб; өргөн дэлгэц дээр хуучин байдлаараа.
        SectionTabs(
          wide: TwoCol(
            left: semesterCard,
            right: Column(
                children: [targetCard, const SizedBox(height: 16), reqCard]),
          ),
          sections: [
            TabSection('Улирлын дүн', semesterCard,
                icon: Icons.table_rows_outlined),
            TabSection(
                'Зорилго',
                Column(children: [
                  targetCard,
                  const SizedBox(height: 16),
                  reqCard
                ]),
                icon: Icons.flag_outlined),
          ],
        ),
      ],
    );
  }
}
