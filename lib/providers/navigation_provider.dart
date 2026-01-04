import 'package:flutter/material.dart';

/// Provider for in-app navigation state.
/// Handles current view, selected items, and search queries.
class NavigationProvider extends ChangeNotifier {
  String _currentView = 'dashboard';
  String? _selectedCategoryId;
  String _searchQuery = "";

  // Getters
  String get currentView => _currentView;
  String? get selectedCategoryId => _selectedCategoryId;
  String get searchQuery => _searchQuery;

  /// Set the current view/screen
  void setView(String view) {
    _currentView = view;
    notifyListeners();
  }

  /// Select a category
  void selectCategory(String id) {
    _selectedCategoryId = id;
    _searchQuery = ""; // Clear search when changing category
    notifyListeners();
  }

  /// Initialize selected category (called after data loads)
  void initializeSelectedCategory(String? categoryId) {
    if (_selectedCategoryId == null && categoryId != null) {
      _selectedCategoryId = categoryId;
      notifyListeners();
    }
  }

  /// Set search query
  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  /// Clear search query
  void clearSearch() {
    _searchQuery = "";
    notifyListeners();
  }
}
