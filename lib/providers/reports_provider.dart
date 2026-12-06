import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/data_models.dart';
import '../utils/safe_storage.dart';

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
        final (items, skipped) = await decodeStoredList(
            prefs, 'mr_app_reports', encodedReports, CallReport.fromJson);
        _reports = items;
        _errorMessage = storedListWarning('call reports', skipped);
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

  /// Get default reports for first-time users
  List<CallReport> _getDefaultDummyReports() {
    final now = DateTime.now();
    return [
      // Today's reports
      CallReport(
          id: 'rep_1',
          doctorId: 'doc_1',
          doctorName: 'Dr. Rajesh Sharma',
          visualAidName: 'Cardiomax Presentation',
          date: DateTime(now.year, now.month, now.day, 10, 45),
          durationSeconds: 1200,
          rating: 5,
          feedbackNotes: 'Excellent meeting, interested in Cardiomax'),
      CallReport(
          id: 'rep_2',
          doctorId: 'doc_2',
          doctorName: 'Dr. Priya Patel',
          visualAidName: 'Clinical Trial Results',
          date: DateTime(now.year, now.month, now.day, 14, 30),
          durationSeconds: 900,
          rating: 4,
          feedbackNotes: 'Good discussion on clinical trials'),
      // Yesterday's reports
      CallReport(
          id: 'rep_3',
          doctorId: 'doc_4',
          doctorName: 'Dr. Ananya Desai',
          visualAidName: 'Neurozen Product Sheet',
          date: DateTime(now.year, now.month, now.day - 1, 11, 00),
          durationSeconds: 1500,
          rating: 5,
          feedbackNotes: 'Placed order for Neurozen samples'),
      CallReport(
          id: 'rep_4',
          doctorId: 'doc_6',
          doctorName: 'Dr. Arun Gupta',
          visualAidName: 'Arthrocare Benefits',
          date: DateTime(now.year, now.month, now.day - 1, 15, 30),
          durationSeconds: 800,
          rating: 4,
          feedbackNotes: 'Follow-up needed on Arthrocare'),
      CallReport(
          id: 'rep_5',
          doctorId: 'doc_9',
          doctorName: 'Dr. Neha Kapoor',
          visualAidName: 'Pediatric Range Overview',
          date: DateTime(now.year, now.month, now.day - 1, 17, 00),
          durationSeconds: 1100,
          rating: 5,
          feedbackNotes: 'Very positive about pediatric range'),
      // 2 days ago
      CallReport(
          id: 'rep_6',
          doctorId: 'doc_3',
          doctorName: 'Dr. Vikram Mehta',
          visualAidName: 'Heartguard Launch',
          date: DateTime(now.year, now.month, now.day - 2, 9, 30),
          durationSeconds: 1800,
          rating: 5,
          feedbackNotes: 'Detailed product presentation'),
      CallReport(
          id: 'rep_7',
          doctorId: 'doc_5',
          doctorName: 'Dr. Suresh Iyer',
          visualAidName: 'Neurozen Clinical Data',
          date: DateTime(now.year, now.month, now.day - 2, 12, 00),
          durationSeconds: 600,
          rating: 3,
          feedbackNotes: 'Brief meeting, needs more info'),
      // 3 days ago
      CallReport(
          id: 'rep_8',
          doctorId: 'doc_7',
          doctorName: 'Dr. Meera Joshi',
          visualAidName: 'Flexijoint Cream Demo',
          date: DateTime(now.year, now.month, now.day - 3, 10, 15),
          durationSeconds: 1350,
          rating: 4,
          feedbackNotes: 'Good response to Flexijoint'),
      CallReport(
          id: 'rep_9',
          doctorId: 'doc_8',
          doctorName: 'Dr. Karan Singh',
          visualAidName: 'Orthopedic Solutions',
          date: DateTime(now.year, now.month, now.day - 3, 14, 45),
          durationSeconds: 720,
          rating: 4,
          feedbackNotes: 'Scheduling follow-up next week'),
      CallReport(
          id: 'rep_10',
          doctorId: 'doc_10',
          doctorName: 'Dr. Rohit Malhotra',
          visualAidName: 'Child Health Guide',
          date: DateTime(now.year, now.month, now.day - 3, 16, 30),
          durationSeconds: 1020,
          rating: 5,
          feedbackNotes: 'Excellent pediatric discussion'),
      // 4 days ago
      CallReport(
          id: 'rep_11',
          doctorId: 'doc_1',
          doctorName: 'Dr. Rajesh Sharma',
          visualAidName: 'Cardiomax Update',
          date: DateTime(now.year, now.month, now.day - 4, 11, 30),
          durationSeconds: 900,
          rating: 4,
          feedbackNotes: 'Routine follow-up visit'),
      // 5 days ago
      CallReport(
          id: 'rep_12',
          doctorId: 'doc_4',
          doctorName: 'Dr. Ananya Desai',
          visualAidName: 'New Product Launch',
          date: DateTime(now.year, now.month, now.day - 5, 10, 00),
          durationSeconds: 1650,
          rating: 5,
          feedbackNotes: 'New product launch presentation'),
      CallReport(
          id: 'rep_13',
          doctorId: 'doc_2',
          doctorName: 'Dr. Priya Patel',
          visualAidName: 'Sample Distribution',
          date: DateTime(now.year, now.month, now.day - 5, 15, 00),
          durationSeconds: 780,
          rating: 4,
          feedbackNotes: 'Sample distribution'),
      // 6 days ago
      CallReport(
          id: 'rep_14',
          doctorId: 'doc_6',
          doctorName: 'Dr. Arun Gupta',
          visualAidName: 'Conference Materials',
          date: DateTime(now.year, now.month, now.day - 6, 9, 00),
          durationSeconds: 1200,
          rating: 5,
          feedbackNotes: 'Conference presentation'),
      CallReport(
          id: 'rep_15',
          doctorId: 'doc_9',
          doctorName: 'Dr. Neha Kapoor',
          visualAidName: 'Immunoboost Benefits',
          date: DateTime(now.year, now.month, now.day - 6, 14, 00),
          durationSeconds: 840,
          rating: 4,
          feedbackNotes: 'Good feedback on Immunoboost'),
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
