import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/data_models.dart';
import '../utils/image_helper.dart';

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
  String _currentView = 'dashboard';
  String? _selectedCategoryId;
  String _searchQuery = "";
  bool _isLoadingData = true;
  String? _errorMessage;
  // Theme Color (Default: Royal Purple)
  Color _primaryColor = const Color(0xFF5B58EB);

  List<Category> get categories => _categories;
  List<CallReport> get reports => _reports;
  List<InventoryItem> get inventory => _inventory;
  List<Appointment> get appointments => _appointments;
  List<ExpenseItem> get expenses => _expenses;
  Color get primaryColor => _primaryColor;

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

  void setPrimaryColor(Color color) {
    _primaryColor = color;
    notifyListeners();
  }

  void _setError(dynamic e) {
    _errorMessage = e.toString();
    notifyListeners();
  }

  // Store recovered images from interrupted picks (when Android kills the app)
  List<String> _recoveredImages = [];
  List<String> get recoveredImages => _recoveredImages;
  bool get hasRecoveredImages => _recoveredImages.isNotEmpty;

  void clearRecoveredImages() {
    _recoveredImages.clear();
    notifyListeners();
  }

  AppState() {
    _loadData();
    _checkForLostImages();
  }

  /// Check for images that were lost when Android killed the app during picking
  Future<void> _checkForLostImages() async {
    try {
      final List<String>? recovered = await ImageHelper.retrieveLostImages();
      if (recovered != null && recovered.isNotEmpty) {
        _recoveredImages = recovered;
        debugPrint('AppState: Recovered ${recovered.length} lost images');
        notifyListeners();
      }
    } catch (e) {
      debugPrint('AppState._checkForLostImages error: $e');
    }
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
      if (_companyLogoPath != null) {
        await prefs.setString('mr_company_logo', _companyLogoPath!);
      }
    } catch (e) {
      _setError("Failed to save data: $e");
    }
  }

  Future<void> _loadData() async {
    try {
      // OPTIMIZED: Removed 1-second artificial delay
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
      // For Demo: Mix saved data with fresh dummy data if empty or just force valid dummy data
      // To ensure chart looks good, we will ALWAYS inject some fresh dummy data for the last 7 days
      List<CallReport> savedReports = [];
      if (encodedReports != null) {
        savedReports = (jsonDecode(encodedReports) as List)
            .map((json) => CallReport.fromJson(json))
            .toList();
      }

      // Generate Fresh Dummy Data
      final now = DateTime.now();
      final List<CallReport> dummyReports = [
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
        // 4 Days Ago (0 reports)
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

      // Combine and Sort
      _reports = [...savedReports, ...dummyReports];
      // Deduplicate by ID just in case
      final ids = <String>{};
      _reports.retainWhere((x) => ids.add(x.id));
      _reports.sort((a, b) => b.date.compareTo(a.date));

      final String? encodedInv = prefs.getString('mr_app_inventory');
      if (encodedInv != null) {
        _inventory = (jsonDecode(encodedInv) as List)
            .map((json) => InventoryItem.fromJson(json))
            .toList();
      } else {
        _inventory = [
          InventoryItem(
              id: 'i1',
              name: 'Amoxicillin 500mg',
              quantity: 120,
              type: 'Tablet'),
          InventoryItem(
              id: 'i2', name: 'Cough Syrup 100ml', quantity: 45, type: 'Syrup'),
          InventoryItem(
              id: 'i3',
              name: 'Azithromycin 250mg',
              quantity: 60,
              type: 'Tablet'),
          InventoryItem(
              id: 'i4',
              name: 'Multivitamin Caps',
              quantity: 200,
              type: 'Capsule'),
          InventoryItem(
              id: 'i5', name: 'Pain Relief Gel', quantity: 30, type: 'Gel'),
          InventoryItem(
              id: 'i6',
              name: 'Paracetamol Inj.',
              quantity: 15,
              type: 'Injection'),
        ];
      }

      final String? encodedAppt = prefs.getString('mr_app_appointments');
      if (encodedAppt != null) {
        _appointments = (jsonDecode(encodedAppt) as List)
            .map((json) => Appointment.fromJson(json))
            .toList();
        _appointments.sort((a, b) => a.date.compareTo(b.date));
      } else {
        // Dummy Appointments
        _appointments = [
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

      final String? encodedExp = prefs.getString('mr_app_expenses');
      if (encodedExp != null) {
        _expenses = (jsonDecode(encodedExp) as List)
            .map((json) => ExpenseItem.fromJson(json))
            .toList();
        _expenses.sort((a, b) => b.date.compareTo(a.date));
      } else {
        _expenses = [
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

      _companyName = prefs.getString('mr_company_name') ?? "Visual Pro";
      _userName = prefs.getString('mr_user_name') ?? "Rahul Verma";
      _contactEmail =
          prefs.getString('mr_contact_email') ?? "contact@visualpro.com";
      _contactPhone = prefs.getString('mr_contact_phone') ?? "+91 98765 43210";
      _location = prefs.getString('mr_location') ?? "Mumbai, India";
      _companyLogoPath = prefs.getString('mr_company_logo');

      // Inject Demo Images
      _fixDemoImages();
    } catch (e) {
      _setError("Failed to load data: $e");
    } finally {
      _isLoadingData = false;
      notifyListeners();
    }
  }

  void _fixDemoImages() {
    // Clear images to use default unique avatars
    _assignImageToDoc("Dr. Rakesh Sharma", null);
    _assignImageToDoc("Dr. Anjali Gupta", null);
    _assignImageToDoc("Dr. Mahesh Kumar", null);
  }

  void _assignImageToDoc(String name, String? path) {
    for (var cat in _categories) {
      for (var i = 0; i < cat.doctors.length; i++) {
        // Overwrite if name matches, regardless of current value (to fix broken paths)
        if (cat.doctors[i].name == name) {
          final old = cat.doctors[i];
          // Only update if it's different to avoid infinite save loops if referenced elsewhere
          if (old.imagePath != path) {
            cat.doctors[i] = Doctor(
                id: old.id,
                name: old.name,
                hospital: old.hospital,
                phone: old.phone,
                email: old.email,
                address: old.address,
                dob: old.dob,
                imagePath: path,
                visualAids: old.visualAids);
            _saveData();
          }
        }
      }
    }
  }

  // --- CRUD OPERATIONS ---
  Future<void> updateCompanyLogo(BuildContext context) async {
    try {
      // Use in-app image picker to avoid app being killed
      final String? imagePath = await ImageHelper.pickAndSaveImageWithContext(
        context,
        prefix: 'company_logo',
      );
      if (imagePath != null) {
        _companyLogoPath = imagePath;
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

  void addReport(CallReport report) {
    _reports.insert(0, report);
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
    if (_selectedCategoryId == id && _categories.isNotEmpty) {
      _selectedCategoryId = _categories.first.id;
    }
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

  Future<void> addSlide(BuildContext context, String categoryId,
      String doctorId, String visualAidId) async {
    try {
      // Use in-app image picker to avoid app being killed
      final List<String> imagePaths =
          await ImageHelper.pickMultipleAndSaveImagesWithContext(
        context,
        prefix: 'slide_$visualAidId',
      );

      if (imagePaths.isNotEmpty) {
        int catIndex = _categories.indexWhere((cat) => cat.id == categoryId);
        if (catIndex != -1) {
          Doctor doc =
              _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId);
          VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId);

          // Add slides one by one
          for (var path in imagePaths) {
            aid.slidePaths.add(path);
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

