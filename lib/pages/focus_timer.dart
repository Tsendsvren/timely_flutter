// pages/FocusTimer.jsx-ийн Dart хувилбар.
import 'dart:async';
import 'package:flutter/material.dart';
import '../core/companion.dart';
import '../state/app_state.dart';
import '../widgets/companion_card.dart';
import '../widgets/common.dart';
import '../widgets/theme.dart';
import '../widgets/timer_ring.dart';

class FocusTimerPage extends StatefulWidget {
  final String? taskId, blockId;
  const FocusTimerPage({super.key, this.taskId, this.blockId});

  @override
  State<FocusTimerPage> createState() => _FocusTimerPageState();
}

class _FocusTimerPageState extends State<FocusTimerPage> {
  String? taskId;
  final planned = TextEditingController(text: '25');
  String error = '';
  int now = DateTime.now().millisecondsSinceEpoch;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    taskId = widget.taskId;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => now = DateTime.now().millisecondsSinceEpoch);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    planned.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final running = app.runningSession;
    final openTasks = app.tasks.where((t) => t.status != 'completed').toList();
    taskId ??= openTasks.isEmpty ? null : openTasks.first.id;
    if (taskId != null && !openTasks.any((t) => t.id == taskId)) {
      taskId = openTasks.isEmpty ? null : openTasks.first.id;
    }

    final total = (running != null
            ? running.plannedMinutes
            : (int.tryParse(planned.text.trim()) ?? 25)) *
        60;
    final elapsed = running != null
        ? ((now - running.startedAt) ~/ 1000).clamp(0, 1 << 30).toInt()
        : 0;
    final runningTask = running == null ? null : app.taskById(running.taskId);

    void start() {
      final r = app.startFocus(
          taskId: taskId!,
          plannedMinutes: planned.text,
          blockId: widget.blockId);
      setState(() => error = r.ok ? '' : r.error!);
    }

    void stop() {
      final r = app.stopFocus(running!.id);
      if (r.ok) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Focus дууслаа · +${r.pointsEarned} оноо')));
        Navigator.of(context).pushReplacementNamed('/');
      } else {
        setState(() => error = r.error!);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeader(
          title: 'Focus Timer',
          sub:
              '5+ focus минут тутам 1 оноо (өдөрт 240 хүртэл). Төлөвлөсөн хугацаагаа биелүүлбэл +20%, өдөрт 25+ мин бол streak bonus.',
        ),
        const SizedBox(height: 16),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: CardBox(
              child: Column(
                children: [
                  CatCompanion(
                    size: 130,
                    hideNextStep: true,
                    overrideState: running == null
                        ? null
                        : (base) => timerReaction(base,
                            elapsed: elapsed, total: total, seed: running.id),
                  ),
                  const SizedBox(height: 8),
                  TimerRing(elapsed: elapsed, total: total),
                  const SizedBox(height: 12),
                  if (running != null) ...[
                    Text.rich(TextSpan(children: [
                      const TextSpan(
                          text: 'Даалгавар: ', style: TextStyle(color: C.mut)),
                      TextSpan(
                          text: runningTask?.title ?? '—',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ])),
                    const SizedBox(height: 12),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: C.red),
                      onPressed: stop,
                      child: const Padding(
                          padding:
                              EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                          child: Text('Stop')),
                    ),
                  ] else ...[
                    FieldBox(
                      label: 'Даалгавар',
                      child: DropdownButtonFormField<String>(
                        initialValue: taskId,
                        isExpanded: true,
                        items: [
                          for (final t in openTasks)
                            DropdownMenuItem(
                                value: t.id,
                                child: Text(t.title,
                                    overflow: TextOverflow.ellipsis)),
                        ],
                        // Study block-оос эхэлсэн бол даалгаврыг солихгүй.
                        onChanged: widget.blockId != null
                            ? null
                            : (v) => setState(() => taskId = v),
                      ),
                    ),
                    FieldBox(
                      label: 'Төлөвлөсөн хугацаа (минут)',
                      child: AppField(
                        controller: planned,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    FilledButton(
                      onPressed: taskId == null ? null : start,
                      child: const Padding(
                          padding:
                              EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                          child: Text('Start')),
                    ),
                  ],
                  if (error.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ErrorBanner(error)
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
