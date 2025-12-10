import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF1A1F36), Color(0xFF2C3E50)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFF1A1F36).withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10))
                ]),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Daily Expenses",
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.7),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500)),
                          Row(
                            children: [
                              IconButton(
                                onPressed: () => setState(() => _selectedDate =
                                    _selectedDate
                                        .subtract(const Duration(days: 1))),
                                icon: const Icon(Icons.chevron_left,
                                    color: Colors.white70),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                  _isSameDay(_selectedDate, today)
                                      ? "Today"
                                      : "${_selectedDate.day}/${_selectedDate.month}",
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(width: 8),
                              IconButton(
                                onPressed: () => setState(() => _selectedDate =
                                    _selectedDate.add(const Duration(days: 1))),
                                icon: const Icon(Icons.chevron_right,
                                    color: Colors.white70),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                            ],
                          )
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text("₹${totalSpent.toStringAsFixed(2)}",
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(children: [
                        const Icon(Icons.verified_user,
                            color: Colors.greenAccent, size: 16),
                        const SizedBox(width: 4),
                        Text("Reimbursable",
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.5),
                                fontSize: 12))
                      ])
                    ],
                  ),
                ),
                if (chartValues.isNotEmpty) ...[
                  const SizedBox(width: 24),
                  Container(width: 1, height: 80, color: Colors.white10),
                  const SizedBox(width: 24),
                  SizedBox(
                    height: 80,
                    width: 80,
                    child: CustomPaint(
                      painter: DonutChartPainter(
                          values: chartValues, colors: chartColors),
                    ),
                  ),
                ]
              ],
            ),
          ),
          _buildQuickAddRow(context, state),
          Expanded(
            child: dailyExpenses.isEmpty
                ? Center(
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                        Icon(Icons.receipt_long_rounded,
                            size: 64, color: Colors.indigo.withOpacity(0.1)),
                        const SizedBox(height: 16),
                        Text("No expenses for this date",
                            style: TextStyle(
                                color: Colors.grey.shade500,
                                fontWeight: FontWeight.w500))
                      ]))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    itemCount: dailyExpenses.length,
                    itemBuilder: (context, index) {
                      final expense = dailyExpenses[index];
                      return Dismissible(
                        key: Key(expense.id),
                        onDismissed: (_) => state.deleteExpense(expense.id),
                        background: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                                color: Colors.red.shade100,
                                borderRadius: BorderRadius.circular(16)),
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            child: Icon(Icons.delete_outline,
                                color: Colors.red.shade700)),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.black.withOpacity(0.02),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4))
                              ]),
                          child: Row(
                            children: [
                              Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                      color:
                                          _getColorForCategory(expense.category)
                                              .withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12)),
                                  child: Icon(
                                      _getIconForCategory(expense.category),
                                      color: _getColorForCategory(
                                          expense.category))),
                              const SizedBox(width: 16),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text(expense.category,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: Color(0xFF1A1F36))),
                                    if (expense.notes.isNotEmpty)
                                      Text(expense.notes,
                                          style: const TextStyle(
                                              color: Colors.grey, fontSize: 12))
                                  ])),
                              Text("₹${expense.amount.toStringAsFixed(0)}",
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                      color: Color(0xFF1A1F36))),
                              PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert,
                                      color: Colors.grey),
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
                                                  size: 18, color: Colors.blue),
                                              SizedBox(width: 8),
                                              Text('Edit')
                                            ])),
                                        const PopupMenuItem<String>(
                                            value: 'delete',
                                            child: Row(children: [
                                              Icon(Icons.delete,
                                                  size: 18, color: Colors.red),
                                              SizedBox(width: 8),
                                              Text('Delete',
                                                  style: TextStyle(
                                                      color: Colors.red))
                                            ]))
                                      ]),
                            ],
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
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                InkWell(
                  onTap: () => _showAddExpenseDialog(context, state,
                      preSelectedCategory: cat),
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4))
                        ]),
                    child: Icon(_getIconForCategory(cat),
                        color: _getColorForCategory(cat)),
                  ),
                ),
                const SizedBox(height: 8),
                Text(cat,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1F36)))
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
