// pages/AdminShop.jsx-ийн Dart хувилбар.
import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/validate.dart';
import '../state/app_state.dart';
import '../widgets/cat_avatar.dart';
import '../widgets/common.dart';
import '../widgets/theme.dart';

const _types = {
  'clothes': ['Хувцас', 'amb'],
  'color': ['Өнгө', 'pri'],
  'accessory': ['Хэрэгсэл', 'blu'],
};
const _pageSize = 5;
const _defaultColor = Color(0xFF6F93EA);
const _swatches = [
  Color(0xFF6F93EA),
  Color(0xFF8B5CF6),
  Color(0xFFEC4899),
  Color(0xFFEF4444),
  Color(0xFFF5A524),
  Color(0xFFEAB308),
  Color(0xFF22C55E),
  Color(0xFF14B8A6),
  Color(0xFF3B82F6),
  Color(0xFF1B1B2F),
];

Look _lookOf(String type, Color c) => type == 'color'
    ? Look(color: c)
    : (type == 'clothes' ? Look(hat: c) : const Look(glasses: true));

class AdminShopPage extends StatefulWidget {
  const AdminShopPage({super.key});

  @override
  State<AdminShopPage> createState() => _AdminShopPageState();
}

class _AdminShopPageState extends State<AdminShopPage> {
  final name = TextEditingController();
  final price = TextEditingController();
  String type = 'clothes';
  Color color = _defaultColor;
  String? editId;
  Errors err = {};
  String msg = '';
  String q = '';
  int page = 1;

  @override
  void dispose() {
    name.dispose();
    price.dispose();
    super.dispose();
  }

  void _reset() {
    name.clear();
    price.clear();
    type = 'clothes';
    color = _defaultColor;
    editId = null;
    err = {};
  }

  Future<void> _submit(AppState app) async {
    final er =
        validateShopItem(name: name.text, type: type, pricePoints: price.text);
    setState(() {
      err = er;
      msg = '';
    });
    if (er.isNotEmpty) return;
    final confirmed = await confirmAction(
      context,
      title: editId != null ? 'Өөрчлөлт хадгалах уу?' : 'Бараа нэмэх үү?',
      message: editId != null
          ? 'Дэлгүүрийн барааны мэдээлэл шинэчлэгдэнэ.'
          : 'Шинэ бараа дэлгүүрт нэмэгдэх үү?',
      confirmLabel: editId != null ? 'Тийм, хадгалах' : 'Тийм, нэмэх',
    );
    if (!confirmed || !mounted) return;
    final look = _lookOf(type, color);
    final r = editId != null
        ? app.updateShopItem(editId!,
            name: name.text, type: type, pricePoints: price.text, look: look)
        : app.addShopItem(
            name: name.text, type: type, pricePoints: price.text, look: look);
    if (!r.ok) {
      setState(() => err = {r.field ?? 'name': r.error!});
      return;
    }
    final wasEdit = editId != null;
    setState(() {
      _reset();
      msg = wasEdit ? 'Өөрчлөлт хадгалагдлаа' : 'Дэлгүүрт нэмэгдлээ';
    });
  }

