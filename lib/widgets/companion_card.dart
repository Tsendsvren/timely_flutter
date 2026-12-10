// components/CatCompanion.jsx + useCompanion.js-ийн Dart хувилбар.
import 'dart:async';
import 'package:flutter/material.dart';
import '../core/companion.dart';
import '../core/dates.dart';
import '../state/app_state.dart';
import 'cat_avatar.dart';
import 'common.dart';
import 'theme.dart';

/// Нэвтэрсэн оюутны өгөгдлөөс муурын төлөвийг гаргана. Админд null.
CompanionState? companionFor(AppState app, {int shift = 0, DateTime? now}) {
  final user = app.user;
  final profile = app.profile;
  if (user == null || user.role != 'member' || profile == null) return null;
  final t = now ?? DateTime.now();
  return getCompanionState(
    todayDate: today,
    realToday: dateFromTimestamp(t.millisecondsSinceEpoch),
    hour: t.hour,
    minute: t.minute,
    name: user.name,
    tasks: app.tasks,
    blocks: app.blocks,
    sessions: app.sessions,
    grades: app.grades,
    semesters: app.semesters,
    gpaTarget: profile.gpaTarget,
    gpaTargetCredits: profile.targetCredits ?? 130,
    gpaTargetSemesters: profile.targetSemesters ?? 9,
    pointsLog: profile.pointsLog,
    shift: shift,
  );
}

/// Амьд хамтрагч муур: яриа бөмбөлөг, сэтгэл/эрч хүч/дотно байдлын заагч.
/// Муур дээр дарвал энхрийлүүлж, өөр үг хэлнэ.
class CatCompanion extends StatefulWidget {
  final double size;
  final bool meters;
  final bool hideNextStep;

  /// Focus Timer шиг тусгай үед төлөвийг дарж бичнэ.
  final CompanionState Function(CompanionState base)? overrideState;
  final void Function(NextStep step)? onNextStep;

  const CatCompanion({
    super.key,
    this.size = 150,
    this.meters = false,
    this.hideNextStep = false,
    this.overrideState,
    this.onNextStep,
  });

  @override
  State<CatCompanion> createState() => _CatCompanionState();
}

class _CatCompanionState extends State<CatCompanion> {
  int shift = 0;
  bool hidden = false;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Эрч хүч, хоцролт цагаас хамаарах тул минут тутам шинэчилнэ.
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final base = companionFor(app, shift: shift);
    if (base == null) return const SizedBox.shrink();
    final view =
        widget.overrideState != null ? widget.overrideState!(base) : base;
    final nextStep = (widget.overrideState != null || widget.hideNextStep)
        ? null
        : view.nextStep;
    final bond = view.bond;

    return Column(
      children: [
        if (hidden)
          TextButton(
              onPressed: () => setState(() => hidden = false),
              child: const Text('Муур юу гэж байна?'))
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
            decoration: BoxDecoration(
              color: softPrimaryColor(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(view.line,
                          style: const TextStyle(fontSize: 13.5, height: 1.35)),
                      if (nextStep != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: FilledButton.tonal(
                            onPressed: () => widget.onNextStep?.call(nextStep),
                            child: Text(nextStep.label),
                          ),
                        ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => setState(() => hidden = true),
                  child: Padding(
                    padding: EdgeInsets.all(4),
                    child:
                        Icon(Icons.close, size: 16, color: mutedColor(context)),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => setState(() {
            shift++;
            hidden = false;
          }),
          child: CatAvatar(
            items: app.equippedItems,
            size: widget.size,
            emotion: view.emotion,
            glow: view.glow,
            activity: view.activity,
            animate: true,
          ),
        ),
        if (widget.meters) ...[
          const SizedBox(height: 10),
          _Meter(
              label: 'Сэтгэл',
              value: moodLabel(view.mood.score),
              bar: ProgressBar(value: view.mood.score, max: 100, tone: 'grn')),
          _Meter(
              label: 'Эрч хүч',
              value: view.energy.text,
              bar:
                  ProgressBar(value: view.energy.value, max: 100, tone: 'amb')),
          _Meter(
            label: 'Дотно байдал',
            value: bond.stage.name,
            bar: ProgressBar(
                value: bond.progress, max: bond.required, tone: 'blu'),
            footer:
                '${bond.next != null ? '"${bond.next!.name}" хүртэл ${bond.required - bond.progress} дотно оноо' : 'Хамгийн дотно түвшин'} · ${bond.days} өдөр хамт',
          ),
          if (view.reasons.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(view.reasons.join(' · '),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: mutedColor(context), fontSize: 12)),
            ),
        ],
      ],
    );
  }
}

class _Meter extends StatelessWidget {
  final String label, value;
  final Widget bar;
  final String? footer;
  const _Meter(
      {required this.label,
      required this.value,
      required this.bar,
      this.footer});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 13)),
              Text(value,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 4),
          bar,
          if (footer != null)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(footer!,
                  style: TextStyle(color: mutedColor(context), fontSize: 12)),
            ),
        ],
      ),
    );
  }
}
