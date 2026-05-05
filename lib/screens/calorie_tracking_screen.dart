import 'dart:math';
import 'package:flutter/material.dart';
import '../viewmodels/meal_plan_viewmodel.dart';
import '../constants/app_theme.dart';
import '../constants/colors.dart';

class CalorieTrackingScreen extends StatefulWidget {
  final MealPlanViewModel viewModel;

  const CalorieTrackingScreen({
    super.key,
    required this.viewModel,
  });

  @override
  State<CalorieTrackingScreen> createState() => _CalorieTrackingScreenState();
}

enum _StatsRange { sevenDays, thirtyDays, ninetyDays }

extension on _StatsRange {
  int get days => switch (this) {
        _StatsRange.sevenDays => 7,
        _StatsRange.thirtyDays => 30,
        _StatsRange.ninetyDays => 90,
      };

  String get label => switch (this) {
        _StatsRange.sevenDays => '7 days',
        _StatsRange.thirtyDays => '30 days',
        _StatsRange.ninetyDays => '90 days',
      };
}

class _DailyEntry {
  final DateTime date;
  final int calories;
  final double protein;
  final double carbs;
  final double fat;

  _DailyEntry({
    required this.date,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });
}

class _CalorieTrackingScreenState extends State<CalorieTrackingScreen> {
  _StatsRange _range = _StatsRange.sevenDays;

