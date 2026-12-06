import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/data_models.dart';
import '../utils/image_helper.dart';
import '../utils/safe_storage.dart';
import '../utils.dart' show resolvePathSync;

/// Provider for Categories and Doctors management.
/// Handles CRUD operations for categories, doctors, and visual aids.
class DoctorsProvider extends ChangeNotifier {
  List<Category> _categories = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Image recovery from interrupted picks
  List<String> _recoveredImages = [];

  // Getters
  List<Category> get categories => _categories;
  bool get isLoading => _isLoading;
  bool get hasError => _errorMessage != null;
  String? get errorMessage => _errorMessage;
  List<String> get recoveredImages => _recoveredImages;
  bool get hasRecoveredImages => _recoveredImages.isNotEmpty;

  // Computed getters
  int get totalDoctors =>
      _categories.fold(0, (sum, cat) => sum + cat.doctors.length);

  DoctorsProvider() {
    _loadData();
    _checkForLostImages();
  }

  /// Check for images lost when Android killed the app during picking
  Future<void> _checkForLostImages() async {
    try {
      final List<String>? recovered = await ImageHelper.retrieveLostImages();
      if (recovered != null && recovered.isNotEmpty) {
        _recoveredImages = recovered;
        debugPrint(
            'DoctorsProvider: Recovered ${recovered.length} lost images');
        notifyListeners();
      }
    } catch (e) {
      debugPrint('DoctorsProvider._checkForLostImages error: $e');
    }
  }

  /// Clear recovered images
  void clearRecoveredImages() {
    _recoveredImages.clear();
    notifyListeners();
  }

  /// Load categories and doctors from SharedPreferences
  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? encodedData = prefs.getString('mr_app_data');

