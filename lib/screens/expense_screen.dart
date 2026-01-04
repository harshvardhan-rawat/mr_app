import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../models/data_models.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key});

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  DateTime _selectedDate = DateTime.now();

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        _isPlaying = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();
    final dailyExpenses =
        state.expenses.where((e) => _isSameDay(e.date, _selectedDate)).toList();
    double totalSpent =
        dailyExpenses.fold(0.0, (sum, item) => sum + item.amount);

    Map<String, double> categoryTotals = {};
    for (var e in dailyExpenses) {
      categoryTotals[e.category] = (categoryTotals[e.category] ?? 0) + e.amount;
    }

    // --- LOGIC FOR WEEKLY TREND (Last 7 days) ---
    List<double> weeklyValues = [];
    List<Color> weeklyColors = [];
    List<String> weeklyLabels = [];
    double maxWeeklyValue = 0.0;
    double weeklyTotal = 0.0;

    for (int i = 6; i >= 0; i--) {
      final date = _selectedDate.subtract(Duration(days: i));
      final dayExpenses =
          state.expenses.where((e) => _isSameDay(e.date, date)).toList();
      final dayTotal = dayExpenses.fold(0.0, (sum, item) => sum + item.amount);
      if (dayTotal > maxWeeklyValue) maxWeeklyValue = dayTotal;
      weeklyTotal += dayTotal;

      weeklyValues.add(dayTotal);
      weeklyLabels.add(DateFormat('E').format(date)); // Mon, Tue...

      weeklyColors.add(Color.lerp(
          const Color(0xFF6C63FF), const Color(0xFF00E5FF), (7 - i) / 7)!);
    }
    if (maxWeeklyValue == 0) maxWeeklyValue = 1.0; // Prevent div by zero

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.transparent,
      body: LayoutBuilder(builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 1000;
        final margin = isCompact ? 20.0 : 32.0;
        return Column(
          children: [
            StaggeredItem(
              index: 0,
              child: Container(
                height: 160,
                margin: EdgeInsets.fromLTRB(margin, 5, margin, 4),
                child: Row(
                  children: [
                    // --- LEFT CARD ---
                    Expanded(
                      flex: 6,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF6C63FF), Color(0xFF4834D4)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF4834D4)
                                  .withValues(alpha: 0.3),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                                top: -40,
                                right: -30,
                                child: Container(
                                    width: 150,
                                    height: 150,
                                    decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.05),
                                        shape: BoxShape.circle))),
                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  // Date Control
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.15),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                              color: Colors.white
                                                  .withValues(alpha: 0.1)),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                                Icons.calendar_today_rounded,
                                                size: 12,
                                                color: Colors.white),
                                            const SizedBox(width: 8),
                                            Text(
                                              DateFormat('MMM d')
                                                  .format(_selectedDate),
                                              style: GoogleFonts.inter(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          IconButton(
                                            onPressed: () => setState(() =>
                                                _selectedDate = _selectedDate
                                                    .subtract(const Duration(
                                                        days: 1))),
                                            icon: const Icon(
                                                Icons.chevron_left_rounded,
                                                size: 20,
                                                color: Colors.white),
                                            style: IconButton.styleFrom(
                                                backgroundColor: Colors.white
                                                    .withValues(alpha: 0.1),
                                                padding: EdgeInsets.zero,
                                                tapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                                minimumSize:
                                                    const Size(28, 28)),
                                          ),
                                          const SizedBox(width: 8),
                                          Builder(builder: (c) {
                                            final now = DateTime.now();
                                            final isToday = _selectedDate
                                                        .year ==
                                                    now.year &&
                                                _selectedDate.month ==
                                                    now.month &&
                                                _selectedDate.day == now.day;
                                            return IconButton(
                                              onPressed: isToday
                                                  ? null
                                                  : () => setState(() =>
                                                      _selectedDate =
                                                          _selectedDate.add(
                                                              const Duration(
                                                                  days: 1))),
                                              icon: Icon(
                                                  Icons.chevron_right_rounded,
                                                  size: 20,
                                                  color: isToday
                                                      ? Colors.white.withValues(
                                                          alpha: 0.3)
                                                      : Colors.white),
                                              style: IconButton.styleFrom(
                                                  backgroundColor: Colors.white
                                                      .withValues(
                                                          alpha: isToday
                                                              ? 0.05
                                                              : 0.1),
                                                  padding: EdgeInsets.zero,
                                                  tapTargetSize:
                                                      MaterialTapTargetSize
                                                          .shrinkWrap,
                                                  minimumSize:
                                                      const Size(28, 28)),
                                            );
                                          }),
                                        ],
                                      )
                                    ],
                                  ),
                                  // Amount
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text("Total Spent",
                                          style: GoogleFonts.inter(
                                              color: Colors.white
                                                  .withValues(alpha: 0.8),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 0.5)),
                                      TweenAnimationBuilder<double>(
                                        tween: Tween<double>(
                                            begin: 0, end: totalSpent),
                                        duration:
                                            const Duration(milliseconds: 1200),
                                        curve: Curves.easeOutExpo,
                                        builder: (context, val, child) => Text(
                                          "₹${val.toStringAsFixed(0)}",
                                          style: GoogleFonts.outfit(
                                              color: Colors.white,
                                              fontSize:
                                                  30, // Reduced from 36 to prevent overflow
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: -1.0),
                                        ),
                                      ),
                                      const SizedBox(
                                          height:
                                              2), // Reduced vertical spacing
                                      if (dailyExpenses.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withValues(alpha: 0.2),
                                              borderRadius:
                                                  BorderRadius.circular(8)),
                                          child: Text(
                                              "${dailyExpenses.length} Transactions",
                                              style: GoogleFonts.inter(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.9),
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w500)),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // --- RIGHT CARD ---
                    Expanded(
                      flex: 4,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          // color: const Color(0xFF1A1F36), // Was dark
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF6C63FF), Color(0xFF4834D4)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF4834D4)
                                  .withValues(alpha: 0.3),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Weekly Trend",
                                  style: GoogleFonts.inter(
                                      color:
                                          Colors.white.withValues(alpha: 0.7),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 12),

                              Expanded(
                                child: BarChart(
                                  BarChartData(
                                    alignment: BarChartAlignment.spaceBetween,
                                    maxY:
                                        (maxWeeklyValue * 1.35).ceilToDouble(),
                                    barTouchData: BarTouchData(
                                      enabled: true,
                                      touchTooltipData: BarTouchTooltipData(
                                        getTooltipColor: (_) =>
                                            Colors.blueGrey.shade900,
                                        getTooltipItem:
                                            (group, groupIndex, rod, rodIndex) {
                                          return BarTooltipItem(
                                            "₹${rod.toY.toInt()}",
                                            const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    titlesData: FlTitlesData(
                                      show: true,
                                      topTitles: const AxisTitles(
                                          sideTitles:
                                              SideTitles(showTitles: false)),
                                      rightTitles: const AxisTitles(
                                          sideTitles:
                                              SideTitles(showTitles: false)),
                                      leftTitles: const AxisTitles(
                                          sideTitles:
                                              SideTitles(showTitles: false)),
                                      bottomTitles: AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: true,
                                          reservedSize: 20,
                                          getTitlesWidget: (value, meta) {
                                            if (value < 0 ||
                                                value >= weeklyLabels.length) {
                                              return const SizedBox();
                                            }
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                  top: 4.0),
                                              child: Text(
                                                weeklyLabels[value.toInt()][0],
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.6),
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                    gridData: FlGridData(
                                      show: true,
                                      drawVerticalLine: false,
                                      horizontalInterval: maxWeeklyValue / 4 > 0
                                          ? maxWeeklyValue / 4
                                          : 1,
                                      getDrawingHorizontalLine: (value) =>
                                          FlLine(
                                        color: Colors.white
                                            .withValues(alpha: 0.05),
                                        strokeWidth: 1,
                                      ),
                                    ),
                                    borderData: FlBorderData(show: false),
                                    barGroups: List.generate(7, (i) {
                                      return BarChartGroupData(
                                        x: i,
                                        barRods: [
                                          BarChartRodData(
                                            toY: _isPlaying
                                                ? weeklyValues[i]
                                                : 0,
                                            gradient: const LinearGradient(
                                              colors: [
                                                Colors.white,
                                                Color(0xFF00E5FF)
                                              ],
                                              begin: Alignment.bottomCenter,
                                              end: Alignment.topCenter,
                                            ),
                                            width: 18,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                            backDrawRodData:
                                                BackgroundBarChartRodData(
                                              show: true,
                                              toY: maxWeeklyValue * 1.35,
                                              color: Colors.white
                                                  .withValues(alpha: 0.05),
                                            ),
                                          ),
                                        ],
                                      );
                                    }),
                                  ),
                                  swapAnimationDuration:
                                      const Duration(milliseconds: 800),
                                  swapAnimationCurve: Curves.easeOutCubic,
                                ),
                              ),
                              const SizedBox(
                                  height:
                                      4), // Pushes "Total" text to the very bottom
                              Text("Total: ₹${weeklyTotal.toInt()}",
                                  style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            StaggeredItem(
                index: 1, child: _buildQuickAddRow(context, state, margin)),
            Expanded(
              child: dailyExpenses.isEmpty
                  ? Center(
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.blue.withValues(alpha: 0.05),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.receipt_long_rounded,
                                size: 64,
                                color: Colors.blue.withValues(alpha: 0.2)),
                          ),
                          const SizedBox(height: 16),
                          Text("No expenses here",
                              style: TextStyle(
                                  color: Colors.blueGrey[300],
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500)),
                          const SizedBox(height: 4),
                          Text("Enjoy your savings!",
                              style: TextStyle(
                                  color: Colors.blueGrey[200], fontSize: 12))
                        ]))
                  : ListView.builder(
                      padding: EdgeInsets.fromLTRB(margin, 8, margin, 80),
                      itemCount: dailyExpenses.length,
                      itemBuilder: (context, index) {
                        final expense = dailyExpenses[index];
                        return StaggeredItem(
                          index: index + 2,
                          child: Dismissible(
                            key: Key(expense.id),
                            onDismissed: (_) => state.deleteExpense(expense.id),
                            background: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                    color: Colors.red.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(16)),
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 24),
                                child: const Icon(Icons.delete_outline,
                                    color: Colors.red)),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                  color: Colors.white.withValues(
                                      alpha:
                                          0.95), // High opacity for visibility
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.04),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2))
                                  ]),
                              child: Row(
                                children: [
                                  Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                          color: _getColorForCategory(
                                                  expense.category)
                                              .withValues(alpha: 0.1),
                                          shape: BoxShape.circle),
                                      child: Icon(
                                          _getIconForCategory(expense.category),
                                          size: 20,
                                          color: _getColorForCategory(
                                              expense.category))),
                                  const SizedBox(width: 14),
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        Text(expense.category,
                                            style: GoogleFonts.inter(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 15,
                                                color:
                                                    const Color(0xFF1A1F36))),
                                        if (expense.notes.isNotEmpty)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(top: 2),
                                            child: Text(expense.notes,
                                                style: GoogleFonts.inter(
                                                    color: Colors.grey.shade600,
                                                    fontSize: 12)),
                                          )
                                      ])),
                                  Text("₹${expense.amount.toStringAsFixed(0)}",
                                      style: GoogleFonts.outfit(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 18,
                                          color: const Color(0xFF1A1F36))),
                                  PopupMenuButton<String>(
                                      padding: EdgeInsets.zero,
                                      icon: const Icon(Icons.more_vert,
                                          size: 18, color: Colors.grey),
                                      onSelected: (value) {
                                        if (value == 'edit') {
                                          _showEditExpenseDialog(
                                              context, state, expense);
                                        }
                                        if (value == 'delete') {
                                          state.deleteExpense(expense.id);
                                        }
                                      },
                                      itemBuilder: (BuildContext context) =>
                                          <PopupMenuEntry<String>>[
                                            const PopupMenuItem<String>(
                                                value: 'edit',
                                                child: Row(children: [
                                                  Icon(Icons.edit,
                                                      size: 16,
                                                      color: Colors.blue),
                                                  SizedBox(width: 8),
                                                  Text('Edit',
                                                      style: TextStyle(
                                                          fontSize: 13))
                                                ])),
                                            const PopupMenuItem<String>(
                                                value: 'delete',
                                                child: Row(children: [
                                                  Icon(Icons.delete,
                                                      size: 16,
                                                      color: Colors.red),
                                                  SizedBox(width: 8),
                                                  Text('Delete',
                                                      style: TextStyle(
                                                          color: Colors.red,
                                                          fontSize: 13))
                                                ]))
                                          ]),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      }),
    );
  }

  Color _getColorForCategory(String cat) {
    switch (cat) {
      case 'Auto':
        return Colors.amber;
      case 'Cab':
        return Colors.orange;
      case 'Fuel':
        return Colors.redAccent;
      case 'Food':
        return Colors.green;
      case 'Hotel':
        return Colors.purple;
      case 'Print':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  IconData _getIconForCategory(String cat) {
    switch (cat) {
      case 'Auto':
        return Icons.electric_rickshaw;
      case 'Cab':
        return Icons.local_taxi;
      case 'Fuel':
        return Icons.local_gas_station;
      case 'Food':
        return Icons.restaurant;
      case 'Hotel':
        return Icons.hotel;
      case 'Print':
        return Icons.print;
      default:
        return Icons.attach_money;
    }
  }

  Widget _buildQuickAddRow(
      BuildContext context, AppState state, double margin) {
    final categories = ['Auto', 'Cab', 'Food', 'Fuel', 'Hotel', 'Print'];
    return SizedBox(
      height: 84,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: margin),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final color = _getColorForCategory(cat);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                InkWell(
                  onTap: () => _showAddExpenseDialog(context, state,
                      preSelectedCategory: cat),
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.7),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: color.withValues(alpha: 0.3), width: 1.5),
                        boxShadow: [
                          BoxShadow(
                              color: color.withValues(alpha: 0.15),
                              blurRadius: 10,
                              offset: const Offset(0, 4))
                        ]),
                    child:
                        Icon(_getIconForCategory(cat), color: color, size: 22),
                  ),
                ),
                const SizedBox(height: 8),
                Text(cat,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700))
              ],
            ),
          );
        },
      ),
    );
  }

  void _showAddExpenseDialog(BuildContext context, AppState state,
      {String? preSelectedCategory}) {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String category = preSelectedCategory ?? 'Auto';
    final categories = [
      'Auto',
      'Cab',
      'Fuel',
      'Food',
      'Hotel',
      'Print',
      'Other'
    ];

    showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (context, setSt) => AlertDialog(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  actionsPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  title: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.1),
                            shape: BoxShape.circle),
                        child: const Icon(Icons.add_rounded,
                            color: Colors.blue, size: 18),
                      ),
                      const SizedBox(width: 8),
                      Text(
                          preSelectedCategory != null
                              ? "Add $category"
                              : "Add Expense",
                          style: GoogleFonts.outfit(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 8),
                        if (preSelectedCategory == null)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                    value: category,
                                    isExpanded: true,
                                    items: categories
                                        .map((c) => DropdownMenuItem(
                                            value: c,
                                            child: Text(c,
                                                style: GoogleFonts.inter(
                                                    fontSize: 13))))
                                        .toList(),
                                    onChanged: (v) =>
                                        setSt(() => category = v!),
                                    decoration: InputDecoration(
                                        labelText: "Category",
                                        isDense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 8),
                                        filled: true,
                                        fillColor: Colors.grey.shade100,
                                        border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            borderSide: BorderSide.none))),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                    controller: amountCtrl,
                                    style: const TextStyle(fontSize: 13),
                                    decoration: InputDecoration(
                                        labelText: "Amount",
                                        isDense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 8),
                                        filled: true,
                                        fillColor: Colors.grey.shade100,
                                        border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            borderSide: BorderSide.none)),
                                    keyboardType: TextInputType.number,
                                    autofocus: true),
                              ),
                            ],
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                    controller: amountCtrl,
                                    style: const TextStyle(fontSize: 13),
                                    decoration: InputDecoration(
                                        labelText: "Amount",
                                        isDense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 8),
                                        filled: true,
                                        fillColor: Colors.grey.shade100,
                                        border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            borderSide: BorderSide.none)),
                                    keyboardType: TextInputType.number,
                                    autofocus: true),
                              ),
                            ],
                          ),
                        const SizedBox(height: 8),
                        TextField(
                            controller: noteCtrl,
                            style: const TextStyle(fontSize: 13),
                            decoration: InputDecoration(
                                labelText: "Note",
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                filled: true,
                                fillColor: Colors.grey.shade100,
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide.none))),
                      ],
                    ),
                  ),
                  actions: [
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 0),
                                  visualDensity: VisualDensity.compact,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                  side:
                                      BorderSide(color: Colors.grey.shade300)),
                              child: Text("Cancel",
                                  style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: Colors.grey.shade700))),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                              onPressed: () {
                                final amt = double.tryParse(amountCtrl.text);
                                if (amt != null) {
                                  state.addExpense(category, amt, noteCtrl.text,
                                      _selectedDate);
                                  Navigator.pop(ctx);
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 0),
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: const Color(0xFF6C63FF),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                  elevation: 0),
                              child: Text("Add",
                                  style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600))),
                        ),
                      ],
                    )
                  ],
                )));
  }

  void _showEditExpenseDialog(
      BuildContext context, AppState state, ExpenseItem expense) {
    final amountCtrl =
        TextEditingController(text: expense.amount.toStringAsFixed(0));
    final noteCtrl = TextEditingController(text: expense.notes);
    String category = expense.category;
    final categories = [
      'Auto',
      'Cab',
      'Fuel',
      'Food',
      'Hotel',
      'Print',
      'Other'
    ];
    if (!categories.contains(category)) category = 'Other';

    showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (context, setSt) => AlertDialog(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  actionsPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  title: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.1),
                            shape: BoxShape.circle),
                        child: const Icon(Icons.edit_rounded,
                            color: Colors.orange, size: 18),
                      ),
                      const SizedBox(width: 8),
                      Text("Edit",
                          style: GoogleFonts.outfit(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  content: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                                value: category,
                                isExpanded: true,
                                items: categories
                                    .map((c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(c,
                                            style: GoogleFonts.inter(
                                                fontSize: 13))))
                                    .toList(),
                                onChanged: (v) => setSt(() => category = v!),
                                decoration: InputDecoration(
                                    labelText: "Category",
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    filled: true,
                                    fillColor: Colors.grey.shade100,
                                    border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        borderSide: BorderSide.none))),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                                controller: amountCtrl,
                                style: const TextStyle(fontSize: 13),
                                decoration: InputDecoration(
                                    labelText: "Amount",
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    filled: true,
                                    fillColor: Colors.grey.shade100,
                                    border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        borderSide: BorderSide.none)),
                                keyboardType: TextInputType.number),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                          controller: noteCtrl,
                          style: const TextStyle(fontSize: 13),
                          decoration: InputDecoration(
                              labelText: "Note",
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              filled: true,
                              fillColor: Colors.grey.shade100,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide.none))),
                    ]),
                  ),
                  actions: [
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 0),
                                  visualDensity: VisualDensity.compact,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                  side:
                                      BorderSide(color: Colors.grey.shade300)),
                              child: Text("Cancel",
                                  style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: Colors.grey.shade700))),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                              onPressed: () {
                                final amt = double.tryParse(amountCtrl.text);
                                if (amt != null) {
                                  state.editExpense(expense.id, category, amt,
                                      noteCtrl.text, expense.date);
                                  Navigator.pop(ctx);
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 0),
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: const Color(0xFF6C63FF),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                  elevation: 0),
                              child: Text("Save",
                                  style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600))),
                        ),
                      ],
                    )
                  ],
                )));
  }
}