  List<_DailyEntry> _generateEntries(int days) {
    final rnd = Random(days * 7);
    final today = DateTime.now();
    final calorieGoal = widget.viewModel.totalCalories > 0
        ? widget.viewModel.totalCalories
        : 2200;
    return List.generate(days, (i) {
      final date = today.subtract(Duration(days: days - 1 - i));
      final base = calorieGoal - 200;
      final variance = rnd.nextInt(700) - 200;
      final calories = (base + variance).clamp(900, calorieGoal + 400);
      final protein = 60 + rnd.nextDouble() * 80;
      final carbs = 150 + rnd.nextDouble() * 150;
      final fat = 40 + rnd.nextDouble() * 50;
      return _DailyEntry(
        date: date,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final entries = _generateEntries(_range.days);
    final goal = widget.viewModel.totalCalories > 0
        ? widget.viewModel.totalCalories
        : 2200;

    final avgCal =
        entries.fold<int>(0, (a, b) => a + b.calories) ~/ entries.length;
    final avgProtein =
        entries.fold<double>(0, (a, b) => a + b.protein) / entries.length;
    final daysOnTarget =
        entries.where((e) => (e.calories - goal).abs() <= goal * 0.10).length;
    final bestDay = entries.reduce((a, b) => a.calories > b.calories ? a : b);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Statistics',
                style: AppText.display(
                  size: 28,
                  weight: FontWeight.w400,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Last ${_range.label.toLowerCase()} of activity',
                style: const TextStyle(
                  color: Color(0xFF5F6470),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              _buildRangeSelector(),
              const SizedBox(height: 16),
              _buildSummaryRow(
                avgCal: avgCal,
                avgProtein: avgProtein,
                daysOnTarget: daysOnTarget,
                totalDays: entries.length,
              ),
              const SizedBox(height: 16),
              _buildCalorieChartCard(entries, goal),
              const SizedBox(height: 16),
              _buildMacroBreakdownCard(entries),
              const SizedBox(height: 16),
              _buildHighlightsCard(bestDay, daysOnTarget, entries.length),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRangeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (final r in _StatsRange.values)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _range = r),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: _range == r ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: _range == r
                        ? [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    r.label,
                    style: TextStyle(
                      color: _range == r
                          ? const Color(0xFF111418)
                          : const Color(0xFF5F6470),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow({
    required int avgCal,
    required double avgProtein,
    required int daysOnTarget,
    required int totalDays,
  }) {
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            label: 'Avg calories',
            value: '$avgCal',
            unit: 'kcal',
            accent: const Color(0xFF3B82F6),
            icon: Icons.local_fire_department_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildSummaryCard(
            label: 'Avg protein',
            value: avgProtein.toStringAsFixed(0),
            unit: 'g',
            accent: const Color(0xFF10B981),
            icon: Icons.fitness_center_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildSummaryCard(
            label: 'On target',
            value: '$daysOnTarget',
            unit: '/ $totalDays',
            accent: const Color(0xFF8B5CF6),
            icon: Icons.flag_rounded,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String label,
    required String value,
    required String unit,
    required Color accent,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 14, color: accent),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF5F6470),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    color: Color(0xFF111418),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text: ' $unit',
                  style: const TextStyle(
                    color: Color(0xFF9AA0A6),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalorieChartCard(List<_DailyEntry> entries, int goal) {
    final maxCal = entries.fold<int>(0, (a, b) => max(a, b.calories));
    final chartMax = max(maxCal, goal) * 1.1;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Daily calories',
                style: TextStyle(
                  color: Color(0xFF111418),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Row(
                children: [
                  _legendDot(const Color(0xFF3B82F6)),
                  const SizedBox(width: 4),
                  const Text('On target',
                      style:
                          TextStyle(color: Color(0xFF5F6470), fontSize: 11)),
                  const SizedBox(width: 10),
                  _legendDot(const Color(0xFFE5E7EB)),
                  const SizedBox(width: 4),
                  Text(
                    'Goal $goal',
                    style:
                        const TextStyle(color: Color(0xFF5F6470), fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 160,
            child: _BarChart(
              entries: entries,
              maxValue: chartMax,
              goal: goal.toDouble(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildMacroBreakdownCard(List<_DailyEntry> entries) {
    final totalCarbs = entries.fold<double>(0, (a, b) => a + b.carbs);
    final totalProtein = entries.fold<double>(0, (a, b) => a + b.protein);
    final totalFat = entries.fold<double>(0, (a, b) => a + b.fat);
    final total = totalCarbs + totalProtein + totalFat;
    final cP = totalCarbs / total;
    final pP = totalProtein / total;
    final fP = totalFat / total;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Macro breakdown',
            style: TextStyle(
              color: Color(0xFF111418),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  Expanded(
                    flex: (cP * 1000).round(),
                    child: Container(color: const Color(0xFFEF4444)),
                  ),
                  Expanded(
                    flex: (pP * 1000).round(),
                    child: Container(color: const Color(0xFF10B981)),
                  ),
                  Expanded(
                    flex: (fP * 1000).round(),
                    child: Container(color: const Color(0xFF8B5CF6)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _macroLine(
                  'Carbs',
                  totalCarbs / entries.length,
                  cP,
                  const Color(0xFFEF4444),
                ),
              ),
              Expanded(
                child: _macroLine(
                  'Protein',
                  totalProtein / entries.length,
                  pP,
                  const Color(0xFF10B981),
                ),
              ),
              Expanded(
                child: _macroLine(
                  'Fat',
                  totalFat / entries.length,
                  fP,
                  const Color(0xFF8B5CF6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroLine(String label, double avg, double pct, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _legendDot(color),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF5F6470),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${avg.toStringAsFixed(0)}g',
          style: const TextStyle(
            color: Color(0xFF111418),
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          '${(pct * 100).toStringAsFixed(0)}%',
          style: const TextStyle(
            color: Color(0xFF9AA0A6),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildHighlightsCard(_DailyEntry bestDay, int onTarget, int totalDays) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final dateStr =
        '${months[bestDay.date.month - 1]} ${bestDay.date.day}';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Highlights',
            style: TextStyle(
              color: Color(0xFF111418),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          _highlightRow(
            icon: Icons.star_rounded,
            color: const Color(0xFFF59E0B),
            title: 'Highest day',
            subtitle: '$dateStr · ${bestDay.calories} kcal',
          ),
          const SizedBox(height: 10),
          _highlightRow(
            icon: Icons.check_circle_rounded,
            color: const Color(0xFF10B981),
            title: 'Days within goal',
            subtitle: '$onTarget of $totalDays days within ±10%',
          ),
          const SizedBox(height: 10),
          _highlightRow(
            icon: Icons.trending_up_rounded,
            color: const Color(0xFF3B82F6),
            title: 'Streak',
            subtitle:
                'You logged calories every day in the last ${_range.label.toLowerCase()}',
          ),
        ],
      ),
    );
  }

  Widget _highlightRow({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF111418),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF5F6470),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BarChart extends StatelessWidget {
  final List<_DailyEntry> entries;
  final num maxValue;
  final double goal;

  const _BarChart({
    required this.entries,
    required this.maxValue,
    required this.goal,
  });

  @override
  Widget build(BuildContext context) {
    final count = entries.length;
    final showLabels = count <= 14;
    final gap = count <= 14
        ? 4.0
        : count <= 30
            ? 2.0
            : 1.0;
    final radius = count <= 14 ? 6.0 : count <= 30 ? 3.0 : 1.5;
    final labelArea = showLabels ? 24.0 : 0.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final chartHeight = constraints.maxHeight - labelArea;
        final goalY = chartHeight - ((goal / maxValue) * chartHeight);
        return Column(
          children: [
            SizedBox(
              height: chartHeight,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: goalY,
                    child: CustomPaint(
                      size: Size(constraints.maxWidth, 1),
                      painter: _DashedLinePainter(),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < entries.length; i++) ...[
                        Expanded(
                          child: _ChartBar(
                            entry: entries[i],
                            maxValue: maxValue,
                            goal: goal,
                            radius: radius,
                          ),
                        ),
                        if (i < entries.length - 1) SizedBox(width: gap),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (showLabels)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    for (var i = 0; i < entries.length; i++) ...[
                      Expanded(
                        child: Center(
                          child: Text(
                            _dayLabel(entries[i].date.weekday),
                            style: const TextStyle(
                              color: Color(0xFF9AA0A6),
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      if (i < entries.length - 1) SizedBox(width: gap),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  String _dayLabel(int weekday) {
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return labels[(weekday - 1) % 7];
  }
}

class _ChartBar extends StatelessWidget {
  final _DailyEntry entry;
  final num maxValue;
  final double goal;
  final double radius;

  const _ChartBar({
    required this.entry,
    required this.maxValue,
    required this.goal,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = (entry.calories / maxValue).clamp(0.0, 1.0);
    final onTarget = (entry.calories - goal).abs() <= goal * 0.10;
    final color =
        onTarget ? const Color(0xFF3B82F6) : const Color(0xFFC7D7FE);

    return LayoutBuilder(
      builder: (context, c) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            height: max(c.maxHeight * ratio, 2),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
            ),
          ),
        );
      },
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE5E7EB)
      ..strokeWidth = 1;
    const dashWidth = 4.0;
    const dashSpace = 4.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dashWidth, 0), paint);
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
