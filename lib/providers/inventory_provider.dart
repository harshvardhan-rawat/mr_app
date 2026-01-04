import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/data_models.dart';

/// Provider for Inventory management.
/// Handles CRUD operations for inventory items.
class InventoryProvider extends ChangeNotifier {
  List<InventoryItem> _inventory = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Getters
  List<InventoryItem> get inventory => _inventory;
  bool get isLoading => _isLoading;
  bool get hasError => _errorMessage != null;
  String? get errorMessage => _errorMessage;

  // Computed getters
  int get totalItems => _inventory.length;
  int get totalQuantity =>
      _inventory.fold(0, (sum, item) => sum + item.quantity);
  int get lowStockCount =>
      _inventory.where((item) => item.quantity < 20).length;

  /// Get actual list of low stock items (quantity < 5)
  List<InventoryItem> get lowStockItems =>
      _inventory.where((item) => item.quantity < 5).toList();

  /// Get items by type
  List<InventoryItem> getItemsByType(String type) {
    return _inventory.where((item) => item.type == type).toList();
  }

  /// Get all unique types
  List<String> get itemTypes {
    return _inventory.map((item) => item.type).toSet().toList();
  }

  InventoryProvider() {
    _loadData();
  }

  /// Load inventory from SharedPreferences
  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? encodedInv = prefs.getString('mr_app_inventory');

      if (encodedInv != null) {
        _inventory = (jsonDecode(encodedInv) as List)
            .map((json) => InventoryItem.fromJson(json))
            .toList();
      } else {
        // Default demo data
        _inventory = _getDefaultInventory();
      }
    } catch (e) {
      debugPrint('InventoryProvider._loadData error: $e');
      _errorMessage = 'Failed to load inventory: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get default inventory for first-time users
  List<InventoryItem> _getDefaultInventory() {
    return [
      InventoryItem(
          id: 'i1', name: 'Amoxicillin 500mg', quantity: 120, type: 'Tablet'),
      InventoryItem(
          id: 'i2', name: 'Cough Syrup 100ml', quantity: 45, type: 'Syrup'),
      InventoryItem(
          id: 'i3', name: 'Azithromycin 250mg', quantity: 60, type: 'Tablet'),
      InventoryItem(
          id: 'i4', name: 'Multivitamin Caps', quantity: 200, type: 'Capsule'),
      InventoryItem(
          id: 'i5', name: 'Pain Relief Gel', quantity: 30, type: 'Gel'),
      InventoryItem(
          id: 'i6', name: 'Paracetamol Inj.', quantity: 15, type: 'Injection'),
    ];
  }

  /// Save inventory to SharedPreferences
  Future<void> _saveData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('mr_app_inventory',
          jsonEncode(_inventory.map((i) => i.toJson()).toList()));
    } catch (e) {
      _errorMessage = 'Failed to save inventory: $e';
      notifyListeners();
    }
  }

  /// Add a new inventory item
  void addInventoryItem(String name, int qty, String type) {
    _inventory.add(InventoryItem(
        id: DateTime.now().toString(), name: name, quantity: qty, type: type));
    _saveData();
    notifyListeners();
  }

  /// Update stock quantity
  void updateStock(String id, int newQty) {
    int idx = _inventory.indexWhere((i) => i.id == id);
    if (idx != -1) {
      _inventory[idx].quantity = newQty;
      _saveData();
      notifyListeners();
    }
  }

  /// Delete an inventory item
  void deleteInventoryItem(String id) {
    _inventory.removeWhere((i) => i.id == id);
    _saveData();
    notifyListeners();
  }

  /// Edit an inventory item
  void editInventoryItem(String id, String name, int quantity, String type) {
    int idx = _inventory.indexWhere((i) => i.id == id);
    if (idx != -1) {
      _inventory[idx] =
          InventoryItem(id: id, name: name, quantity: quantity, type: type);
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
