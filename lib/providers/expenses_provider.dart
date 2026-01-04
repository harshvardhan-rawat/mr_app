import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/data_models.dart';

/// Provider for Expenses management.
/// Handles CRUD operations for expense items.
class ExpensesProvider extends ChangeNotifier {
  List<ExpenseItem> _expenses = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Getters
  List<ExpenseItem> get expenses => _expenses;
  bool get isLoading => _isLoading;
  bool get hasError => _errorMessage != null;
  String? get errorMessage => _errorMessage;

  // Computed getters
  int get totalExpenses => _expenses.length;
  double get totalAmount => _expenses.fold(0.0, (sum, e) => sum + e.amount);

  /// Get expenses by category
  List<ExpenseItem> getExpensesByCategory(String category) {
    return _expenses.where((e) => e.category == category).toList();
  }

  /// Get total amount by category
  Map<String, double> get amountByCategory {
    final Map<String, double> result = {};
    for (var expense in _expenses) {
      result[expense.category] =
          (result[expense.category] ?? 0) + expense.amount;
    }
    return result;
  }

  /// Get all unique categories
  List<String> get categories {
    return _expenses.map((e) => e.category).toSet().toList();
  }

  /// Get expenses for a date range
  List<ExpenseItem> getExpensesInRange(DateTime start, DateTime end) {
    return _expenses
        .where((e) => e.date.isAfter(start) && e.date.isBefore(end))
        .toList();
  }

  /// Get this month's expenses
  List<ExpenseItem> get thisMonthExpenses {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 1);
    return getExpensesInRange(startOfMonth, endOfMonth);
  }

  /// Get this month's total
  double get thisMonthTotal {
    return thisMonthExpenses.fold(0.0, (sum, e) => sum + e.amount);
  }

  ExpensesProvider() {
    _loadData();
  }

  /// Load expenses from SharedPreferences
  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? encodedExp = prefs.getString('mr_app_expenses');

      if (encodedExp != null) {
        _expenses = (jsonDecode(encodedExp) as List)
            .map((json) => ExpenseItem.fromJson(json))
            .toList();
        _expenses.sort((a, b) => b.date.compareTo(a.date));
      } else {
        // Default demo data
        _expenses = _getDefaultExpenses();
      }
    } catch (e) {
      debugPrint('ExpensesProvider._loadData error: $e');
      _errorMessage = 'Failed to load expenses: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get default expenses for first-time users
  List<ExpenseItem> _getDefaultExpenses() {
    return [
      ExpenseItem(
          id: 'e1',
          category: 'Travel',
          amount: 450,
          date: DateTime.now(),
          notes: 'Cab to Apollo Hospital'),
      ExpenseItem(
          id: 'e2',
          category: 'Food',
          amount: 200,
          date: DateTime.now().subtract(const Duration(days: 1)),
          notes: 'Lunch with Dr. Gupta'),
    ];
  }

  /// Save expenses to SharedPreferences
  Future<void> _saveData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('mr_app_expenses',
          jsonEncode(_expenses.map((e) => e.toJson()).toList()));
    } catch (e) {
      _errorMessage = 'Failed to save expenses: $e';
      notifyListeners();
    }
  }

  /// Add a new expense
  void addExpense(String category, double amount, String notes, DateTime date) {
    _expenses.add(ExpenseItem(
        id: DateTime.now().toString(),
        category: category,
        amount: amount,
        date: date,
        notes: notes));
    _expenses.sort((a, b) => b.date.compareTo(a.date));
    _saveData();
    notifyListeners();
  }

  /// Edit an expense
  void editExpense(
      String id, String category, double amount, String notes, DateTime date) {
    int index = _expenses.indexWhere((e) => e.id == id);
    if (index != -1) {
      _expenses[index] = ExpenseItem(
          id: id, category: category, amount: amount, date: date, notes: notes);
      _saveData();
      notifyListeners();
    }
  }

  /// Delete an expense
  void deleteExpense(String id) {
    _expenses.removeWhere((e) => e.id == id);
    _saveData();
    notifyListeners();
  }

  /// Clear any error messages
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
