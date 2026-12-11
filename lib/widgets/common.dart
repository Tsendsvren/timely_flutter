// components/ui.jsx-ийн Dart хувилбар.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme.dart';

class PageHeader extends StatelessWidget {
  final String title;
  final String? sub;
  final List<Widget> actions;
  const PageHeader(
      {super.key, required this.title, this.sub, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.start,
      runSpacing: 10,
      spacing: 12,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: textColor(context))),
              if (sub != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child:
                      Text(sub!, style: TextStyle(color: mutedColor(context))),
                ),
            ],
          ),
        ),
        if (actions.isNotEmpty)
          Wrap(spacing: 8, runSpacing: 8, children: actions),
      ],
    );
  }
}

class CardBox extends StatelessWidget {
  final Widget child;
  final Color? color;
  final EdgeInsets padding;
  final bool borderless;
  const CardBox({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(16),
    this.borderless = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: borderless
            ? null
            : Border.all(color: Theme.of(context).dividerColor),
        boxShadow: borderless
            ? null
            : [
                BoxShadow(
                    color: C.pri.withValues(alpha: 0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 6))
              ],
      ),
      child: child,
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
              child: Text(text,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textColor(context)))),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String title;
  final Widget? child;
  const EmptyState({super.key, required this.title, this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Center(
        child: Column(
          children: [
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            if (child != null) ...[const SizedBox(height: 8), child!],
          ],
        ),
      ),
    );
  }
}

class Tag extends StatelessWidget {
  final String text;
  final String tone;
  const Tag(this.text, {super.key, this.tone = 'pri'});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
          color: toneBg(tone), borderRadius: BorderRadius.circular(99)),
      child: Text(text,
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w600, color: toneFg(tone))),
    );
  }
}

class ProgressBar extends StatelessWidget {
  final num value, max;
  final String tone;
  const ProgressBar(
      {super.key, required this.value, this.max = 100, this.tone = 'pri'});

  @override
  Widget build(BuildContext context) {
    final pct = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: pct,
        minHeight: 8,
        backgroundColor: Theme.of(context).dividerColor,
        valueColor: AlwaysStoppedAnimation(toneSolid(tone)),
      ),
    );
  }
}

class ErrorBanner extends StatelessWidget {
  final String? text;
  const ErrorBanner(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    if (text == null || text!.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration:
          BoxDecoration(color: C.redL, borderRadius: BorderRadius.circular(10)),
      child: Text(text!,
          style: const TextStyle(color: C.red, fontWeight: FontWeight.w500)),
    );
  }
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Тийм',
  bool dangerous = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Үгүй'),
        ),
        FilledButton(
          style:
              dangerous ? FilledButton.styleFrom(backgroundColor: C.red) : null,
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}

class Notice extends StatelessWidget {
  final String? text;
  const Notice(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    if (text == null || text!.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration:
          BoxDecoration(color: C.grnL, borderRadius: BorderRadius.circular(10)),
      child: Text(text!,
          style: const TextStyle(color: C.grn, fontWeight: FontWeight.w500)),
    );
  }
}

/// Label + талбар + алдааны мөр.
class FieldBox extends StatelessWidget {
  final String label;
  final String? error;
  final String? hint;
  final Widget child;
  const FieldBox(
      {super.key,
      required this.label,
      this.error,
      this.hint,
      required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 5),
          child,
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(error!,
                  style: const TextStyle(color: C.red, fontSize: 12.5)),
            )
          else if (hint != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(hint!,
                  style: TextStyle(color: mutedColor(context), fontSize: 12.5)),
            ),
        ],
      ),
    );
  }
}

/// Хэлбэржсэн текст талбар (алдаа гарвал улаан хүрээтэй).
class AppField extends StatefulWidget {
  final TextEditingController controller;
  final String? error;
  final String? hintText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscure;
  final int maxLines;
  final bool enabled;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;
  const AppField({
    super.key,
    required this.controller,
    this.error,
    this.hintText,
    this.keyboardType,
    this.inputFormatters,
    this.obscure = false,
    this.maxLines = 1,
    this.enabled = true,
    this.suffix,
    this.onChanged,
    this.focusNode,
  });

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  late bool _obscure;

  @override
  void initState() {
    super.initState();
    _obscure = widget.obscure;
  }

