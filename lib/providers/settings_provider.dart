import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/image_helper.dart';

/// Provider for user settings and profile information.
/// Handles theme colors, company info, and user preferences.
class SettingsProvider extends ChangeNotifier {
  String _companyName = "Visual Pro";
  String _userName = "Rahul Verma";
  String _contactEmail = "contact@visualpro.com";
  String _contactPhone = "+91 98765 43210";
  String _location = "Mumbai, India";
  String? _companyLogoPath;
  Color _primaryColor = const Color(0xFF5B58EB); // Royal Purple
  bool _isLoading = true;
  String? _errorMessage;

  // Getters
  String get companyName => _companyName;
  String get userName => _userName;
  String get contactEmail => _contactEmail;
  String get contactPhone => _contactPhone;
  String get location => _location;
  String? get companyLogoPath => _companyLogoPath;
  Color get primaryColor => _primaryColor;
  bool get isLoading => _isLoading;
  bool get hasError => _errorMessage != null;
  String? get errorMessage => _errorMessage;

  SettingsProvider() {
    _loadSettings();
  }

  /// Load settings from SharedPreferences
  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      _companyName = prefs.getString('mr_company_name') ?? "Visual Pro";
      _userName = prefs.getString('mr_user_name') ?? "Rahul Verma";
      _contactEmail =
          prefs.getString('mr_contact_email') ?? "contact@visualpro.com";
      _contactPhone = prefs.getString('mr_contact_phone') ?? "+91 98765 43210";
      _location = prefs.getString('mr_location') ?? "Mumbai, India";
      _companyLogoPath = prefs.getString('mr_company_logo');

      // Load theme color if saved
      final int? colorValue = prefs.getInt('mr_primary_color');
      if (colorValue != null) {
        _primaryColor = Color(colorValue);
      }
    } catch (e) {
      debugPrint('SettingsProvider._loadSettings error: $e');
      _errorMessage = 'Failed to load settings: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Save settings to SharedPreferences
  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('mr_company_name', _companyName);
      await prefs.setString('mr_user_name', _userName);
      await prefs.setString('mr_contact_email', _contactEmail);
      await prefs.setString('mr_contact_phone', _contactPhone);
      await prefs.setString('mr_location', _location);
      // Store color as ARGB32 integer
      await prefs.setInt(
          'mr_primary_color',
          (_primaryColor.a * 255).toInt() << 24 |
              (_primaryColor.r * 255).toInt() << 16 |
              (_primaryColor.g * 255).toInt() << 8 |
              (_primaryColor.b * 255).toInt());

      if (_companyLogoPath != null) {
        await prefs.setString('mr_company_logo', _companyLogoPath!);
      } else {
        await prefs.remove('mr_company_logo');
      }
    } catch (e) {
      _errorMessage = 'Failed to save settings: $e';
      notifyListeners();
    }
  }

  /// Update the primary theme color
  void setPrimaryColor(Color color) {
    _primaryColor = color;
    _saveSettings();
    notifyListeners();
  }

  /// Update company logo path
  void setCompanyLogoPath(String? path) {
    // IMPORTANT: Delete the old logo file if it exists and is different
    if (_companyLogoPath != null && _companyLogoPath != path) {
      ImageHelper.deleteImage(_companyLogoPath);
    }

    _companyLogoPath = path;
    _saveSettings();
    notifyListeners();
  }

  /// Update profile details
  void updateProfileDetails({
    String? name,
    String? company,
    String? email,
    String? phone,
    String? loc,
  }) {
    if (name != null) _userName = name;
    if (company != null) _companyName = company;
    if (email != null) _contactEmail = email;
    if (phone != null) _contactPhone = phone;
    if (loc != null) _location = loc;

    _saveSettings();
    notifyListeners();
  }

  /// Clear any error messages
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
