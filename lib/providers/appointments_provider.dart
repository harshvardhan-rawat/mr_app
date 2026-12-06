import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/data_models.dart';
import '../utils/safe_storage.dart';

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
        final (items, skipped) = await decodeStoredList(
            prefs, 'mr_app_appointments', encodedAppt, Appointment.fromJson);
        _appointments = items;
        _errorMessage = storedListWarning('appointments', skipped);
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
    final now = DateTime.now();
    return [
      Appointment(
          id: 'apt_1',
          doctorId: 'doc_1',
          doctorName: 'Dr. Rajesh Sharma',
          date: DateTime(now.year, now.month, now.day, 10, 30),
          notes: 'Discuss new cardiac medication'),
      Appointment(
          id: 'apt_2',
          doctorId: 'doc_2',
          doctorName: 'Dr. Priya Patel',
          date: DateTime(now.year, now.month, now.day, 14, 00),
          notes: 'Present clinical trial results'),
      Appointment(
          id: 'apt_3',
          doctorId: 'doc_4',
          doctorName: 'Dr. Ananya Desai',
          date: DateTime(now.year, now.month, now.day, 16, 30),
          notes: 'Follow-up on neurology samples'),
      Appointment(
          id: 'apt_4',
          doctorId: 'doc_6',
          doctorName: 'Dr. Arun Gupta',
          date: DateTime(now.year, now.month, now.day + 1, 9, 00),
          notes: 'New orthopedic product launch'),
      Appointment(
          id: 'apt_5',
          doctorId: 'doc_9',
          doctorName: 'Dr. Neha Kapoor',
          date: DateTime(now.year, now.month, now.day + 1, 11, 30),
          notes: 'Pediatric vaccine discussion'),
      Appointment(
          id: 'apt_6',
          doctorId: 'doc_3',
          doctorName: 'Dr. Vikram Mehta',
          date: DateTime(now.year, now.month, now.day + 1, 15, 00),
          notes: 'Quarterly review meeting'),
      Appointment(
          id: 'apt_7',
          doctorId: 'doc_5',
          doctorName: 'Dr. Suresh Iyer',
          date: DateTime(now.year, now.month, now.day + 2, 10, 00),
          notes: 'Neurological drug presentation'),
      Appointment(
          id: 'apt_8',
          doctorId: 'doc_7',
          doctorName: 'Dr. Meera Joshi',
          date: DateTime(now.year, now.month, now.day + 2, 14, 30),
          notes: 'Joint replacement discussion'),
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

  /// Delete all appointments for a specific doctor
  void deleteAppointmentsForDoctor(String doctorId) {
    _appointments.removeWhere((a) => a.doctorId == doctorId);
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