  @override
  void didUpdateWidget(covariant AppField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.obscure != widget.obscure) {
      _obscure = widget.obscure;
    }
  }

  @override
  Widget build(BuildContext context) {
    final suffix = widget.obscure
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.suffix != null) widget.suffix!,
              IconButton(
                tooltip: _obscure ? 'Нууц үг харуулах' : 'Нууц үг нуух',
                icon: Icon(_obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ],
          )
        : widget.suffix;
    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      enabled: widget.enabled,
      obscureText: _obscure,
      maxLines: _obscure ? 1 : widget.maxLines,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: widget.hintText,
        suffixIcon: suffix,
        enabledBorder: widget.error != null
            ? OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: C.red))
            : null,
      ),
    );
  }
}

/// Segmented (job/club/habit гэх мэт).
class Segmented<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  const Segmented(
      {super.key,
      required this.options,
      required this.value,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in options)
          ChoiceChip(
            label: Text(o.$2),
            selected: value == o.$1,
            onSelected: (_) => onChanged(o.$1),
            selectedColor: softPrimaryColor(context),
            labelStyle: TextStyle(
                color: value == o.$1 ? C.pri : mutedColor(context),
                fontWeight: FontWeight.w600),
            side: BorderSide(
                color: value == o.$1 ? C.pri : Theme.of(context).dividerColor),
            showCheckmark: false,
          ),
      ],
    );
  }
}

class StatCard extends StatelessWidget {
  final String label, value;
  final String? hint;
  final IconData? icon;
  final String tone;
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.hint,
    this.icon,
    this.tone = 'pri',
  });

  @override
  Widget build(BuildContext context) {
    return CardBox(
      child: Row(
        children: [
          if (icon != null)
            Container(
              width: 40,
              height: 40,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                  color: toneBg(tone), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: toneFg(tone), size: 20),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style:
                        TextStyle(color: mutedColor(context), fontSize: 12.5)),
                Text(value,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w700)),
                if (hint != null)
                  Text(hint!,
                      style:
                          TextStyle(color: mutedColor(context), fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Нарийн дэлгэц дээр нэг багана, өргөн дэлгэц дээр хоёр багана.
class TwoCol extends StatelessWidget {
  final Widget left, right;
  final int leftFlex, rightFlex;
  final double breakpoint;
  const TwoCol({
    super.key,
    required this.left,
    required this.right,
    this.leftFlex = 3,
    this.rightFlex = 2,
    this.breakpoint = 860,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < breakpoint) {
        return Column(children: [left, const SizedBox(height: 16), right]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: leftFlex, child: left),
          const SizedBox(width: 16),
          Expanded(flex: rightFlex, child: right),
        ],
      );
    });
  }
}

/// Тоон статистикийн мөр (2-3 карт). Нарийн дэлгэц дээр хэвтээ гүйлгэдэг
/// нягт мөр болгож, босоо зайг хэмнэнэ.
class StatsRow extends StatelessWidget {
  final List<Widget> children;
  const StatsRow({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 640 && children.length > 1) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++)
                  Padding(
                    padding: EdgeInsets.only(
                        right: i == children.length - 1 ? 0 : 10),
                    child: SizedBox(width: 190, child: children[i]),
                  ),
              ],
            ),
          ),
        );
      }
      final cols = children.length;
      final w = (c.maxWidth - (cols - 1) * 12) / cols;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [for (final ch in children) SizedBox(width: w, child: ch)],
      );
    });
  }
}

/// Мөр бүрийн саарал дэвсгэртэй хайрцаг (React-ийн `.row-item`).
class RowItem extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  const RowItem({super.key, required this.child, this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? Theme.of(context).scaffoldBackgroundColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(12), child: child),
      ),
    );
  }
}

const Map<String, List<String>> priorityLabels = {
  'high': ['Өндөр', 'red'],
  'med': ['Дунд', 'amb'],
  'low': ['Бага', 'grn'],
};
const Map<String, String> statusLabels = {
  'pending': 'Хүлээгдэж буй',
  'completed': 'Дууссан',
  'rescheduled': 'Шилжүүлсэн',
};
const Map<String, List<String>> commitmentTypes = {
  'job': ['Ажил', 'amb'],
  'club': ['Клуб', 'blu'],
  'habit': ['Дадал', 'grn'],
};

