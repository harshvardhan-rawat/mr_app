import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/data_models.dart';

/// Provider for Call Reports management.
/// Handles CRUD operations and statistics for call reports.
class ReportsProvider extends ChangeNotifier {
  List<CallReport> _reports = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Getters
  List<CallReport> get reports => _reports;
  bool get isLoading => _isLoading;
  bool get hasError => _errorMessage != null;
  String? get errorMessage => _errorMessage;

  // Computed getters
  int get totalReports => _reports.length;

  String get avgDuration {
    if (_reports.isEmpty) return "0s";
    int total = _reports.fold(0, (sum, r) => sum + r.durationSeconds);
    return "${(total / _reports.length).toStringAsFixed(0)}s";
  }

  /// Get reports for a specific date range
  List<CallReport> getReportsInRange(DateTime start, DateTime end) {
    return _reports
        .where((r) => r.date.isAfter(start) && r.date.isBefore(end))
        .toList();
  }

  /// Get reports for today
  List<CallReport> get todayReports {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return getReportsInRange(startOfDay, endOfDay);
  }

  /// Get reports for last 7 days
  List<CallReport> get last7DaysReports {
    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 6));
    return _reports.where((r) => r.date.isAfter(startDate)).toList();
  }

  /// Get report count by day for last 7 days (for charts)
  Map<String, int> get reportsPerDay {
    final now = DateTime.now();
    final Map<String, int> counts = {};

    for (int i = 6; i >= 0; i--) {
      final date =
          DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      final dateKey = "${date.day}/${date.month}";
      counts[dateKey] = 0;
    }

    for (var report in last7DaysReports) {
      final dateKey = "${report.date.day}/${report.date.month}";
      if (counts.containsKey(dateKey)) {
        counts[dateKey] = counts[dateKey]! + 1;
      }
    }

    return counts;
  }

  ReportsProvider() {
    _loadData();
  }

  /// Load reports from SharedPreferences
  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? encodedReports = prefs.getString('mr_app_reports');
      if (encodedReports != null) {
        _reports = (jsonDecode(encodedReports) as List)
            .map((json) => CallReport.fromJson(json))
            .toList();
      } else {
        // First time use: Generate dummy data
        _reports = _getDefaultDummyReports();
        // Save it so it becomes "real" user data that can be deleted
        _saveData();
      }

      _reports.sort((a, b) => b.date.compareTo(a.date));
    } catch (e) {
      debugPrint('ReportsProvider._loadData error: $e');
      _errorMessage = 'Failed to load reports: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get default reports for first-time users (empty for production)
  List<CallReport> _getDefaultDummyReports() {
    return []; // Start fresh - no demo data
  }

  /// Save reports to SharedPreferences
  Future<void> _saveData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('mr_app_reports',
          jsonEncode(_reports.map((r) => r.toJson()).toList()));
    } catch (e) {
      _errorMessage = 'Failed to save reports: $e';
      notifyListeners();
    }
  }

  /// Add a new report
  void addReport(CallReport report) {
    _reports.insert(0, report);
    _saveData();
    notifyListeners();
  }

  /// Clear all reports
  void clearReports() {
    _reports.clear();
    _saveData();
    notifyListeners();
  }

  /// Delete a specific report
  void deleteReport(String id) {
    _reports.removeWhere((r) => r.id == id);
    _saveData();
    notifyListeners();
  }

  /// Delete all reports for a specific doctor (by ID, with name fallback for legacy data)
  void deleteReportsForDoctor(String doctorId, {String? doctorName}) {
    _reports.removeWhere((r) {
      // Prefer ID match, fallback to name for old reports without doctorId
      if (r.doctorId.isNotEmpty) {
        return r.doctorId == doctorId;
      }
      // Legacy fallback: match by name if no doctorId stored
      return doctorName != null && r.doctorName == doctorName;
    });
    _saveData();
    notifyListeners();
  }

  /// Clear any error messages
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
