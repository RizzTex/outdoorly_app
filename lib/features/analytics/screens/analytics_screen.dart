import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/config/app_colors.dart';
import '../../../core/widgets/neumorphic_card.dart';
import '../../gear_catalog/providers/gear_provider.dart';
import '../../rentals/providers/rental_provider.dart';

/// STATISTIK — doughnut of rentals per category + percentage breakdown.
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  static const List<String> _categories = <String>[
    'Tenda',
    'Carrier',
    'Sleeping Bag',
    'Penerangan',
    'Masak',
    'Accessories',
  ];

  @override
  Widget build(BuildContext context) {
    final RentalProvider rentals = context.watch<RentalProvider>();
    // Watch the catalog too: adding/renaming gear can change categories.
    context.watch<GearProvider>();

    final int total = rentals.rentals.length;
    final List<_CatRow> rows = _buildRows(rentals.categoryCounts, total);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
      children: <Widget>[
        const Text(
          'Alat paling sering disewa',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 14),
        NeumorphicCard(
          child: SizedBox(
            height: 230,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                if (rows.isEmpty)
                  const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      NeumorphicIconBadge(
                        icon: Icons.pie_chart_outline_rounded,
                        size: 52,
                        iconSize: 26,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Belum ada data sewa',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  )
                else
                  SizedBox.expand(
                    child: PieChart(
                      PieChartData(
                        startDegreeOffset: -90,
                        sectionsSpace: 2,
                        centerSpaceRadius: 66,
                        sections: rows
                            .map((_CatRow row) => PieChartSectionData(
                                  value: row.count.toDouble(),
                                  color: row.color,
                                  radius: 46,
                                  showTitle: false,
                                  cornerRadius: 6,
                                  borderSide: const BorderSide(
                                    color: AppColors.surface,
                                    width: 3,
                                  ),
                                ))
                            .toList(growable: false),
                      ),
                    ),
                  ),
                if (rows.isNotEmpty)
                  IgnorePointer(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Text(
                          'Total sewa',
                          style:
                              TextStyle(fontSize: 11, color: AppColors.mute),
                        ),
                        Text(
                          '$total',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (rows.isNotEmpty) ...<Widget>[
          const SizedBox(height: 14),
          NeumorphicCard(
            child: Column(
              children: <Widget>[
                for (int i = 0; i < rows.length; i++)
                  Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
                    child: _BreakdownRow(row: rows[i]),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  List<_CatRow> _buildRows(Map<String, int> counts, int total) {
    if (total == 0) return <_CatRow>[];
    final List<_CatRow> rows = counts.entries
        .map((MapEntry<String, int> e) => _CatRow(
              category: e.key,
              count: e.value,
              pct: ((e.value / total) * 100).round(),
              color: _colorFor(e.key),
            ))
        .toList()
      ..sort((_CatRow a, _CatRow b) => b.count.compareTo(a.count));
    return rows;
  }

  /// Categories keep the blueprint color order; unknown ones fall back.
  Color _colorFor(String category) {
    final int index = _categories.indexOf(category);
    if (index == -1) return AppColors.tintGrey;
    return AppColors.categoryColors[index % AppColors.categoryColors.length];
  }
}

/// One category in the breakdown card.
class _CatRow {
  const _CatRow({
    required this.category,
    required this.count,
    required this.pct,
    required this.color,
  });

  final String category;
  final int count;
  final int pct;
  final Color color;
}

/// Category row: dot + name + count + percentage + progress bar.
class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({required this.row});

  final _CatRow row;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: row.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                row.category,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ),
            Text(
              '${row.count} sewa',
              style: const TextStyle(fontSize: 11.5, color: AppColors.mute),
            ),
            SizedBox(
              width: 42,
              child: Text(
                '${row.pct}%',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        NeumorphicProgressBar(
          progress: row.pct / 100,
          progressColor: row.color,
        ),
      ],
    );
  }
}