/// Градиент акцент бүхий дугуй үндсэн товч (A+D загвар).
class GradientButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final IconData? icon;
  final bool expand;
  const GradientButton(
      {super.key,
      required this.onPressed,
      required this.child,
      this.icon,
      this.expand = false});

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final btn = Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: C.gradient,
            borderRadius: BorderRadius.circular(99),
            boxShadow: [
              BoxShadow(
                  color: C.pri.withValues(alpha: 0.32),
                  blurRadius: 14,
                  offset: const Offset(0, 6))
            ],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(99),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: Colors.white, size: 18),
                    const SizedBox(width: 8)
                  ],
                  DefaultTextStyle.merge(
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700),
                      child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}

/// SectionTabs-ийн нэг хэсэг.
class TabSection {
  final String label;
  final IconData? icon;
  final Widget child;
  const TabSection(this.label, this.child, {this.icon});
}

/// Нарийн дэлгэц (гар утас) дээр урт хуудсыг хэсэг хэсгээр нь табаар
/// (нэг дор нэг хэсгийг) харуулна. Өргөн дэлгэц дээр `wide` (хуучин
/// зохион байгуулалт) хэвээр харагдана.
///
/// `index` + `onChanged` өгвөл хуудас таб-аа өөрөө удирдана.
/// `narrowHeader` нь зөвхөн нарийн дэлгэц дээр таб-уудын дээр гарна.
class SectionTabs extends StatefulWidget {
  final List<TabSection> sections;
  final Widget? wide;
  final Widget? narrowHeader;
  final double breakpoint;
  final int? index;
  final ValueChanged<int>? onChanged;
  const SectionTabs({
    super.key,
    required this.sections,
    this.wide,
    this.narrowHeader,
    this.breakpoint = 860,
    this.index,
    this.onChanged,
  });

  @override
  State<SectionTabs> createState() => _SectionTabsState();
}

class _SectionTabsState extends State<SectionTabs> {
  int _i = 0;

  int get _cur =>
      (widget.index ?? _i).clamp(0, widget.sections.length - 1).toInt();

  void _set(int i) {
    if (widget.index == null) setState(() => _i = i);
    widget.onChanged?.call(i);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (widget.wide != null && c.maxWidth >= widget.breakpoint) {
        return widget.wide!;
      }
      final cur = _cur;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.narrowHeader != null) ...[
            widget.narrowHeader!,
            const SizedBox(height: 12),
          ],
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Row(children: [
              for (var i = 0; i < widget.sections.length; i++)
                Expanded(
                  child: _TabPill(
                    section: widget.sections[i],
                    selected: i == cur,
                    onTap: () => _set(i),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: KeyedSubtree(
              key: ValueKey(cur),
              child: widget.sections[cur].child,
            ),
          ),
        ],
      );
    });
  }
}

class _TabPill extends StatelessWidget {
  final TabSection section;
  final bool selected;
  final VoidCallback onTap;
  const _TabPill(
      {required this.section, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : mutedColor(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        decoration: BoxDecoration(
          gradient: selected ? C.gradient : null,
          borderRadius: BorderRadius.circular(99),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (section.icon != null) ...[
              Icon(section.icon, size: 16, color: fg),
              const SizedBox(width: 5),
            ],
            Text(section.label,
                maxLines: 1,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: fg)),
          ]),
        ),
      ),
    );
  }
}

/// Дарахад дэлгэрдэг/хураагддаг карт. Ховор хэрэглэдэг эсвэл урт
/// агуулгыг анхнаасаа нууж, дэлгэцийг богиносгоход ашиглана.
class CollapseCard extends StatefulWidget {
  final String title;
  final Widget? badge;
  final Widget child;
  final bool initiallyExpanded;
  const CollapseCard({
    super.key,
    required this.title,
    required this.child,
    this.badge,
    this.initiallyExpanded = true,
  });

  @override
  State<CollapseCard> createState() => _CollapseCardState();
}

class _CollapseCardState extends State<CollapseCard> {
  late bool _open = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return CardBox(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              child: Row(children: [
                Expanded(
                  child: Text(widget.title,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: textColor(context))),
                ),
                if (widget.badge != null) ...[
                  widget.badge!,
                  const SizedBox(width: 6)
                ],
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: Icon(Icons.expand_more, color: mutedColor(context)),
                ),
              ]),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.topCenter,
            child: _open
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: widget.child,
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
