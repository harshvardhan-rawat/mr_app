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

  /// Get default dummy reports for demo
  List<CallReport> _getDefaultDummyReports() {
    final now = DateTime.now();
    return [
      // Today (3 reports)
      CallReport(
          id: 'd1',
          doctorName: 'Dr. Rakesh Sharma',
          visualAidName: 'Knee Replacement',
          date: now.subtract(const Duration(hours: 2)),
          durationSeconds: 300,
          rating: 5,
          latitude: 19.07,
          longitude: 72.87),
      CallReport(
          id: 'd2',
          doctorName: 'Dr. Anjali Gupta',
          visualAidName: 'Antibiotics',
          date: now.subtract(const Duration(hours: 5)),
          durationSeconds: 120,
          rating: 4,
          latitude: 19.08,
          longitude: 72.88),
      CallReport(
          id: 'd3',
          doctorName: 'Dr. Mahesh Kumar',
          visualAidName: 'Heart Health',
          date: now.subtract(const Duration(hours: 1)),
          durationSeconds: 450,
          rating: 5,
          latitude: 19.06,
          longitude: 72.89),
      // Yesterday (2 reports)
      CallReport(
          id: 'd4',
          doctorName: 'Dr. Neha Singh',
          visualAidName: 'Pain Management',
          date: now.subtract(const Duration(days: 1, hours: 3)),
          durationSeconds: 240,
          rating: 4,
          latitude: 19.05,
          longitude: 72.86),
      CallReport(
          id: 'd5',
          doctorName: 'Dr. Rakesh Sharma',
          visualAidName: 'Post-Op',
          date: now.subtract(const Duration(days: 1, hours: 6)),
          durationSeconds: 180,
          rating: 3,
          latitude: 19.07,
          longitude: 72.87),
      // 2 Days Ago (4 reports)
      CallReport(
          id: 'd6',
          doctorName: 'Dr. Anjali Gupta',
          visualAidName: 'Pediatric Care',
          date: now.subtract(const Duration(days: 2, hours: 2)),
          durationSeconds: 320,
          rating: 5,
          latitude: 19.08,
          longitude: 72.88),
      CallReport(
          id: 'd7',
          doctorName: 'Dr. Mahesh Kumar',
          visualAidName: 'Cardio Support',
          date: now.subtract(const Duration(days: 2, hours: 4)),
          durationSeconds: 200,
          rating: 4,
          latitude: 19.06,
          longitude: 72.89),
      CallReport(
          id: 'd8',
          doctorName: 'Dr. Suresh Patil',
          visualAidName: 'General Checkup',
          date: now.subtract(const Duration(days: 2, hours: 5)),
          durationSeconds: 150,
          rating: 3,
          latitude: 19.04,
          longitude: 72.90),
      CallReport(
          id: 'd9',
          doctorName: 'Dr. Rakesh Sharma',
          visualAidName: 'Follow Up',
          date: now.subtract(const Duration(days: 2, hours: 1)),
          durationSeconds: 100,
          rating: 5,
          latitude: 19.07,
          longitude: 72.87),
      // 3 Days Ago (1 report)
      CallReport(
          id: 'd10',
          doctorName: 'Dr. Neha Singh',
          visualAidName: 'Supplements',
          date: now.subtract(const Duration(days: 3, hours: 2)),
          durationSeconds: 400,
          rating: 5,
          latitude: 19.05,
          longitude: 72.86),
      // 5 Days Ago (3 reports)
      CallReport(
          id: 'd11',
          doctorName: 'Dr. Mahesh Kumar',
          visualAidName: 'BP Monitor',
          date: now.subtract(const Duration(days: 5, hours: 3)),
          durationSeconds: 280,
          rating: 4,
          latitude: 19.06,
          longitude: 72.89),
      CallReport(
          id: 'd12',
          doctorName: 'Dr. Anjali Gupta',
          visualAidName: 'Vaccination',
          date: now.subtract(const Duration(days: 5, hours: 5)),
          durationSeconds: 190,
          rating: 4,
          latitude: 19.08,
          longitude: 72.88),
      CallReport(
          id: 'd13',
          doctorName: 'Dr. Rakesh Sharma',
          visualAidName: 'Surgery Prep',
          date: now.subtract(const Duration(days: 5, hours: 1)),
          durationSeconds: 600,
          rating: 5,
          latitude: 19.07,
          longitude: 72.87),
      // 6 Days Ago (2 reports)
      CallReport(
          id: 'd14',
          doctorName: 'Dr. Suresh Patil',
          visualAidName: 'Ortho Check',
          date: now.subtract(const Duration(days: 6, hours: 2)),
          durationSeconds: 220,
          rating: 3,
          latitude: 19.04,
          longitude: 72.90),
      CallReport(
          id: 'd15',
          doctorName: 'Dr. Neha Singh',
          visualAidName: 'Consultation',
          date: now.subtract(const Duration(days: 6, hours: 4)),
          durationSeconds: 300,
          rating: 4,
          latitude: 19.05,
          longitude: 72.86),
    ];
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

  /// Clear any error messages
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
