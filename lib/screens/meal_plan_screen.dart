import 'dart:ui';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../widgets/loading_overlay.dart';
import '../screens/meal_success_screen.dart';
import 'meal_detail_screen.dart';
import 'profile_screen.dart';
import '../viewmodels/meal_plan_viewmodel.dart';
import '../widgets/streak_popup.dart';
import '../constants/app_theme.dart';
import '../constants/colors.dart';

class XPProgressRingPainter extends CustomPainter {
  final double progress;
  final Color primaryColor;
  final Color secondaryColor;
  final Color backgroundColor;
  final double strokeWidth;
  final bool useGradientTransition;

  XPProgressRingPainter({
    required this.progress,
    required this.primaryColor,
    required this.secondaryColor,
    required this.backgroundColor,
    this.strokeWidth = 4.0,
    this.useGradientTransition = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius - strokeWidth / 2);

    // Background border with progress color but lower opacity
    final borderPaint = Paint()
      ..color = primaryColor.withOpacity(0.2) // Use primaryColor with opacity
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius - strokeWidth / 2, borderPaint);

    Shader shader;
    if (useGradientTransition) {
      shader = SweepGradient(
        colors: [primaryColor, secondaryColor],
        stops: [0.0, 1.0],
        startAngle: -pi / 2,
        endAngle: 3 * pi / 2,
        tileMode: TileMode.clamp,
      ).createShader(rect);
    } else {
      shader = SweepGradient(
        colors: [primaryColor, primaryColor.withOpacity(0.8)],
        startAngle: -pi / 2,
        endAngle: 3 * pi / 2,
        tileMode: TileMode.clamp,
      ).createShader(rect);
    }

    final progressPaint = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final adjustedProgress = progress >= 0.99 ? 0.99 : progress;

    canvas.drawArc(rect, -pi / 2, 2 * pi * adjustedProgress, false, progressPaint);

    // Add subtle glow at the end of progress
    if (adjustedProgress > 0.05) {
      final glowPaint = Paint()
        ..color = secondaryColor.withOpacity(0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 1.5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

      final glowAngle = 0.2;
      final glowStartAngle = -pi / 2 + 2 * pi * adjustedProgress - glowAngle;

      canvas.drawArc(rect, glowStartAngle, glowAngle, false, glowPaint);
    }
  }


  @override
  bool shouldRepaint(XPProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.useGradientTransition != useGradientTransition;
  }
}

class MealPlanScreen extends StatefulWidget {
  final MealPlanViewModel viewModel;

  const MealPlanScreen({
    super.key, 
    required this.viewModel,
  });

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  final ScrollController _dateScrollController = ScrollController();
  bool _todaysPlanExpanded = true;

  static const String _oatmealAsset = 'assets/oatmeal_fruits_nuts.png';
  static const String _avocadoChickenAsset = 'assets/avocado_chicken_bowl-removebg-preview.png';
  static const String _greekSaladAsset = 'assets/greek_mix_salad-removebg-preview.png';

