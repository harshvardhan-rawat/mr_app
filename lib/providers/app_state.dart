import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import '../models/data_models.dart';

class AppState extends ChangeNotifier {
  List<Category> _categories = [];
  List<CallReport> _reports = [];
  List<InventoryItem> _inventory = [];
  List<Appointment> _appointments = [];
  List<ExpenseItem> _expenses = [];

  String _companyName = "Visual Pro";
  String _userName = "Rahul Verma";
  String _contactEmail = "contact@visualpro.com";
  String _contactPhone = "+91 98765 43210";
  String _location = "Mumbai, India";
  String? _companyLogoPath;
  final ImagePicker _picker = ImagePicker();
  String _currentView = 'dashboard';
  String? _selectedCategoryId;
  String _searchQuery = "";
  bool _isLoadingData = true;
  String? _errorMessage;

  List<Category> get categories => _categories;
  List<CallReport> get reports => _reports;
  List<InventoryItem> get inventory => _inventory;
  List<Appointment> get appointments => _appointments;
  List<ExpenseItem> get expenses => _expenses;

  String get companyName => _companyName;
  String get userName => _userName;
  String get contactEmail => _contactEmail;
  String get contactPhone => _contactPhone;
  String get location => _location;
  String? get companyLogoPath => _companyLogoPath;
  String? get selectedCategoryId => _selectedCategoryId;
  String get searchQuery => _searchQuery;
  String get currentView => _currentView;
  bool get isLoadingData => _isLoadingData;
  bool get hasError => _errorMessage != null;
  String? get errorMessage => _errorMessage;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setError(dynamic e) {
    _errorMessage = e.toString();
    notifyListeners();
  }

  AppState() {
    _loadData();
  }

  void setView(String view) {
    _currentView = view;
    notifyListeners();
  }

