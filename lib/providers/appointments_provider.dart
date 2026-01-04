import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/data_models.dart';

/// Provider for Appointments management.
/// Handles CRUD operations for appointments.
class AppointmentsProvider extends ChangeNotifier {
  List<Appointment> _appointments = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Getters
  List<Appointment> get appointments => _appointments;
  bool get isLoading => _isLoading;
  bool get hasError => _errorMessage != null;
  String? get errorMessage => _errorMessage;

  // Computed getters
  int get totalAppointments => _appointments.length;

  /// Get upcoming appointments
  List<Appointment> get upcomingAppointments {
    final now = DateTime.now();
    return _appointments.where((a) => a.date.isAfter(now)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  /// Get today's appointments
  List<Appointment> get todayAppointments {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return _appointments
        .where((a) => a.date.isAfter(startOfDay) && a.date.isBefore(endOfDay))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  /// Get appointments for a specific date
  List<Appointment> getAppointmentsForDate(DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return _appointments
        .where((a) => a.date.isAfter(startOfDay) && a.date.isBefore(endOfDay))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  AppointmentsProvider() {
    _loadData();
  }

  /// Load appointments from SharedPreferences
  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? encodedAppt = prefs.getString('mr_app_appointments');

      if (encodedAppt != null) {
        _appointments = (jsonDecode(encodedAppt) as List)
            .map((json) => Appointment.fromJson(json))
            .toList();
        _appointments.sort((a, b) => a.date.compareTo(b.date));
      } else {
        // Default demo data
        _appointments = _getDefaultAppointments();
      }
    } catch (e) {
      debugPrint('AppointmentsProvider._loadData error: $e');
      _errorMessage = 'Failed to load appointments: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get default appointments for first-time users
  List<Appointment> _getDefaultAppointments() {
    return [
      Appointment(
          id: 'a1',
          doctorId: 'd1',
          doctorName: 'Dr. Rakesh Sharma',
          date: DateTime.now().add(const Duration(hours: 4)),
          notes: 'Follow up on samples'),
      Appointment(
          id: 'a2',
          doctorId: 'd2',
          doctorName: 'Dr. Anjali Gupta',
          date: DateTime.now().add(const Duration(days: 1, hours: 10)),
          notes: 'New product demo'),
    ];
  }

  /// Save appointments to SharedPreferences
  Future<void> _saveData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('mr_app_appointments',
          jsonEncode(_appointments.map((a) => a.toJson()).toList()));
    } catch (e) {
      _errorMessage = 'Failed to save appointments: $e';
      notifyListeners();
    }
  }

  /// Add a new appointment
  void addAppointment(
      String docId, String docName, DateTime date, String notes) {
    _appointments.add(Appointment(
        id: DateTime.now().toString(),
        doctorId: docId,
        doctorName: docName,
        date: date,
        notes: notes));
    _appointments.sort((a, b) => a.date.compareTo(b.date));
    _saveData();
    notifyListeners();
  }

  /// Delete an appointment
  void deleteAppointment(String id) {
    _appointments.removeWhere((a) => a.id == id);
    _saveData();
    notifyListeners();
  }

  /// Update an appointment
  void updateAppointment(
    String id, {
    String? doctorId,
    String? doctorName,
    DateTime? date,
    String? notes,
  }) {
    int idx = _appointments.indexWhere((a) => a.id == id);
    if (idx != -1) {
      final old = _appointments[idx];
      _appointments[idx] = Appointment(
          id: id,
          doctorId: doctorId ?? old.doctorId,
          doctorName: doctorName ?? old.doctorName,
          date: date ?? old.date,
          notes: notes ?? old.notes);
      _appointments.sort((a, b) => a.date.compareTo(b.date));
      _saveData();
      notifyListeners();
    }
  }

  /// Clear any error messages
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
