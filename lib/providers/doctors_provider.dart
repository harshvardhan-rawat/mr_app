import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/data_models.dart';
import '../utils/image_helper.dart';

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
        _categories = (jsonDecode(encodedData) as List)
            .map((json) => Category.fromJson(json))
            .toList();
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

  /// Get default categories for first-time users (empty for production)
  List<Category> _getDefaultCategories() {
    return []; // Start fresh - no demo data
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
        final doctor = _categories[index].doctors[docIndex];

        // Cleanup: Delete doctor's profile image
        if (doctor.imagePath != null) {
          ImageHelper.deleteImage(doctor.imagePath);
        }

        // Cleanup: Delete all slides in all visual aids for this doctor
        for (var aid in doctor.visualAids) {
          for (var path in aid.slidePaths) {
            ImageHelper.deleteImage(path);
          }
        }

        _categories[index].doctors.removeAt(docIndex);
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

        // Cleanup: Delete old profile image if replaced
        if (imagePath != null &&
            oldDoc.imagePath != null &&
            oldDoc.imagePath != imagePath) {
          ImageHelper.deleteImage(oldDoc.imagePath);
        }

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
            visualAids: oldDoc.visualAids);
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

  /// Add a visual aid to a doctor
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

  /// Rename a visual aid
  void renameVisualAid(
      String categoryId, String doctorId, String aidId, String newName) {
    int catIndex = _categories.indexWhere((cat) => cat.id == categoryId);
    if (catIndex != -1) {
      Doctor doc =
          _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId);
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
    int catIndex = _categories.indexWhere((cat) => cat.id == categoryId);
    if (catIndex != -1) {
      Doctor doc =
          _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId);
      final aidIndex = doc.visualAids.indexWhere((aid) => aid.id == aidId);
      if (aidIndex != -1) {
        // Cleanup: Delete all slides in this visual aid
        for (var path in doc.visualAids[aidIndex].slidePaths) {
          ImageHelper.deleteImage(path);
        }
        doc.visualAids.removeAt(aidIndex);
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
        int catIndex = _categories.indexWhere((cat) => cat.id == categoryId);
        if (catIndex != -1) {
          Doctor doc =
              _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId);
          VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId);

          for (var path in imagePaths) {
            aid.slidePaths.add(path);
            aid.slideNames.add("Slide ${aid.slidePaths.length}");
          }

          await _saveData();
          notifyListeners();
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
    int catIndex = _categories.indexWhere((cat) => cat.id == categoryId);
    if (catIndex != -1) {
      Doctor doc =
          _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId);
      VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId);
      if (aid.slidePaths.isNotEmpty && slideIndex < aid.slidePaths.length) {
        // Cleanup: Delete the slide image file
        ImageHelper.deleteImage(aid.slidePaths[slideIndex]);

        aid.slidePaths.removeAt(slideIndex);
        aid.slideNames.removeAt(slideIndex);
        _saveData();
        notifyListeners();
      }
    }
  }

  /// Swap two slides in a visual aid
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

  /// Rename a slide in a visual aid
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

  /// Clear any error messages
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
