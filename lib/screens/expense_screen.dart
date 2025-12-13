import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:ui';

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

  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();
    final today = DateTime.now();
    final dailyExpenses =
        state.expenses.where((e) => _isSameDay(e.date, _selectedDate)).toList();
    double totalSpent = dailyExpenses.fold(0, (sum, item) => sum + item.amount);

    Map<String, double> categoryTotals = {};
    for (var e in dailyExpenses) {
      categoryTotals[e.category] = (categoryTotals[e.category] ?? 0) + e.amount;
    }
    List<double> chartValues = categoryTotals.values.toList();
    List<Color> chartColors =
        categoryTotals.keys.map((c) => _getColorForCategory(c)).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          StaggeredItem(
            index: 0,
            child: Container(
              width: double.infinity,
              height: 180, // Increased to fix overflow
              margin: const EdgeInsets.fromLTRB(24, 10, 24, 8),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.blue.withOpacity(0.1),
                        blurRadius: 30,
                        offset: const Offset(0, 10))
                  ]),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.65),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.8))),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: Colors.white.withOpacity(0.6))),
                              child: Row(
                                children: [
                                  Icon(Icons.calendar_today_rounded,
                                      color: const Color(0xFF5B58EB), size: 12),
                                  const SizedBox(width: 6),
                                  Text(
                                    DateFormat('MMM d').format(_selectedDate),
                                    style: const TextStyle(
                                        color: Color(0xFF1A1F36),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                            Builder(builder: (context) {
                              final now = DateTime.now();
                              final isToday = _selectedDate.year == now.year &&
                                  _selectedDate.month == now.month &&
                                  _selectedDate.day == now.day;
                              return Row(
                                children: [
                                  IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () => setState(() =>
                                        _selectedDate = _selectedDate
                                            .subtract(const Duration(days: 1))),
                                    icon: const Icon(Icons.chevron_left_rounded,
                                        color: Color(0xFF1A1F36), size: 24),
                                  ),
                                  const SizedBox(width: 16),
                                  IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: isToday
                                        ? null
                                        : () => setState(() => _selectedDate =
                                            _selectedDate
                                                .add(const Duration(days: 1))),
                                    icon: Icon(Icons.chevron_right_rounded,
                                        color: isToday
                                            ? Colors.grey.withOpacity(0.3)
                                            : const Color(0xFF1A1F36),
                                        size: 24),
                                  ),
                                ],
                              );
                            })
                          ],
                        ),
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text("Total Spent",
                                        style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 1)),
                                    TweenAnimationBuilder<double>(
                                      tween: Tween<double>(
                                          begin: 0, end: totalSpent),
                                      duration:
                                          const Duration(milliseconds: 1000),
                                      curve: Curves.easeOutQuart,
                                      builder: (context, val, child) => Text(
                                        "₹${val.toStringAsFixed(0)}",
                                        style: const TextStyle(
                                            color: Color(0xFF1A1F36),
                                            fontSize: 32,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -1),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        if (totalSpent > 0)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(
                                                color: const Color(0xFF10B981)
                                                    .withOpacity(0.1),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                border: Border.all(
                                                    color:
                                                        const Color(0xFF10B981)
                                                            .withOpacity(0.2))),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                    Icons.check_circle_rounded,
                                                    color: Color(0xFF10B981),
                                                    size: 14),
                                                const SizedBox(width: 4),
                                                Text(
                                                    "${dailyExpenses.length} Items",
                                                    style: const TextStyle(
                                                        color:
                                                            Color(0xFF10B981),
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 11))
                                              ],
                                            ),
                                          )
                                      ],
                                    )
                                  ],
                                ),
                              ),
                              if (totalSpent > 0)
                                Expanded(
                                  flex: 2,
                                  child: Center(
                                    child: SizedBox(
                                      width: 100,
                                      height: 100,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          CustomPaint(
                                            size: const Size(100, 100),
                                            painter: DonutChartPainter(
                                                values: chartValues,
                                                colors: chartColors,
                                                width: 16),
                                          ),
                                          Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                  "${(chartValues.first / totalSpent * 100).toInt()}%",
                                                  style: TextStyle(
                                                      color: chartColors.first,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 13))
                                            ],
                                          )
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                            ],
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          StaggeredItem(index: 1, child: _buildQuickAddRow(context, state)),
          Expanded(
            child: dailyExpenses.isEmpty
                ? Center(
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.05),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.receipt_long_rounded,
                              size: 64, color: Colors.blue.withOpacity(0.2)),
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
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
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
                                  color: Colors.red.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20)),
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 24),
                              child: const Icon(Icons.delete_outline,
                                  color: Colors.red)),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 16),
                                decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.6),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                        color: Colors.white.withOpacity(0.4)),
                                    boxShadow: [
                                      BoxShadow(
                                          color: Colors.blue.withOpacity(0.05),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4))
                                    ]),
                                child: Row(
                                  children: [
                                    Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                            color: _getColorForCategory(
                                                    expense.category)
                                                .withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(8)),
                                        child: Icon(
                                            _getIconForCategory(
                                                expense.category),
                                            size: 20,
                                            color: _getColorForCategory(
                                                expense.category))),
                                    const SizedBox(width: 12),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          Text(expense.category,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: Color(0xFF1A1F36))),
                                          if (expense.notes.isNotEmpty)
                                            Text(expense.notes,
                                                style: const TextStyle(
                                                    color: Colors.grey,
                                                    fontSize: 11))
                                        ])),
                                    Text(
                                        "₹${expense.amount.toStringAsFixed(0)}",
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: Color(0xFF1A1F36))),
                                    PopupMenuButton<String>(
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(Icons.more_vert,
                                            size: 20, color: Colors.grey),
                                        onSelected: (value) {
                                          if (value == 'edit')
                                            _showEditExpenseDialog(
                                                context, state, expense);
                                          if (value == 'delete')
                                            state.deleteExpense(expense.id);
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
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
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

  Widget _buildQuickAddRow(BuildContext context, AppState state) {
    final categories = ['Auto', 'Cab', 'Food', 'Fuel', 'Hotel', 'Print'];
    return SizedBox(
      height: 100,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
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
                        color: Colors.white.withOpacity(0.7),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: color.withOpacity(0.3), width: 1.5),
                        boxShadow: [
                          BoxShadow(
                              color: color.withOpacity(0.15),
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
                  title: Text("Add $category Expense"),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (preSelectedCategory == null)
                        DropdownButtonFormField<String>(
                            value: category,
                            items: categories
                                .map((c) =>
                                    DropdownMenuItem(value: c, child: Text(c)))
                                .toList(),
                            onChanged: (v) => setSt(() => category = v!),
                            decoration:
                                const InputDecoration(labelText: "Category")),
                      TextField(
                          controller: amountCtrl,
                          decoration:
                              const InputDecoration(labelText: "Amount (₹)"),
                          keyboardType: TextInputType.number,
                          autofocus: true),
                      TextField(
                          controller: noteCtrl,
                          decoration: const InputDecoration(
                              labelText: "Notes (Optional)")),
                    ],
                  ),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text("Cancel")),
                    ElevatedButton(
                        onPressed: () {
                          final amt = double.tryParse(amountCtrl.text);
                          if (amt != null) {
                            state.addExpense(
                                category, amt, noteCtrl.text, _selectedDate);
                            Navigator.pop(ctx);
                          }
                        },
                        child: const Text("Add"))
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
                  title: const Text("Edit Expense"),
                  content: Column(mainAxisSize: MainAxisSize.min, children: [
                    DropdownButtonFormField<String>(
                        value: category,
                        items: categories
                            .map((c) =>
                                DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) => setSt(() => category = v!),
                        decoration:
                            const InputDecoration(labelText: "Category")),
                    TextField(
                        controller: amountCtrl,
                        decoration:
                            const InputDecoration(labelText: "Amount (₹)"),
                        keyboardType: TextInputType.number),
                    TextField(
                        controller: noteCtrl,
                        decoration: const InputDecoration(
                            labelText: "Notes (Optional)")),
                  ]),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text("Cancel")),
                    ElevatedButton(
                        onPressed: () {
                          final amt = double.tryParse(amountCtrl.text);
                          if (amt != null) {
                            state.editExpense(expense.id, category, amt,
                                noteCtrl.text, expense.date);
                            Navigator.pop(ctx);
                          }
                        },
                        child: const Text("Save"))
                  ],
                )));
  }
}