      if (encodedData != null) {
        final (items, skipped) = await decodeStoredList(
            prefs, 'mr_app_data', encodedData, Category.fromJson);
        _categories = items;
        _errorMessage = storedListWarning('doctor categories', skipped);
      } else {
        // Default demo data
        _categories = _getDefaultCategories();
      }
    } catch (e) {
      debugPrint('DoctorsProvider._loadData error: $e');
      _errorMessage = 'Failed to load doctors: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get default categories for first-time users
  List<Category> _getDefaultCategories() {
    // Visual aids folder path for Windows
    const String visualAidsPath =
        'C:/Users/DELL/AppData/Roaming/com.example/mr_app/visual_aids';

    return [
      Category(
        id: 'cat_cardiology',
        name: 'Cardiology',
        doctors: [
          Doctor(
              id: 'doc_1',
              name: 'Dr. Rajesh Sharma',
              hospital: 'Apollo Hospital',
              phone: '+91 98765 43210',
              email: 'rajesh.sharma@apollo.com',
              address: 'MG Road, Mumbai',
              visualAids: [
                VisualAid(
                  id: 'va_1',
                  name: 'Rubi Pharma Introduction',
                  slidePaths: [
                    '$visualAidsPath/rubi_intro.jpg',
                    '$visualAidsPath/rubi_quality.jpg'
                  ],
                  slideNames: ['Company Overview', 'Quality Certifications'],
                ),
                VisualAid(
                  id: 'va_2',
                  name: 'Sarapan-DSR',
                  slidePaths: ['$visualAidsPath/sarapan_dsr.jpg'],
                  slideNames: ['Product Details'],
                ),
              ]),
          Doctor(
              id: 'doc_2',
              name: 'Dr. Priya Patel',
              hospital: 'Fortis Heart Institute',
              phone: '+91 87654 32109',
              email: 'priya.patel@fortis.com',
              address: 'Andheri West, Mumbai',
              visualAids: [
                VisualAid(
                  id: 'va_3',
                  name: 'Rubimont-LC',
                  slidePaths: ['$visualAidsPath/rubimont_lc.jpg'],
                  slideNames: ['Respiratory Solution'],
                ),
              ]),
          Doctor(
              id: 'doc_3',
              name: 'Dr. Vikram Mehta',
              hospital: 'Lilavati Hospital',
              phone: '+91 76543 21098',
              email: 'vikram.mehta@lilavati.com',
              address: 'Bandra, Mumbai',
              visualAids: [
                VisualAid(
                  id: 'va_4',
                  name: 'Cyrub Syrup',
                  slidePaths: ['$visualAidsPath/cyrub_syrup.jpg'],
                  slideNames: ['Nutrition Solution'],
                ),
              ]),
        ],
      ),
      Category(
        id: 'cat_neurology',
        name: 'Neurology',
        doctors: [
          Doctor(
              id: 'doc_4',
              name: 'Dr. Ananya Desai',
              hospital: 'Kokilaben Hospital',
              phone: '+91 65432 10987',
              email: 'ananya.desai@kokilaben.com',
              address: 'Andheri East, Mumbai',
              visualAids: [
                VisualAid(
                  id: 'va_5',
                  name: 'Rubi Pharma Portfolio',
                  slidePaths: [
                    '$visualAidsPath/rubi_intro.jpg',
                    '$visualAidsPath/rubi_quality.jpg',
                    '$visualAidsPath/rubimont_lc.jpg'
                  ],
                  slideNames: [
                    'Company Intro',
                    'Certifications',
                    'Rubimont-LC'
                  ],
                ),
              ]),
          Doctor(
              id: 'doc_5',
              name: 'Dr. Suresh Iyer',
              hospital: 'Hinduja Hospital',
              phone: '+91 54321 09876',
              email: 'suresh.iyer@hinduja.com',
              address: 'Mahim, Mumbai',
              visualAids: []),
        ],
      ),
      Category(
        id: 'cat_orthopedics',
        name: 'Orthopedics',
        doctors: [
          Doctor(
              id: 'doc_6',
              name: 'Dr. Arun Gupta',
              hospital: 'Breach Candy Hospital',
              phone: '+91 43210 98765',
              email: 'arun.gupta@breachcandy.com',
              address: 'Breach Candy, Mumbai',
              visualAids: [
                VisualAid(
                  id: 'va_6',
                  name: 'Complete Product Range',
                  slidePaths: [
                    '$visualAidsPath/rubi_intro.jpg',
                    '$visualAidsPath/sarapan_dsr.jpg',
                    '$visualAidsPath/cyrub_syrup.jpg'
                  ],
                  slideNames: ['Rubi Pharma', 'Sarapan-DSR', 'Cyrub Syrup'],
                ),
              ]),
          Doctor(
              id: 'doc_7',
              name: 'Dr. Meera Joshi',
              hospital: 'Wockhardt Hospital',
              phone: '+91 32109 87654',
              email: 'meera.joshi@wockhardt.com',
              address: 'South Mumbai',
              visualAids: []),
          Doctor(
              id: 'doc_8',
              name: 'Dr. Karan Singh',
              hospital: 'Saifee Hospital',
              phone: '+91 21098 76543',
              email: 'karan.singh@saifee.com',
              address: 'Charni Road, Mumbai',
              visualAids: []),
        ],
      ),
      Category(
        id: 'cat_pediatrics',
        name: 'Pediatrics',
        doctors: [
          Doctor(
              id: 'doc_9',
              name: 'Dr. Neha Kapoor',
              hospital: 'Surya Children Hospital',
              phone: '+91 10987 65432',
              email: 'neha.kapoor@surya.com',
              address: 'Santacruz, Mumbai',
              visualAids: [
                VisualAid(
                  id: 'va_7',
                  name: 'Pediatric Solutions',
                  slidePaths: [
                    '$visualAidsPath/cyrub_syrup.jpg',
                    '$visualAidsPath/rubi_quality.jpg'
                  ],
                  slideNames: ['Cyrub Syrup', 'Quality Assurance'],
                ),
              ]),
          Doctor(
              id: 'doc_10',
              name: 'Dr. Rohit Malhotra',
              hospital: 'Nanavati Hospital',
              phone: '+91 09876 54321',
              email: 'rohit.malhotra@nanavati.com',
              address: 'Vile Parle, Mumbai',
              visualAids: []),
        ],
      ),
    ];
  }

  /// Save data to SharedPreferences
  Future<void> _saveData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('mr_app_data',
          jsonEncode(_categories.map((c) => c.toJson()).toList()));
    } catch (e) {
      _errorMessage = 'Failed to save data: $e';
      notifyListeners();
    }
  }

  /// True if any doctor photo or slide still points at [path].
  bool _isFileInUse(String path) {
    final target = resolvePathSync(path);
    bool same(String? other) =>
        other != null &&
        other.isNotEmpty &&
        (other == path || resolvePathSync(other) == target);

    for (final cat in _categories) {
      for (final doc in cat.doctors) {
        if (same(doc.imagePath)) return true;
        for (final aid in doc.visualAids) {
          if (aid.slidePaths.any(same)) return true;
        }
      }
    }
    return false;
  }

  /// Delete image files that are no longer referenced anywhere.
  /// Call this AFTER removing the references from [_categories].
  void _deleteFilesIfUnused(Iterable<String> paths) {
    for (final path in paths.toSet()) {
      if (!_isFileInUse(path)) {
        ImageHelper.deleteImage(path);
      }
    }
  }

  /// Get the first category ID (for initialization)
  String? get firstCategoryId =>
      _categories.isNotEmpty ? _categories.first.id : null;

  /// Get category by ID
  Category? getCategoryById(String id) {
    try {
      return _categories.firstWhere((cat) => cat.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get doctor by ID across all categories
  Doctor? getDoctorById(String doctorId) {
    for (var cat in _categories) {
      for (var doc in cat.doctors) {
        if (doc.id == doctorId) return doc;
      }
    }
    return null;
  }

  // ============ CATEGORY OPERATIONS ============

  /// Add a new category
  void addCategory(String name) {
    _categories
        .add(Category(id: DateTime.now().toString(), name: name, doctors: []));
    _saveData();
    notifyListeners();
  }

  /// Remove a category
  void removeCategory(String id) {
    _categories.removeWhere((cat) => cat.id == id);
    _saveData();
    notifyListeners();
  }

  /// Rename a category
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

  // ============ DOCTOR OPERATIONS ============

  /// Add a new doctor to a category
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

  /// Remove a doctor from a category
  void removeDoctor(String categoryId, String doctorId) {
    int index = _categories.indexWhere((cat) => cat.id == categoryId);
    if (index != -1) {
      final docIndex =
          _categories[index].doctors.indexWhere((doc) => doc.id == doctorId);
      if (docIndex != -1) {
        final doctor = _categories[index].doctors.removeAt(docIndex);

        // Cleanup: Delete the doctor's profile image and slides,
        // unless another doctor or visual aid still uses the same file
        _deleteFilesIfUnused([
          if (doctor.imagePath != null) doctor.imagePath!,
          for (var aid in doctor.visualAids) ...aid.slidePaths,
        ]);

        _saveData();
        notifyListeners();
      }
    }
  }

  /// Update doctor information
  void updateDoctorInfo(
    String categoryId,
    String doctorId, {
    String? name,
    String? hospital,
    String? phone,
    String? email,
    String? address,
    String? dob,
    String? imagePath,
  }) {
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
            dob: dob ?? oldDoc.dob,
            imagePath: imagePath ?? oldDoc.imagePath,
            createdAt: oldDoc.createdAt,
            visualAids: oldDoc.visualAids);

        // Cleanup: Delete old profile image if replaced and no longer used
        if (imagePath != null &&
            oldDoc.imagePath != null &&
            oldDoc.imagePath != imagePath) {
          _deleteFilesIfUnused([oldDoc.imagePath!]);
        }

        _saveData();
        notifyListeners();
      }
    }
  }

  /// Rename a doctor
  void renameDoctor(String categoryId, String doctorId, String newName) {
    updateDoctorInfo(categoryId, doctorId, name: newName);
  }

  // ============ VISUAL AID OPERATIONS ============

  /// Find a doctor in a category, or null if either no longer exists
  /// (for example, deleted while a screen for it was still open).
  Doctor? _findDoctor(String categoryId, String doctorId) {
    for (final cat in _categories) {
      if (cat.id != categoryId) continue;
      for (final doc in cat.doctors) {
        if (doc.id == doctorId) return doc;
      }
    }
    return null;
  }

  /// Find a visual aid, or null if it (or its doctor) no longer exists.
  VisualAid? _findAid(String categoryId, String doctorId, String aidId) {
    final doc = _findDoctor(categoryId, doctorId);
    if (doc == null) return null;
    for (final aid in doc.visualAids) {
      if (aid.id == aidId) return aid;
    }
    return null;
  }

  /// Add a visual aid to a doctor
  void addVisualAid(String categoryId, String doctorId, String aidName) {
    final doc = _findDoctor(categoryId, doctorId);
    if (doc != null) {
      doc.visualAids.add(VisualAid(
          id: DateTime.now().toString(),
          name: aidName,
          slidePaths: [],
          slideNames: []));
      _saveData();
      notifyListeners();
    }
  }

  /// Rename a visual aid
  void renameVisualAid(
      String categoryId, String doctorId, String aidId, String newName) {
    final doc = _findDoctor(categoryId, doctorId);
    if (doc != null) {
      final aidIndex = doc.visualAids.indexWhere((aid) => aid.id == aidId);
      if (aidIndex != -1) {
        // Create new object since VisualAid is immutable
        doc.visualAids[aidIndex] = VisualAid(
            id: doc.visualAids[aidIndex].id,
            name: newName,
            slidePaths: doc.visualAids[aidIndex].slidePaths,
            slideNames: doc.visualAids[aidIndex].slideNames);
        _saveData();
        notifyListeners();
      }
    }
  }

  /// Remove a visual aid from a doctor
  void removeVisualAid(String categoryId, String doctorId, String aidId) {
    final doc = _findDoctor(categoryId, doctorId);
    if (doc != null) {
      final aidIndex = doc.visualAids.indexWhere((aid) => aid.id == aidId);
      if (aidIndex != -1) {
        final removed = doc.visualAids.removeAt(aidIndex);
        // Cleanup: Delete this aid's slides unless another aid still uses them
        _deleteFilesIfUnused(removed.slidePaths);
        _saveData();
        notifyListeners();
      }
    }
  }

  // ============ SLIDE OPERATIONS ============

  /// Add slides to a visual aid
  Future<void> addSlide(BuildContext context, String categoryId,
      String doctorId, String visualAidId) async {
    try {
      final List<String> imagePaths =
          await ImageHelper.pickMultipleAndSaveImagesWithContext(
        context,
        prefix: 'slide_$visualAidId',
      );

      if (imagePaths.isNotEmpty) {
        final aid = _findAid(categoryId, doctorId, visualAidId);
        if (aid != null) {
          for (var path in imagePaths) {
            aid.slidePaths.add(path);
            aid.slideNames.add("Slide ${aid.slidePaths.length}");
          }

          await _saveData();
          notifyListeners();
        } else {
          // The aid was deleted while picking: don't leave the copies behind
          _deleteFilesIfUnused(imagePaths);
        }
      }
    } catch (e) {
      _errorMessage = 'Failed to add slide: $e';
      notifyListeners();
    }
  }

  /// Remove a slide from a visual aid
  void removeSlide(
      String categoryId, String doctorId, String visualAidId, int slideIndex) {
    final aid = _findAid(categoryId, doctorId, visualAidId);
    if (aid != null) {
      if (slideIndex >= 0 && slideIndex < aid.slidePaths.length) {
        final removedPath = aid.slidePaths.removeAt(slideIndex);
        if (slideIndex < aid.slideNames.length) {
          aid.slideNames.removeAt(slideIndex);
        }
        // Cleanup: Delete the slide file unless another aid still uses it
        _deleteFilesIfUnused([removedPath]);
        _saveData();
        notifyListeners();
      }
    }
  }

  /// Swap two slides in a visual aid
  void swapSlides(String categoryId, String doctorId, String visualAidId,
      int index1, int index2) {
    final aid = _findAid(categoryId, doctorId, visualAidId);
    if (aid == null) return;
    final count = aid.slidePaths.length < aid.slideNames.length
        ? aid.slidePaths.length
        : aid.slideNames.length;
    if (index1 >= 0 && index1 < count && index2 >= 0 && index2 < count) {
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

  /// Rename a slide in a visual aid
  void renameSlide(String categoryId, String doctorId, String visualAidId,
      int slideIndex, String newName) {
    final aid = _findAid(categoryId, doctorId, visualAidId);
    if (aid != null && slideIndex >= 0 && slideIndex < aid.slideNames.length) {
      aid.slideNames[slideIndex] = newName;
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