  void selectCategory(String id) {
    _selectedCategoryId = id;
    _searchQuery = "";
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  int get totalDoctors =>
      _categories.fold(0, (sum, cat) => sum + cat.doctors.length);
  int get totalReports => _reports.length;
  String get avgDuration {
    if (_reports.isEmpty) return "0s";
    int total = _reports.fold(0, (sum, r) => sum + r.durationSeconds);
    return "${(total / _reports.length).toStringAsFixed(0)}s";
  }

  Future<void> _saveData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('mr_app_data',
          jsonEncode(_categories.map((c) => c.toJson()).toList()));
      await prefs.setString('mr_app_reports',
          jsonEncode(_reports.map((r) => r.toJson()).toList()));
      await prefs.setString('mr_app_inventory',
          jsonEncode(_inventory.map((i) => i.toJson()).toList()));
      await prefs.setString('mr_app_appointments',
          jsonEncode(_appointments.map((a) => a.toJson()).toList()));
      await prefs.setString('mr_app_expenses',
          jsonEncode(_expenses.map((e) => e.toJson()).toList()));
      await prefs.setString('mr_company_name', _companyName);
      await prefs.setString('mr_user_name', _userName);
      await prefs.setString('mr_contact_email', _contactEmail);
      await prefs.setString('mr_contact_phone', _contactPhone);
      await prefs.setString('mr_location', _location);
      if (_companyLogoPath != null)
        await prefs.setString('mr_company_logo', _companyLogoPath!);
    } catch (e) {
      _setError("Failed to save data: $e");
    }
  }

  Future<void> _loadData() async {
    try {
      await Future.delayed(const Duration(seconds: 1));
      final prefs = await SharedPreferences.getInstance();

      final String? encodedData = prefs.getString('mr_app_data');
      if (encodedData != null) {
        _categories = (jsonDecode(encodedData) as List)
            .map((json) => Category.fromJson(json))
            .toList();
      } else {
        _categories = [
          Category(id: '1', name: 'Orthopedic', doctors: [
            Doctor(
                id: 'd1',
                name: 'Dr. Rakesh Sharma',
                hospital: 'Apollo Hospital',
                phone: '9876543210',
                visualAids: [
                  VisualAid(
                      id: 'v1',
                      name: 'Knee Replacement',
                      slidePaths: [],
                      slideNames: [])
                ]),
            Doctor(
                id: 'd2',
                name: 'Dr. Anjali Gupta',
                hospital: 'City Care Clinic',
                visualAids: [])
          ]),
          Category(id: '2', name: 'Cardiologic', doctors: [
            Doctor(
                id: 'd3',
                name: 'Dr. Mahesh Kumar',
                hospital: 'Heart Center',
                visualAids: [])
          ]),
        ];
      }
      if (_categories.isNotEmpty) _selectedCategoryId = _categories.first.id;

      final String? encodedReports = prefs.getString('mr_app_reports');
      if (encodedReports != null) {
        _reports = (jsonDecode(encodedReports) as List)
            .map((json) => CallReport.fromJson(json))
            .toList();
        _reports.sort((a, b) => b.date.compareTo(a.date));
      } else {
        _reports = [
          CallReport(
              id: 'r1',
              doctorName: 'Dr. Rakesh Sharma',
              visualAidName: 'Knee Replacement',
              date: DateTime.now().subtract(const Duration(days: 1)),
              durationSeconds: 125,
              latitude: 19.0760,
              longitude: 72.8777)
        ];
      }

      final String? encodedInv = prefs.getString('mr_app_inventory');
      if (encodedInv != null) {
        _inventory = (jsonDecode(encodedInv) as List)
            .map((json) => InventoryItem.fromJson(json))
            .toList();
      } else {
        _inventory = [
          InventoryItem(
              id: 'i1',
              name: 'Paracetamol 500mg',
              quantity: 50,
              type: 'Sample'),
          InventoryItem(
              id: 'i2', name: 'Heart Model 3D', quantity: 5, type: 'Gift'),
        ];
      }

      final String? encodedAppt = prefs.getString('mr_app_appointments');
      if (encodedAppt != null) {
        _appointments = (jsonDecode(encodedAppt) as List)
            .map((json) => Appointment.fromJson(json))
            .toList();
        _appointments.sort((a, b) => a.date.compareTo(b.date));
      }

      final String? encodedExp = prefs.getString('mr_app_expenses');
      if (encodedExp != null) {
        _expenses = (jsonDecode(encodedExp) as List)
            .map((json) => ExpenseItem.fromJson(json))
            .toList();
        _expenses.sort((a, b) => b.date.compareTo(a.date));
      }

      _companyName = prefs.getString('mr_company_name') ?? "Visual Pro";
      _userName = prefs.getString('mr_user_name') ?? "Rahul Verma";
      _contactEmail =
          prefs.getString('mr_contact_email') ?? "contact@visualpro.com";
      _contactPhone = prefs.getString('mr_contact_phone') ?? "+91 98765 43210";
      _location = prefs.getString('mr_location') ?? "Mumbai, India";
      _companyLogoPath = prefs.getString('mr_company_logo');
    } catch (e) {
      _setError("Failed to load data: $e");
    } finally {
      _isLoadingData = false;
      notifyListeners();
    }
  }

  // --- CRUD OPERATIONS ---
  Future<void> updateCompanyLogo() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        _companyLogoPath = image.path;
        await _saveData();
        notifyListeners();
      }
    } catch (e) {
      _setError("Failed to update logo: $e");
    }
  }

  void updateProfileDetails(
      {String? name,
      String? company,
      String? email,
      String? phone,
      String? loc}) {
    if (name != null) _userName = name;
    if (company != null) _companyName = company;
    if (email != null) _contactEmail = email;
    if (phone != null) _contactPhone = phone;
    if (loc != null) _location = loc;
    _saveData();
    notifyListeners();
  }

  void addReport(String doctorName, String visualAidName, int durationSeconds,
      {double? lat, double? lng}) {
    _reports.insert(
        0,
        CallReport(
            id: DateTime.now().toString(),
            doctorName: doctorName,
            visualAidName: visualAidName,
            date: DateTime.now(),
            durationSeconds: durationSeconds,
            latitude: lat,
            longitude: lng));
    _saveData();
    notifyListeners();
  }

  void clearReports() {
    _reports.clear();
    _saveData();
    notifyListeners();
  }

  void addCategory(String name) {
    _categories
        .add(Category(id: DateTime.now().toString(), name: name, doctors: []));
    _saveData();
    notifyListeners();
  }

  void removeCategory(String id) {
    _categories.removeWhere((cat) => cat.id == id);
    if (_selectedCategoryId == id && _categories.isNotEmpty)
      _selectedCategoryId = _categories.first.id;
    _saveData();
    notifyListeners();
  }

  void renameCategory(String id, String newName) {
    int index = _categories.indexWhere((cat) => cat.id == id);
    if (index != -1) {
      _categories[index] = Category(
          id: _categories[index].id,
          name: newName,
          doctors: _categories[index].doctors);
      _saveData();
      notifyListeners();
    }
  }

  void addDoctor(String categoryId, String doctorName) {
    String finalName = doctorName.trim();
    if (!finalName.toLowerCase().startsWith("dr.") &&
        !finalName.toLowerCase().startsWith("dr ")) {
      finalName = "Dr. $finalName";
    }
    int index = _categories.indexWhere((cat) => cat.id == categoryId);
    if (index != -1) {
      _categories[index].doctors.add(Doctor(
          id: DateTime.now().toString(), name: finalName, visualAids: []));
      _saveData();
      notifyListeners();
    }
  }

  void removeDoctor(String categoryId, String doctorId) {
    int index = _categories.indexWhere((cat) => cat.id == categoryId);
    if (index != -1) {
      _categories[index].doctors.removeWhere((doc) => doc.id == doctorId);
      _saveData();
      notifyListeners();
    }
  }

  void updateDoctorInfo(String categoryId, String doctorId,
      {String? name,
      String? hospital,
      String? phone,
      String? email,
      String? address,
      String? dob,
      String? imagePath}) {
    int catIndex = _categories.indexWhere((cat) => cat.id == categoryId);
    if (catIndex != -1) {
      int docIndex =
          _categories[catIndex].doctors.indexWhere((d) => d.id == doctorId);
      if (docIndex != -1) {
        Doctor oldDoc = _categories[catIndex].doctors[docIndex];
        String finalName = name ?? oldDoc.name;
        if (name != null) {
          String trimmed = name.trim();
          if (!trimmed.toLowerCase().startsWith("dr.") &&
              !trimmed.toLowerCase().startsWith("dr ")) {
            finalName = "Dr. $trimmed";
          } else {
            finalName = trimmed;
          }
        }

        _categories[catIndex].doctors[docIndex] = Doctor(
            id: oldDoc.id,
            name: finalName,
            hospital: hospital ?? oldDoc.hospital,
            phone: phone ?? oldDoc.phone,
            email: email ?? oldDoc.email,
            address: address ?? oldDoc.address,
            dob: dob ?? oldDoc.dob, // Update DOB
            imagePath: imagePath ?? oldDoc.imagePath, // Update Image
            visualAids: oldDoc.visualAids);
        _saveData();
        notifyListeners();
      }
    }
  }

  void renameDoctor(String categoryId, String doctorId, String newName) {
    updateDoctorInfo(categoryId, doctorId, name: newName);
  }

  void addVisualAid(String categoryId, String doctorId, String aidName) {
    int catIndex = _categories.indexWhere((cat) => cat.id == categoryId);
    if (catIndex != -1) {
      Doctor doc =
          _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId);
      doc.visualAids.add(VisualAid(
          id: DateTime.now().toString(),
          name: aidName,
          slidePaths: [],
          slideNames: []));
      _saveData();
      notifyListeners();
    }
  }

  void removeVisualAid(String categoryId, String doctorId, String aidId) {
    int catIndex = _categories.indexWhere((cat) => cat.id == categoryId);
    if (catIndex != -1) {
      Doctor doc =
          _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId);
      doc.visualAids.removeWhere((aid) => aid.id == aidId);
      _saveData();
      notifyListeners();
    }
  }

  Future<void> addSlide(
      String categoryId, String doctorId, String visualAidId) async {
    try {
      final List<XFile> images = await _picker.pickMultiImage();
      if (images.isNotEmpty) {
        int catIndex = _categories.indexWhere((cat) => cat.id == categoryId);
        if (catIndex != -1) {
          Doctor doc =
              _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId);
          VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId);
          for (var image in images) {
            aid.slidePaths.add(image.path);
            aid.slideNames.add("Slide ${aid.slidePaths.length}");
          }
          await _saveData();
          notifyListeners();
        }
      }
    } catch (e) {
      _setError("Failed to add slide: $e");
    }
  }

  void removeSlide(
      String categoryId, String doctorId, String visualAidId, int slideIndex) {
    int catIndex = _categories.indexWhere((cat) => cat.id == categoryId);
    if (catIndex != -1) {
      Doctor doc =
          _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId);
      VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId);
      if (aid.slidePaths.isNotEmpty) {
        aid.slidePaths.removeAt(slideIndex);
        aid.slideNames.removeAt(slideIndex);
        _saveData();
        notifyListeners();
      }
    }
  }

  void swapSlides(String categoryId, String doctorId, String visualAidId,
      int index1, int index2) {
    int catIndex = _categories.indexWhere((cat) => cat.id == categoryId);
    if (catIndex != -1) {
      Doctor doc =
          _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId);
      VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId);
      final String tempPath = aid.slidePaths[index1];
      aid.slidePaths[index1] = aid.slidePaths[index2];
      aid.slidePaths[index2] = tempPath;
      final String tempName = aid.slideNames[index1];
      aid.slideNames[index1] = aid.slideNames[index2];
      aid.slideNames[index2] = tempName;
      _saveData();
      notifyListeners();
    }
  }

  void renameSlide(String categoryId, String doctorId, String visualAidId,
      int slideIndex, String newName) {
    int catIndex = _categories.indexWhere((cat) => cat.id == categoryId);
    if (catIndex != -1) {
      Doctor doc =
          _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId);
      VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId);
      aid.slideNames[slideIndex] = newName;
      _saveData();
      notifyListeners();
    }
  }

  void addInventoryItem(String name, int qty, String type) {
    _inventory.add(InventoryItem(
        id: DateTime.now().toString(), name: name, quantity: qty, type: type));
    _saveData();
    notifyListeners();
  }

  void updateStock(String id, int newQty) {
    int idx = _inventory.indexWhere((i) => i.id == id);
    if (idx != -1) {
      _inventory[idx].quantity = newQty;
      _saveData();
      notifyListeners();
    }
  }

  void deleteInventoryItem(String id) {
    _inventory.removeWhere((i) => i.id == id);
    _saveData();
    notifyListeners();
  }

  void editInventoryItem(String id, String name, int quantity, String type) {
    int idx = _inventory.indexWhere((i) => i.id == id);
    if (idx != -1) {
      _inventory[idx] =
          InventoryItem(id: id, name: name, quantity: quantity, type: type);
      _saveData();
      notifyListeners();
    }
  }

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

  void deleteAppointment(String id) {
    _appointments.removeWhere((a) => a.id == id);
    _saveData();
    notifyListeners();
  }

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

  void deleteExpense(String id) {
    _expenses.removeWhere((e) => e.id == id);
    _saveData();
    notifyListeners();
  }
}
