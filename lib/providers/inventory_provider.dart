import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/data_models.dart';
import '../utils/safe_storage.dart';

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

  /// Get actual list of low stock items (quantity < 20)
  List<InventoryItem> get lowStockItems =>
      _inventory.where((item) => item.quantity < 20).toList();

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
        final (items, skipped) = await decodeStoredList(
            prefs, 'mr_app_inventory', encodedInv, InventoryItem.fromJson);
        _inventory = items;
        _errorMessage = storedListWarning('inventory items', skipped);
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
          id: 'inv_1', name: 'Cardiomax 50mg', quantity: 85, type: 'Tablet'),
      InventoryItem(
          id: 'inv_2', name: 'Neurozen 100mg', quantity: 42, type: 'Tablet'),
      InventoryItem(
          id: 'inv_3', name: 'Arthrocare Gel', quantity: 28, type: 'Gel'),
      InventoryItem(
          id: 'inv_4', name: 'Immunoboost Syrup', quantity: 15, type: 'Syrup'),
      InventoryItem(
          id: 'inv_5', name: 'Vitamax-D3 Drops', quantity: 65, type: 'Drops'),
      InventoryItem(
          id: 'inv_6',
          name: 'Calcium Plus 500mg',
          quantity: 120,
          type: 'Tablet'),
      InventoryItem(
          id: 'inv_7', name: 'Digestowell Syrup', quantity: 8, type: 'Syrup'),
      InventoryItem(
          id: 'inv_8', name: 'Painrelief Spray', quantity: 35, type: 'Spray'),
      InventoryItem(
          id: 'inv_9', name: 'Heartguard 25mg', quantity: 90, type: 'Tablet'),
      InventoryItem(
          id: 'inv_10',
          name: 'Multivita Capsules',
          quantity: 55,
          type: 'Capsule'),
      InventoryItem(
          id: 'inv_11', name: 'Flexijoint Cream', quantity: 12, type: 'Cream'),
      InventoryItem(
          id: 'inv_12', name: 'Coughease Syrup', quantity: 22, type: 'Syrup'),
      InventoryItem(
          id: 'inv_13', name: 'Iron Boost 100mg', quantity: 78, type: 'Tablet'),
      InventoryItem(
          id: 'inv_14',
          name: 'Omega-3 Softgels',
          quantity: 48,
          type: 'Capsule'),
      InventoryItem(
          id: 'inv_15', name: 'Nasal Clear Drops', quantity: 5, type: 'Drops'),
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
        id: DateTime.now().toString(),
        name: name,
        quantity: qty < 0 ? 0 : qty, // stock can't go below zero
        type: type));
    _saveData();
    notifyListeners();
  }

  /// Update stock quantity
  void updateStock(String id, int newQty) {
    int idx = _inventory.indexWhere((i) => i.id == id);
    if (idx != -1) {
      _inventory[idx].quantity = newQty < 0 ? 0 : newQty;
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
      _inventory[idx] = InventoryItem(
          id: id,
          name: name,
          quantity: quantity < 0 ? 0 : quantity,
          type: type);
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
