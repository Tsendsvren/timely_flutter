// WorkloadChart.jsx болон GpaGoal-ийн багана график.
import 'package:flutter/material.dart';
import 'theme.dart';

class DayLoad {
  final String name, date;
  final double hours;
  const DayLoad(this.name, this.date, this.hours);
}

class WorkloadChart extends StatelessWidget {
  final List<DayLoad> data;
  final String todayDate;
  const WorkloadChart({super.key, required this.data, required this.todayDate});

  @override
  Widget build(BuildContext context) {
    final total = data.fold<double>(0, (a, w) => a + w.hours);
    if (total == 0) {
      return Text(
        'Энэ долоо хоногт ачаалал алга. Хичээл, ачаалал, даалгавар нэмэхэд энд харагдана.',
        style: TextStyle(color: mutedColor(context), fontSize: 13),
      );
    }
    final maxH = data.fold<double>(1, (a, w) => w.hours > a ? w.hours : a);
    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final w in data)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(_fmt(w.hours),
                      style:
                          TextStyle(fontSize: 11, color: mutedColor(context))),
                  const SizedBox(height: 3),
                  Container(
                    width: 22,
                    height: (w.hours / maxH) * 100,
                    decoration: BoxDecoration(
                      color: w.date == todayDate
                          ? C.pri
                          : softPrimaryColor(context),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(w.name,
                      style: TextStyle(
                          fontSize: 12,
                          color: w.date == todayDate
                              ? textColor(context)
                              : mutedColor(context),
                          fontWeight: w.date == todayDate
                              ? FontWeight.w700
                              : FontWeight.w400)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _fmt(double h) =>
      h == h.roundToDouble() ? h.toInt().toString() : h.toStringAsFixed(1);
}

class BarPoint {
  final String label;
  final double value;
  final bool filled;
  const BarPoint(this.label, this.value, {this.filled = true});
}

/// 0–4.0 хүртэлх голчийн багана график. `filled: false` бол зорилтын (гэрэлтэй) багана.
class GpaBars extends StatelessWidget {
  final List<BarPoint> points;
  const GpaBars({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 190,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final p in points)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(p.value > 0 ? p.value.toStringAsFixed(2) : '',
                      style:
                          TextStyle(fontSize: 11, color: textColor(context))),
                  const SizedBox(height: 3),
                  Container(
                    width: 22,
                    height: (p.value / 4) * 130,
                    decoration: BoxDecoration(
                      color: p.filled ? C.pri : softPrimaryColor(context),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(p.label,
                      style:
                          TextStyle(fontSize: 12, color: mutedColor(context))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
