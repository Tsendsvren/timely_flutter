// pages/Commitments.jsx-ийн Dart хувилбар.
import 'package:flutter/material.dart';
import '../core/dates.dart';
import '../core/models.dart';
import '../core/validate.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/theme.dart';

class CommitmentsPage extends StatefulWidget {
  const CommitmentsPage({super.key});

  @override
  State<CommitmentsPage> createState() => _CommitmentsPageState();
}

class _CommitmentsPageState extends State<CommitmentsPage> {
  final title = TextEditingController();
  String type = 'habit';
  List<int> days = [];
  String start = '18:00';
  String end = '19:30';
  String? editId;
  int tab = 0; // гар утсан дээр: 0 = жагсаалт, 1 = нэмэх/засах
  Errors err = {};
  String msg = '';

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  void _reset() {
    title.clear();
    type = 'habit';
    days = [];
    start = '18:00';
    end = '19:30';
    editId = null;
    err = {};
  }

  double _hours(List<Commitment> list, String t) {
    final mins = list.where((c) => c.type == t).fold<int>(
        0, (a, c) => a + durationMin(c.start, c.end) * c.days.length);
    return (mins / 60 * 10).round() / 10;
  }

  String _fmtH(double h) => h == h.roundToDouble() ? '${h.toInt()}' : '$h';

  Future<void> _pickTime(bool isStart) async {
    final cur = isStart ? start : end;
    final init = isTime(cur)
        ? TimeOfDay(
            hour: int.parse(cur.substring(0, 2)),
            minute: int.parse(cur.substring(3)))
        : const TimeOfDay(hour: 18, minute: 0);
    final t = await showTimePicker(
      context: context,
      initialTime: init,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null) return;
    final v =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    setState(() => isStart ? start = v : end = v);
  }

  Future<void> _submit(AppState app) async {
    final errors = validateCommitment(
        title: title.text, type: type, days: days, start: start, end: end);
    setState(() {
      err = errors;
      msg = '';
    });
    if (errors.isNotEmpty) return;
    final confirmed = await confirmAction(
      context,
      title: editId != null ? 'Өөрчлөлт хадгалах уу?' : 'Ачаалал нэмэх үү?',
      message: editId != null
          ? 'Ачааллын өөрчлөлт хадгалагдана.'
          : 'Шинэ гадуурх ачаалал нэмэгдэх үү?',
      confirmLabel: editId != null ? 'Тийм, хадгалах' : 'Тийм, нэмэх',
    );
    if (!confirmed || !mounted) return;
    final res = editId != null
        ? app.updateCommitment(editId!,
            title: title.text, type: type, days: days, start: start, end: end)
        : app.addCommitment(
            title: title.text, type: type, days: days, start: start, end: end);
    if (!res.ok) {
      setState(() => msg = res.error!);
      return;
    }
    final wasEdit = editId != null;
    setState(() {
      _reset();
      tab = 0;
      msg = wasEdit ? 'Өөрчлөлт хадгалагдлаа' : 'Ачаалал нэмэгдлээ';
    });
  }

  void _edit(Commitment c) {
    setState(() {
      tab = 1;
      editId = c.id;
      title.text = c.title;
      type = c.type;
      days = [...c.days];
      start = c.start;
      end = c.end;
      err = {};
      msg = '';
    });
  }

