// pages/TaskNew.jsx + TaskEdit.jsx + components/TaskForm.jsx-ийн Dart хувилбар.
import 'package:flutter/material.dart';
import '../core/dates.dart';
import '../core/validate.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/theme.dart';

const _kinds = [('lab', 'Лаб'), ('quiz', 'Сорил'), ('assignment', 'Бие даалт')];
const _priorities = [('high', 'Өндөр'), ('med', 'Дунд'), ('low', 'Бага')];

/// taskId == null бол шинэ даалгавар, өгөгдсөн бол засах.
class TaskFormPage extends StatefulWidget {
  final String? taskId;
  const TaskFormPage({super.key, this.taskId});

  @override
  State<TaskFormPage> createState() => _TaskFormPageState();
}

class _TaskFormPageState extends State<TaskFormPage> {
  final title = TextEditingController();
  final course = TextEditingController();
  final minutes = TextEditingController(text: '60');
  final notes = TextEditingController();
  String kind = 'assignment';
  String priority = 'med';
  String deadline = '';
  Errors errors = {};
  String formError = '';
  bool _loaded = false;

  bool get isEdit => widget.taskId != null;

  @override
  void dispose() {
    for (final c in [title, course, minutes, notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _load(AppState app) {
    if (_loaded) return;
    _loaded = true;
    if (!isEdit) return;
    final t = app.tasks.where((t) => t.id == widget.taskId).firstOrNull;
    if (t == null) return;
    title.text = t.title;
    course.text = t.course;
    minutes.text = '${t.estimatedMinutes}';
    notes.text = t.notes;
    kind = t.kind;
    priority = t.priority;
    deadline = t.deadline;
  }

  Future<void> _pickDate() async {
    final base =
        isDate(deadline) ? DateTime.parse(deadline) : DateTime.parse(today);
    final d = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (d != null) {
      setState(() => deadline =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}');
    }
  }

  Future<void> _submit(AppState app) async {
    setState(() => formError = '');
    final errs = validateTask(
      title: title.text,
      deadline: deadline,
      estimatedMinutes: minutes.text,
      priority: priority,
      todayDate: today,
      allowPast: isEdit,
    );
    setState(() => errors = errs);
    if (errs.isNotEmpty) return;
    final confirmed = await confirmAction(
      context,
      title: isEdit ? 'Өөрчлөлт хадгалах уу?' : 'Даалгавар нэмэх үү?',
      message: isEdit
          ? 'Оруулсан өөрчлөлтүүд хадгалагдана.'
          : 'Шинэ даалгавар нэмэгдэх үү?',
      confirmLabel: isEdit ? 'Тийм, хадгалах' : 'Тийм, нэмэх',
    );
    if (!confirmed || !mounted) return;
    final res = isEdit
        ? app.updateTask(widget.taskId!,
            title: title.text,
            course: course.text,
            kind: kind,
            deadline: deadline,
            priority: priority,
            estimatedMinutes: minutes.text,
            notes: notes.text)
        : app.addTask(
            title: title.text,
            course: course.text,
            kind: kind,
            deadline: deadline,
            priority: priority,
            estimatedMinutes: minutes.text,
            notes: notes.text);
    if (res.ok) {
      Navigator.of(context).pushReplacementNamed('/planner');
    } else if (res.field != null) {
      setState(() => errors = {res.field!: res.error!});
    } else {
      setState(() => formError = res.error ?? '');
    }
  }

  Future<void> _delete(AppState app) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Даалгавар устгах уу?'),
        content: Text(
            '«${title.text.isEmpty ? 'Нэргүй даалгавар' : title.text}» устгагдах ба холбоотой study block-ууд мөн planner-аас арилна. Энэ үйлдлийг буцаах боломжгүй.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Болих')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: C.red),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Тийм, устгах')),
        ],
      ),
    );
    if (ok == true && mounted) {
      final r = app.deleteTask(widget.taskId!);
      if (r.ok) Navigator.of(context).pushReplacementNamed('/planner');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);

    if (isEdit) {
      final task = app.tasks.where((t) => t.id == widget.taskId).firstOrNull;
      if (task == null) {
        final existsForOther = app.allTasks.any((t) => t.id == widget.taskId);
        return CardBox(
          color: C.ambL,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                existsForOther
                    ? 'Энэ даалгаварт хандах эрхгүй (403)'
                    : 'Даалгавар олдсонгүй (404)',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            OutlinedButton(
                onPressed: () =>
                    Navigator.of(context).pushReplacementNamed('/planner'),
                child: const Text('Planner руу буцах')),
          ]),
        );
      }
      _load(app);
    }

    final completed = isEdit &&
        app.tasks.where((t) => t.id == widget.taskId).first.status ==
            'completed';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(
          title: isEdit ? 'Даалгавар засах' : 'Шинэ даалгавар',
          sub: isEdit
              ? (app.taskById(widget.taskId!)?.course.isNotEmpty == true
                  ? app.taskById(widget.taskId!)!.course
                  : 'Хичээлгүй')
              : 'Deadline, хугацаагаа оруулбал planner study block санал болгоно.',
        ),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FieldBox(
                    label: 'Гарчиг',
                    error: errors['title'],
                    child: AppField(controller: title, error: errors['title'])),
                Wrap(spacing: 12, runSpacing: 0, children: [
                  SizedBox(
                      width: 300,
                      child: FieldBox(
                          label: 'Хичээл',
                          child: AppField(controller: course))),
                  SizedBox(
                    width: 300,
                    child: FieldBox(
                      label: 'Төрөл',
                      child: DropdownButtonFormField<String>(
                        initialValue: kind,
                        items: [
                          for (final k in _kinds)
                            DropdownMenuItem(value: k.$1, child: Text(k.$2)),
                        ],
                        onChanged: (v) => setState(() => kind = v ?? kind),
                      ),
                    ),
                  ),
                ]),
                Wrap(spacing: 12, children: [
                  SizedBox(
                    width: 200,
                    child: FieldBox(
                      label: 'Deadline',
                      error: errors['deadline'],
                      child: OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.event, size: 18),
                        label:
                            Text(deadline.isEmpty ? 'Огноо сонгох' : deadline),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 200,
                    child: FieldBox(
                      label: 'Хугацаа (минут)',
                      error: errors['estimatedMinutes'],
                      child: AppField(
                          controller: minutes,
                          keyboardType: TextInputType.number,
                          error: errors['estimatedMinutes']),
                    ),
                  ),
                  SizedBox(
                    width: 200,
                    child: FieldBox(
                      label: 'Ач холбогдол',
                      error: errors['priority'],
                      child: DropdownButtonFormField<String>(
                        initialValue: priority,
                        items: [
                          for (final p in _priorities)
                            DropdownMenuItem(value: p.$1, child: Text(p.$2)),
                        ],
                        onChanged: (v) =>
                            setState(() => priority = v ?? priority),
                      ),
                    ),
                  ),
                ]),
                FieldBox(
                    label: 'Тэмдэглэл',
                    child: AppField(controller: notes, maxLines: 3)),
                ErrorBanner(formError),
                Row(children: [
                  if (isEdit)
                    OutlinedButton(
                        onPressed: () => _delete(app),
                        child: const Text('Устгах')),
                  const Spacer(),
                  OutlinedButton(
                      onPressed: () async {
                        final navigator = Navigator.of(context);
                        final confirmed = await confirmAction(
                          context,
                          title: 'Хуудаснаас гарах уу?',
                          message: 'Хадгалаагүй өөрчлөлтүүд алдагдана.',
                          confirmLabel: 'Тийм, гарах',
                          dangerous: true,
                        );
                        if (!confirmed || !mounted) return;
                        navigator.pushReplacementNamed('/planner');
                      },
                      child: const Text('Болих')),
                  const SizedBox(width: 8),
                  FilledButton(
                      onPressed: () => _submit(app),
                      child: Text(isEdit ? 'Хадгалах' : 'Нэмэх')),
                ]),
              ],
            ),
          ),
        ),
        if (isEdit) ...[
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: completed
                ? const Notice('Даалгавар дууссан')
                : CardBox(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                              'Дуусгасан гэж тэмдэглэхэд ач холбогдол болон deadline-аас хамаарсан оноо авна.',
                              style: TextStyle(color: C.mut, fontSize: 13)),
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: () {
                              final r = app.completeTask(widget.taskId!);
                              if (r.ok) {
                                Navigator.of(context)
                                    .pushReplacementNamed('/planner');
                              }
                            },
                            child: const Text('Даалгавар дуусгах'),
                          ),
                        ]),
                  ),
          ),
        ],
      ],
    );
  }
}
