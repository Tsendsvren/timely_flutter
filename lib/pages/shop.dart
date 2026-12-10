// pages/Shop.jsx-ийн Dart хувилбар.
import 'package:flutter/material.dart';
import '../core/models.dart';
import '../state/app_state.dart';
import '../widgets/cat_avatar.dart';
import '../widgets/common.dart';
import '../widgets/theme.dart';

const _tabs = [
  ('all', 'Бүгд'),
  ('clothes', 'Хувцас'),
  ('color', 'Өнгө'),
  ('accessory', 'Хэрэгсэл')
];

class ShopPage extends StatefulWidget {
  const ShopPage({super.key});

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  String tab = 'all';
  String q = '';
  String? sel;
  String error = '';
  String ok = '';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final profile = app.profile!;
    final points = app.points;
    final items = app.shopItems
        .where((i) => i.isActive)
        .where((i) => tab == 'all' || i.type == tab)
        .where((i) => i.name.toLowerCase().contains(q.trim().toLowerCase()))
        .toList();
    final equipped = app.equippedItems;
    final selected = sel == null ? null : app.shopItem(sel!);
    final preview = selected != null
        ? [...equipped.where((e) => e.type != selected.type), selected]
        : equipped;
    final cost = selected != null && !profile.owned.contains(selected.id)
        ? selected.pricePoints
        : 0;

    void buy(String id) {
      final r = app.buyItem(id);
      setState(() {
        error = r.ok ? '' : r.error!;
        ok = r.ok ? 'Амжилттай худалдаж авлаа' : '';
      });
    }

    final grid = LayoutBuilder(builder: (context, c) {
      final cols = (c.maxWidth / 170).floor().clamp(1, 6).toInt();
      final w = (c.maxWidth - (cols - 1) * 12) / cols;
      return Wrap(spacing: 12, runSpacing: 12, children: [
        for (final i in items)
          SizedBox(
            width: w,
            child: _ItemCard(
              item: i,
              selected: sel == i.id,
              owned: profile.owned.contains(i.id),
              afford: points >= i.pricePoints,
              onPreview: () => setState(() => sel = i.id),
              onBuy: () => buy(i.id),
            ),
          ),
      ]);
    });

    final left =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Segmented<String>(
                options: [for (final t in _tabs) (t.$1, t.$2)],
                value: tab,
                onChanged: (v) => setState(() => tab = v)),
            SizedBox(
              width: 220,
              child: TextField(
                decoration: const InputDecoration(
                    hintText: 'Бараа хайх…',
                    prefixIcon: Icon(Icons.search, size: 20)),
                onChanged: (v) => setState(() => q = v),
              ),
            ),
          ]),
      const SizedBox(height: 12),
      if (items.isEmpty) const EmptyState(title: 'Бараа олдсонгүй') else grid,
    ]);

    final side = CardBox(
      child: Column(children: [
        const SectionTitle('Урьдчилж харах'),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(14)),
          child: CatAvatar(items: preview, size: 160),
        ),
        const SizedBox(height: 12),
        _Metric('Үлдэгдэл', '$points'),
        _Metric('Сонгосон', '−$cost'),
        _Metric('Үлдэх', '${points - cost}'),
      ]),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(
          title: 'Аватарын дэлгүүр',
          sub: 'Цуглуулсан оноогоороо Timely аватартаа хувцас, өнгө авна',
          actions: [
            OutlinedButton(
                onPressed: () => Navigator.of(context).pushNamed('/profile'),
                child: const Text('Аватар тохируулах')),
          ],
        ),
        const SizedBox(height: 12),
        ErrorBanner(error),
        Notice(ok),
        TwoCol(left: left, right: side, leftFlex: 3, rightFlex: 1),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  final String label, value;
  const _Metric(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child:
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: const TextStyle(color: C.mut)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      );
}

class _ItemCard extends StatelessWidget {
  final ShopItem item;
  final bool selected, owned, afford;
  final VoidCallback onPreview, onBuy;
  const _ItemCard({
    required this.item,
    required this.selected,
    required this.owned,
    required this.afford,
    required this.onPreview,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: selected ? C.pri : C.line, width: selected ? 2 : 1),
      ),
      child: Column(children: [
        InkWell(
          onTap: onPreview,
          borderRadius: BorderRadius.circular(12),
          child: Tooltip(
              message: '${item.name} урьдчилж харах',
              child: CatAvatar(items: [item], size: 86)),
        ),
        const SizedBox(height: 6),
        Text(item.name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        Text('★ ${item.pricePoints}', style: const TextStyle(color: C.ambD)),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: owned
              ? FilledButton.tonal(
                  onPressed: null, child: const Text('✓ Өмссөн/Авсан'))
              : (afford
                  ? FilledButton(onPressed: onBuy, child: const Text('Авах'))
                  : OutlinedButton(
                      onPressed: null, child: const Text('Оноо хүрэхгүй'))),
        ),
      ]),
    );
  }
}