  Future<void> _remove(AppState app, String id) async {
    final confirmed = await confirmAction(
      context,
      title: 'Ачаалал устгах уу?',
      message: 'Сонгосон гадуурх ачаалал устгагдана.',
      confirmLabel: 'Тийм, устгах',
      dangerous: true,
    );
    if (!confirmed || !mounted) return;
    final r = app.deleteCommitment(id);
    if (!r.ok) {
      setState(() => msg = r.error!);
      return;
    }
    setState(() {
      if (editId == id) _reset();
      msg = 'Ачаалал устгагдлаа';
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final list = app.commitments;

    final left = Column(children: [
      StatsRow(children: [
        for (final e in commitmentTypes.entries)
          StatCard(
              label: '${e.value[0]} (7 хоног)',
              value: '${_fmtH(_hours(list, e.key))} цаг',
              tone: e.value[1]),
      ]),
      const SizedBox(height: 16),
      CardBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionTitle('Бүртгэлтэй ачаалал'),
          if (list.isEmpty)
            const EmptyState(
                title: 'Гадуурх ачаалал бүртгээгүй байна.',
                child: Text('Ажил, клуб, дадлаа нэмээрэй.'))
          else
            for (final c in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: RowItem(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      ConstrainedBox(
                        constraints:
                            const BoxConstraints(minWidth: 140, maxWidth: 320),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              Text(
                                  '${c.days.map((d) => dayNames[d]).join(', ')} · ${c.start} – ${c.end}',
                                  style: const TextStyle(
                                      color: C.mut, fontSize: 12.5)),
                            ]),
                      ),
                      Tag(commitmentTypes[c.type]?[0] ?? c.type,
                          tone: commitmentTypes[c.type]?[1] ?? 'pri'),
                      TextButton(
                          onPressed: () => _edit(c),
                          child: const Text('Засах')),
                      TextButton(
                          onPressed: () => _remove(app, c.id),
                          child: const Text('Устгах')),
                    ],
                  ),
                ),
              ),
        ]),
      ),
    ]);

    final form = CardBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionTitle(editId != null ? 'Ачаалал засах' : 'Шинэ ачаалал нэмэх'),
        Notice(msg),
        FieldBox(
            label: 'Нэр',
            error: err['title'],
            child: AppField(
                controller: title,
                error: err['title'],
                hintText: 'Жишээ: Бокс дасгал')),
        FieldBox(
          label: 'Төрөл',
          error: err['type'],
          child: Segmented<String>(
            options: const [
              ('job', 'Ажил'),
              ('club', 'Клуб'),
              ('habit', 'Дадал')
            ],
            value: type,
            onChanged: (v) => setState(() => type = v),
          ),
        ),
        FieldBox(
          label: 'Давтагдах өдрүүд',
          error: err['days'],
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            for (var i = 0; i < dayNames.length; i++)
              FilterChip(
                label: Text(dayNames[i]),
                selected: days.contains(i),
                showCheckmark: false,
                selectedColor: C.priL,
                onSelected: (_) => setState(
                    () => days.contains(i) ? days.remove(i) : days.add(i)),
              ),
          ]),
        ),
        Row(children: [
          Expanded(
            child: FieldBox(
              label: 'Эхлэх',
              error: err['start'],
              child: OutlinedButton(
                  onPressed: () => _pickTime(true), child: Text(start)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FieldBox(
              label: 'Дуусах',
              error: err['end'],
              child: OutlinedButton(
                  onPressed: () => _pickTime(false), child: Text(end)),
            ),
          ),
        ]),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          if (editId != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: OutlinedButton(
                  onPressed: () => setState(() {
                        _reset();
                        msg = '';
                        tab = 0;
                      }),
                  child: const Text('Болих')),
            ),
          FilledButton(
              onPressed: () => _submit(app), child: const Text('Хадгалах')),
        ]),
      ]),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeader(
          title: 'Гадуурх ачаалал & Дадал',
          sub: 'Ажил, клуб, тогтмол дадлаа бүртгэж төлөвлөгөөнд тусгана',
        ),
        const SizedBox(height: 16),
        // Гар утас: Жагсаалт | Нэмэх (засах) гэсэн 2 таб.
        SectionTabs(
          index: tab,
          onChanged: (i) => setState(() => tab = i),
          narrowHeader: tab == 0 ? Notice(msg) : null,
          wide: TwoCol(left: left, right: form, leftFlex: 3, rightFlex: 2),
          sections: [
            TabSection('Жагсаалт', left, icon: Icons.list_alt_rounded),
            TabSection(editId != null ? 'Засах' : 'Нэмэх', form,
                icon: editId != null
                    ? Icons.edit_outlined
                    : Icons.add_circle_outline),
          ],
        ),
      ],
    );
  }
}