  @override
  void initState() {
    super.initState();

    widget.viewModel.expandedMeals['Breakfast'] = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _scrollToSelectedDate();
    });
  }

  @override
  void dispose() {
    _dateScrollController.dispose();
    super.dispose();
  }

  bool get allMealsCompleted => widget.viewModel.allMealsCompleted;

  // Get user level from the user model
  int getUserLevel() {
    return widget.viewModel.currentUser?.level ?? 1;
  }

  // Calculate progress to next level based on XP (0-500 scale)
  double getLevelProgress() {
    final xp = widget.viewModel.currentUser?.xp ?? 0;
    // XP is on a scale of 0-500, so divide by 500 to get progress (0.0 to 1.0)
    return (xp / 500.0).clamp(0.0, 0.99);
  }

  // Get level title based on level
  String getLevelTitle(int level) {
    if (level <= 1) return "Beginner";
    if (level <= 3) return "Enthusiast";
    if (level <= 5) return "Dedicated";
    if (level <= 7) return "Expert";
    if (level <= 10) return "Master";
    if (level <= 15) return "Champion";
    if (level <= 20) return "Elite";
    if (level <= 25) return "Legend";
    return "Nutrition Guru";
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, child) {
        return LoadingOverlay(
          isLoading: widget.viewModel.isLoading,
          child: Scaffold(
            backgroundColor: const Color(0xFFF9FAFB),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 20),
                    _buildOverviewCard(),
                    const SizedBox(height: 16),
                    _buildTodaysPlanSection(),
                    const SizedBox(height: 20),
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 10),
                      child: Text(
                        "Today's meals of choice",
                        style: TextStyle(
                          color: Color(0xFF111418),
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _buildSmartMealPickCard(
                      title: 'Avocado Chicken Bowl',
                      metadata: '520 kcal • 38g protein • \$5.20',
                      assetPath: _avocadoChickenAsset,
                      cardColor: const Color(0xFFF3EFFF),
                    ),
                    const SizedBox(height: 12),
                    _buildSmartMealPickCard(
                      title: 'Greek Mix Salad',
                      metadata: '450 kcal • 28g protein • \$4.80',
                      assetPath: _greekSaladAsset,
                      cardColor: const Color(0xFFEFF6FF),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
    );
  }

  String _getTimeBasedGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  Widget _buildHeader() {
    final username = widget.viewModel.currentUser?.username ?? 'there';
    final userImage = widget.viewModel.currentUser?.image;
    final imageUrl = (userImage != null && userImage.isNotEmpty)
        ? userImage
        : 'https://randomuser.me/api/portraits/men/32.jpg';
    final greeting = _getTimeBasedGreeting();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting, $username',
                style: AppText.display(
                  size: 35,
                  weight: FontWeight.w400,
                  color: AppColors.textPrimary,
                  height: 1.1,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                "Here's your nutrition overview for today.",
                style: AppText.body(
                  size: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            );
          },
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFF3F4F6),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: ClipOval(
              child: Image.network(
                imageUrl,
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF9AA0A6),
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.person_outline,
                  color: Color(0xFF5F6470),
                  size: 26,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOverviewCard() {
    final vm = widget.viewModel;

    final totalCal = vm.totalCalories;
    final consumedCal = vm.consumedCalories;
    final remainingCal = (totalCal - consumedCal).clamp(0, totalCal);
    final calProgress = totalCal > 0 ? (consumedCal / totalCal).clamp(0.0, 1.0) : 0.0;

    final totalProt = vm.totalProtein;
    final consumedProt = vm.consumedProtein;
    final remainingProt = (totalProt - consumedProt).clamp(0.0, totalProt);
    final protProgress = totalProt > 0 ? (consumedProt / totalProt).clamp(0.0, 1.0) : 0.0;

    final todaysBudget = vm.totalPlannedBudget;

    final userLevel = vm.currentUser?.level ?? 1;
    final levelTitle = getLevelTitle(userLevel);
    final isPremium = vm.currentUser?.isPremium ?? false;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildStatColumn(
                    icon: Icons.local_fire_department_rounded,
                    label: 'Calories',
                    value: consumedCal.toString(),
                    suffix: ' / $totalCal',
                    progress: calProgress,
                    accent: const Color(0xFF3B82F6),
                    subtitle: '$remainingCal kcal left',
                  ),
                ),
                _buildStatDivider(),
                Expanded(
                  child: _buildStatColumn(
                    icon: Icons.fitness_center_rounded,
                    label: 'Protein',
                    value: consumedProt.toStringAsFixed(0),
                    suffix: ' / ${totalProt.toStringAsFixed(0)}g',
                    progress: protProgress,
                    accent: const Color(0xFF10B981),
                    subtitle: '${remainingProt.toStringAsFixed(0)}g left',
                  ),
                ),
                _buildStatDivider(),
                Expanded(
                  child: _buildStatColumn(
                    icon: Icons.account_balance_wallet_rounded,
                    label: 'Budget',
                    value: '\$${todaysBudget.toStringAsFixed(2)}',
                    suffix: '',
                    progress: null,
                    accent: const Color(0xFF8B5CF6),
                    subtitle: "today's meal cost",
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildBadgeChip(
                icon: Icons.star_rounded,
                label: levelTitle,
                color: const Color(0xFF3B82F6),
              ),
              const SizedBox(width: 8),
              _buildBadgeChip(
                icon: Icons.workspace_premium_rounded,
                label: isPremium ? 'Premium' : 'Free',
                color: const Color(0xFF10B981),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn({
    required IconData icon,
    required String label,
    required String value,
    required String suffix,
    required double? progress,
    required Color accent,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: accent, size: 16),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF5F6470),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: value,
                style: TextStyle(
                  color: accent,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (suffix.isNotEmpty)
                TextSpan(
                  text: suffix,
                  style: const TextStyle(
                    color: Color(0xFF9AA0A6),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (progress != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: const Color(0xFFF3F4F6),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          )
        else
          const SizedBox(height: 4),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(
            color: Color(0xFF9AA0A6),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildStatDivider() {
    return Container(
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      color: const Color(0xFFF3F4F6),
    );
  }

  Widget _buildBadgeChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodaysPlanSection() {
    final selected = widget.viewModel.selectedDate;
    final dayLabel = _shortWeekday(selected.weekday);
    final monthLabel = getMonthName(selected.month);
    final dateText = '$dayLabel, $monthLabel ${selected.day}';

    final mealItemsMap = widget.viewModel.mealItems;
    final mealCount = mealItemsMap.values.where((m) => m.isNotEmpty).length;

    return _ExpandableHomeSection(
      expanded: _todaysPlanExpanded,
      onToggle: () => setState(() => _todaysPlanExpanded = !_todaysPlanExpanded),
      showChevron: false,
      header: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () =>
                setState(() => _todaysPlanExpanded = !_todaysPlanExpanded),
            child: const Text(
              "Today's Plan",
              style: TextStyle(
                color: Color(0xFF111418),
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Spacer(),
          const Icon(
            Icons.calendar_today_rounded,
            size: 14,
            color: Color(0xFF3B82F6),
          ),
          const SizedBox(width: 6),
          Text(
            dateText,
            style: const TextStyle(
              color: Color(0xFF5F6470),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      collapsedSummary: mealCount > 0 ? '$mealCount meals planned' : null,
      content: ValueListenableBuilder(
        valueListenable: widget.viewModel.todayNotifier,
        builder: (BuildContext context, DateTime date, Widget? child) {
          return ValueListenableBuilder(
            valueListenable: widget.viewModel.isRefreshing,
            builder: (BuildContext context, isRefreshing, Widget? child) {
              if (isRefreshing &&
                  widget.viewModel.isSelectedDateToday(widget.viewModel.selectedDate)) {
                return Container(
                  height: 160,
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      CircularProgressIndicator(color: Color(0xFF3B82F6)),
                      SizedBox(height: 12),
                      Text(
                        'Refreshing your meals...',
                        style: TextStyle(color: Color(0xFF5F6470), fontSize: 13),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: [
                  _buildMealItem(
                    'Breakfast',
                    '170kcal',
                    'C: 29g    P: 20g    F: 17g    CU: 0',
                    Icons.wb_sunny_rounded,
                    accent: const Color(0xFF3B82F6),
                  ),
                  _buildMealItem(
                    'Lunch',
                    '750-890 kcals',
                    '',
                    Icons.rice_bowl_rounded,
                    accent: const Color(0xFF10B981),
                    isPlaceholder: true,
                  ),
                  _buildMealItem(
                    'Dinner',
                    '452-567 kcals',
                    '',
                    Icons.dinner_dining_rounded,
                    accent: const Color(0xFF8B5CF6),
                    isPlaceholder: true,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildSmartMealPickCard({
    required String title,
    required String metadata,
    required String assetPath,
    required Color cardColor,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        color: cardColor,
        child: SizedBox(
          height: 130,
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Color(0xFF111418),
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        metadata,
                        style: const TextStyle(
                          color: Color(0xFF5F6470),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Text(
                              'See Details',
                              style: TextStyle(
                                color: Color(0xFF111418),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: Color(0xFF111418),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 130,
                height: 130,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Image.asset(
                    assetPath,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Icon(
                        Icons.restaurant,
                        color: Color(0xFF9AA0A6),
                        size: 32,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _shortWeekday(int weekday) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[(weekday - 1) % 7];
  }

  void _shiftSelectedDate(int days) {
    final current = widget.viewModel.selectedDate;
    final next = DateTime(current.year, current.month, current.day + days);
    widget.viewModel.onDateSelected(next, context);
  }

  String _navLabelForOffset(int days) {
    if (days == -1) return 'Yesterday';
    if (days == 1) return 'Tomorrow';
    final selected = widget.viewModel.selectedDate;
    final target = DateTime(selected.year, selected.month, selected.day + days);
    return '${_shortWeekday(target.weekday)} ${target.day}';
  }

  Widget _buildPlanFooter() {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.viewModel.isRefreshing,
      builder: (context, isRefreshing, child) {
        final canRefresh = widget.viewModel
                .isSelectedDateToday(widget.viewModel.selectedDate) &&
            !widget.viewModel.isTodayLocked();
        return Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildPlanNavButton(
                icon: Icons.chevron_left_rounded,
                label: _navLabelForOffset(-1),
                onTap: () => _shiftSelectedDate(-1),
                iconLeading: true,
              ),
              TextButton.icon(
                onPressed: canRefresh && !isRefreshing
                    ? () => widget.viewModel.refreshMeals(context)
                    : null,
                icon: Icon(
                  Icons.refresh_rounded,
                  size: 16,
                  color: canRefresh
                      ? const Color(0xFF3B82F6)
                      : const Color(0xFFC9CDD3),
                ),
                label: Text(
                  'Refresh',
                  style: TextStyle(
                    color: canRefresh
                        ? const Color(0xFF3B82F6)
                        : const Color(0xFFC9CDD3),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              _buildPlanNavButton(
                icon: Icons.chevron_right_rounded,
                label: _navLabelForOffset(1),
                onTap: () => _shiftSelectedDate(1),
                iconLeading: false,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlanNavButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool iconLeading,
  }) {
    final iconWidget = Icon(icon, size: 18, color: const Color(0xFF5F6470));
    final labelWidget = Text(
      label,
      style: const TextStyle(
        color: Color(0xFF5F6470),
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
    );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: iconLeading
              ? [iconWidget, const SizedBox(width: 4), labelWidget]
              : [labelWidget, const SizedBox(width: 4), iconWidget],
        ),
      ),
    );
  }

  Widget _buildArrowButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: const Color(0xFF5F6470)),
      ),
    );
  }

  Widget _buildMealItem(
    String title,
    String calories,
    String macros,
    IconData icon, {
    bool isPlaceholder = false,
    Color accent = const Color(0xFF3B82F6),
  }) {
    if (!widget.viewModel.isSelectedDateToday(widget.viewModel.selectedDate)) {
      return Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFAFA),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF1F3F5)),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                color: Color(0xFFF3F4F6),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: const Color(0xFF9AA0A6), size: 16),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF5F6470),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Text(
                  'Plan not available',
                  style: TextStyle(
                    color: Color(0xFF9AA0A6),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final items = widget.viewModel.mealItems[title] ?? [];
    final isExpanded = widget.viewModel.expandedMeals[title] ?? false;
    final totalMealCalories = items.fold(0, (sum, item) => sum + item.calories);
    final totalMealCost = items.fold(0.0, (sum, item) => sum + item.cost);

    final totalMealPlannedCarbs =
        items.fold(0.0, (sum, item) => sum + item.carbs);
    final totalMealPlannedProtein =
        items.fold(0.0, (sum, item) => sum + item.protein);
    final totalMealPlannedFat = items.fold(0.0, (sum, item) => sum + item.fat);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF1F3F5)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => widget.viewModel.toggleExpanded(title),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: accent, size: 15),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFF111418),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (items.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    _buildMiniMacroChip(
                      'C ${totalMealPlannedCarbs.toStringAsFixed(0)}g',
                      const Color(0xFFEF4444),
                    ),
                    const SizedBox(width: 3),
                    _buildMiniMacroChip(
                      'P ${totalMealPlannedProtein.toStringAsFixed(0)}g',
                      const Color(0xFF10B981),
                    ),
                    const SizedBox(width: 3),
                    _buildMiniMacroChip(
                      'F ${totalMealPlannedFat.toStringAsFixed(0)}g',
                      const Color(0xFF8B5CF6),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    items.isEmpty
                        ? '—'
                        : '$totalMealCalories • \$${totalMealCost.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Color(0xFF5F6470),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: const Color(0xFF5F6470),
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded && items.isNotEmpty) ...[
            const Divider(height: 1, thickness: 1, color: Color(0xFFF3F4F6)),
            ...items.map((item) => _buildFoodItem(item, title)),
          ],
        ],
      ),
    );
  }

  Widget _buildFoodThumbnail(MealItem item, String mealType) {
    final localAsset = _resolveLocalAsset(item, mealType);
    if (localAsset != null) {
      return Image.asset(
        localAsset,
        fit: BoxFit.cover,
        width: 56,
        height: 56,
        errorBuilder: (context, error, stackTrace) => _networkThumbnail(item, mealType),
      );
    }
    return _networkThumbnail(item, mealType);
  }

  Widget _networkThumbnail(MealItem item, String mealType) {
    return Image.network(
      _resolveImageUrl(item, mealType),
      fit: BoxFit.cover,
      width: 56,
      height: 56,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF9AA0A6),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => const Icon(
        Icons.restaurant,
        color: Color(0xFF9AA0A6),
        size: 24,
      ),
    );
  }

  String? _resolveLocalAsset(MealItem item, String mealType) {
    final lower = item.name.toLowerCase();
    if (mealType.toLowerCase() == 'breakfast' || lower.contains('oatmeal')) {
      return _oatmealAsset;
    }
    return null;
  }

  String _resolveImageUrl(MealItem item, String mealType) {
    if (item.imageUrl != null && item.imageUrl!.isNotEmpty) {
      return item.imageUrl!;
    }
    switch (mealType.toLowerCase()) {
      case 'breakfast':
        return 'https://images.unsplash.com/photo-1517673400267-0251440c45dc?auto=format&fit=crop&w=400&q=80';
      case 'lunch':
        return 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=400&q=80';
      case 'dinner':
        return 'https://images.unsplash.com/photo-1467003909585-2f8a72700288?auto=format&fit=crop&w=400&q=80';
      default:
        return 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=400&q=80';
    }
  }

  Widget _buildFoodItem(MealItem item, String mealType) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MealDetailScreen(
              name: item.name,
              serving: item.serving,
              calories: item.calories,
              carbs: item.carbs,
              protein: item.protein,
              fat: item.fat,
              cost: item.cost,
              imageUrl: _resolveLocalAsset(item, mealType) ?? item.imageUrl ?? "",
              ingredients: item.ingredients,
              instructions: item.instructions,
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFEFF1F4)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: _buildFoodThumbnail(item, mealType),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        color: Color(0xFF111418),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.serving} • ${item.calories} kcal • \$${item.cost.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Color(0xFF5F6470),
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        _buildMacroChip(
                          'C ${item.carbs.toStringAsFixed(0)}g',
                          const Color(0xFFEF4444),
                        ),
                        _buildMacroChip(
                          'P ${item.protein.toStringAsFixed(0)}g',
                          const Color(0xFF10B981),
                        ),
                        _buildMacroChip(
                          'F ${item.fat.toStringAsFixed(0)}g',
                          const Color(0xFF8B5CF6),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () {
                  final bool newCompletionStatus = !item.isCompleted;
                  widget.viewModel
                      .toggleMealCompletion(item.id, newCompletionStatus, context, false);

                  if (newCompletionStatus) {
                    _navigateToSuccessScreen(mealType, itemName: item.name);
                  }
                },
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: item.isCompleted ? 1.0 : 0.0),
                  duration: const Duration(milliseconds: 300),
                  builder: (context, value, child) {
                    return Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Color.lerp(
                          const Color(0xFFF3F4F6),
                          const Color(0xFF3B82F6).withOpacity(0.15),
                          value,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        item.isCompleted
                            ? Icons.check_rounded
                            : Icons.check_rounded,
                        color: Color.lerp(
                          const Color(0xFFC9CDD3),
                          const Color(0xFF3B82F6),
                          value,
                        ),
                        size: 18,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMacroChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildMiniMacroChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  List<DateTime> generateWeekDates(DateTime currentDate) {
    final startDate = widget.viewModel.currentUser?.createdAt ?? DateTime.now();

    return List.generate(14, (index) {
      return startDate.add(Duration(days: index));
    });
  }

  String getMonthName(int month) {
    return [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ][month - 1];
  }

String _formatDate(DateTime date) {
    return '${date.year}-${date.month}-${date.day}';
  }

  // Show confirmation modal for completing an entire meal
  void _showCompleteMealConfirmation(String mealType, List<MealItem> items) {
    if (items.isEmpty) return;
    
    // Check if the meal is already completed using the viewmodel method
    if (widget.viewModel.isMealCompleted(mealType)) {
      return;
    }
    
    // If all items are already completed, ask if user wants to mark as incomplete
    final title = 'Complete Entire Meal?';
    final message = 'Do you want to mark all items in $mealType as completed?';
    final confirmText = 'Complete All';
    final confirmColor = const Color(0xFF3B82F6);
    
    // Add XP message if completing the meal
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFA),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFFF3F4F6),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: confirmColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.done_all,
                    color: confirmColor,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: const TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF5F6470),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: const Color(0xFF5F6470),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _completeMeal(mealType, items, true);
                      },
                      style: TextButton.styleFrom(
                        backgroundColor: confirmColor,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        confirmText,
                        style: const TextStyle(
                          color: const Color(0xFF111418),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Complete all items in a meal and show congratulations animation
  void _completeMeal(String mealType, List<MealItem> items, bool markAsCompleted) {
    // Check if all items are already in the desired completion state
    if (items.every((item) => item.isCompleted == markAsCompleted)) {
      return;
    }
    
    // First update all items
    for (var item in items) {
      widget.viewModel.toggleMealCompletion(item.id, markAsCompleted, context, false);
    }
    
    // If marking as completed, show success screen
    if (markAsCompleted) {
      _navigateToSuccessScreen(mealType);
    }
  }

  // Navigate to success screen with meal information
  void _navigateToSuccessScreen(String mealType, {String? itemName}) {
    // Calculate nutrition info for the completed meal or item
    final mealMacros = widget.viewModel.calculateMealMacros(mealType);
    final items = widget.viewModel.mealItems[mealType] ?? [];
    
    // Get total calories for the meal or specific item
    int calories = 0;
    double carbs = 0;
    double protein = 0;
    double fat = 0;
    String? imageUrl;
    
    if (itemName != null) {
      // Find the specific item
      final item = items.firstWhere((item) => item.name == itemName, orElse: () => items.first);
      calories = item.calories;
      carbs = item.carbs;
      protein = item.protein;
      fat = item.fat;
      imageUrl = item.imageUrl;
    } else {
      // Use the whole meal
      calories = items.fold(0, (sum, item) => sum + item.calories);
      carbs = mealMacros['carbs'] ?? 0;
      protein = mealMacros['protein'] ?? 0;
      fat = mealMacros['fat'] ?? 0;
      
      // Use the first item's image as a representative image if available
      if (items.isNotEmpty && items.first.imageUrl != null) {
        imageUrl = items.first.imageUrl;
      }
    }

    // Navigate to the success screen
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MealSuccessScreen(
          mealType: mealType,
          itemName: itemName,
          calories: calories,
          carbs: carbs,
          protein: protein,
          fat: fat,
          imageUrl: imageUrl,
        ),
      ),
    );
  }

  // Show streak popup
  void _showStreakPopup(int streak) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StreakPopup(
          streak: streak,
          onClose: () {
            Navigator.of(context).pop();
          },
        );
      },
    );
  }

  // Scroll to the selected date in the date list
  void _scrollToSelectedDate() {
    if (!_dateScrollController.hasClients) return;

    final selectedDate = widget.viewModel.selectedDate;
    final selectedIndex = widget.viewModel.weekDates.indexWhere(
      (date) =>
          widget.viewModel.formatDate(date) ==
          widget.viewModel.formatDate(selectedDate),
    );

    if (selectedIndex >= 0) {
      final itemWidth = 64.0;
      final screenWidth = MediaQuery.of(context).size.width;
      final targetPosition =
          (selectedIndex * itemWidth) - (screenWidth / 2) + (itemWidth / 2);

      _dateScrollController.animateTo(
        targetPosition > 0 ? targetPosition : 0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }
}

class _ExpandableHomeSection extends StatelessWidget {
  final Widget header;
  final Widget content;
  final bool expanded;
  final VoidCallback onToggle;
  final String? collapsedSummary;
  final bool showChevron;

  const _ExpandableHomeSection({
    required this.header,
    required this.content,
    required this.expanded,
    required this.onToggle,
    this.collapsedSummary,
    this.showChevron = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: showChevron ? onToggle : null,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: header),
                  if (showChevron) ...[
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Color(0xFF5F6470),
                        size: 22,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (!expanded && collapsedSummary != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Text(
                collapsedSummary!,
                style: const TextStyle(
                  color: Color(0xFF9AA0A6),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: content,
            ),
        ],
      ),
    );
  }
}