  void _edit(ShopItem i) {
    setState(() {
      editId = i.id;
      name.text = i.name;
      price.text = '${i.pricePoints}';
      type = i.type;
      color = i.look.color ?? i.look.hat ?? _defaultColor;
      err = {};
      msg = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final all = app.shopItems.where((i) => i.isActive).toList();
    final filtered = all
        .where((i) => i.name.toLowerCase().contains(q.trim().toLowerCase()))
        .toList();
    final pages = (filtered.length / _pageSize).ceil().clamp(1, 9999).toInt();
    final cur = page.clamp(1, pages).toInt();
    final shown = filtered.skip((cur - 1) * _pageSize).take(_pageSize).toList();
    final activeUsers = app.users.where((u) => u.role == 'member').length;

    final list = CardBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Бараанууд'),
        SizedBox(
          width: 260,
          child: TextField(
            decoration: const InputDecoration(
                hintText: 'Нэрээр хайх…',
                prefixIcon: Icon(Icons.search, size: 20)),
            onChanged: (v) => setState(() {
              q = v;
              page = 1;
            }),
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const EmptyState(title: 'Бараа алга.')
        else ...[
          for (final i in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: RowItem(
                child: Row(children: [
                  CatAvatar(items: [i], size: 44),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(i.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          Text('★ ${i.pricePoints}',
                              style: const TextStyle(
                                  color: C.mut, fontSize: 12.5)),
                        ]),
                  ),
                  Tag(_types[i.type]![0], tone: _types[i.type]![1]),
                  TextButton(
                      onPressed: () => _edit(i), child: const Text('Засах')),
                  TextButton(
                      onPressed: () async {
                        final confirmed = await confirmAction(
                          context,
                          title: 'Бараа устгах уу?',
                          message: '«${i.name}» бараа устгагдана.',
                          confirmLabel: 'Тийм, устгах',
                          dangerous: true,
                        );
                        if (!confirmed || !mounted) return;
                        app.deleteShopItem(i.id);
                      },
                      child: const Text('Устгах')),
                ]),
              ),
            ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
                onPressed:
                    cur <= 1 ? null : () => setState(() => page = cur - 1),
                icon: const Icon(Icons.arrow_back)),
            Text('$cur / $pages', style: const TextStyle(color: C.mut)),
            IconButton(
                onPressed:
                    cur >= pages ? null : () => setState(() => page = cur + 1),
                icon: const Icon(Icons.arrow_forward)),
          ]),
        ],
      ]),
    );

    final form = CardBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionTitle(editId != null ? 'Бараа засах' : 'Шинэ бараа нэмэх'),
        Notice(msg),
        FieldBox(
            label: 'Нэр',
            error: err['name'],
            child: AppField(
                controller: name,
                error: err['name'],
                hintText: 'Жишээ: Шар малгай')),
        FieldBox(
          label: 'Төрөл',
          error: err['type'],
          child: Segmented<String>(
            options: const [
              ('clothes', 'Хувцас'),
              ('color', 'Өнгө'),
              ('accessory', 'Хэрэгсэл')
            ],
            value: type,
            onChanged: (v) => setState(() => type = v),
          ),
        ),
        FieldBox(
            label: 'Үнэ (оноо)',
            error: err['pricePoints'],
            child: AppField(
                controller: price,
                error: err['pricePoints'],
                keyboardType: TextInputType.number)),
        FieldBox(
          label: 'Өнгө',
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in _swatches)
              InkWell(
                customBorder: const CircleBorder(),
                onTap: () => setState(() => color = s),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: s,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: s == color ? C.ink : Colors.transparent,
                        width: 2.5),
                  ),
                ),
              ),
          ]),
        ),
        Center(
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(12)),
            child: CatAvatar(lookOverride: _lookOf(type, color), size: 90),
          ),
        ),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          if (editId != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: OutlinedButton(
                  onPressed: () => setState(_reset),
                  child: const Text('Болих')),
            ),
          FilledButton(
              onPressed: () => _submit(app),
              child: Text(editId != null ? 'Хадгалах' : 'Дэлгүүрт нэмэх')),
        ]),
      ]),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeader(
            title: 'Дэлгүүр удирдах (Админ)',
            sub: 'ShopItem CRUD · аватарын хувцас, өнгө, хэрэгсэл'),
        const SizedBox(height: 16),
        StatsRow(children: [
          StatCard(label: 'Нийт бараа', value: '${all.length}'),
          StatCard(label: 'Борлуулалт', value: '${app.purchases}', tone: 'amb'),
          StatCard(
              label: 'Идэвхтэй хэрэглэгч', value: '$activeUsers', tone: 'grn'),
        ]),
        const SizedBox(height: 16),
        TwoCol(left: list, right: form),
      ],
    );
  }
}
