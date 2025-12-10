import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/data_models.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  String _filterType = "All";
  String _searchQuery = "";

  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();
    final filteredItems = state.inventory.where((item) {
      final matchesType = _filterType == "All" || item.type == _filterType;
      final matchesSearch =
          item.name.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesType && matchesSearch;
    }).toList();

    final totalItems = state.inventory.length;
    final lowStockCount = state.inventory.where((i) => i.quantity < 10).length;
    final totalQuantity = state.inventory.fold(0, (sum, i) => sum + i.quantity);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditItemDialog(context, state),
        label: const Text("Add New Item"),
        icon: const Icon(Icons.add),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildSummaryStatCard("Total Items", "$totalItems",
                    Icons.category_outlined, Colors.blue),
                const SizedBox(width: 20),
                _buildSummaryStatCard("Low Stock", "$lowStockCount",
                    Icons.warning_amber_rounded, Colors.orange,
                    isAlert: lowStockCount > 0),
                const SizedBox(width: 20),
                _buildSummaryStatCard("Total Stock", "$totalQuantity",
                    Icons.numbers, Colors.purple),
              ],
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 5))
                      ],
                    ),
                    child: TextField(
                      onChanged: (v) => setState(() => _searchQuery = v),
                      decoration: const InputDecoration(
                        filled: false,
                        border: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 14),
                        hintText: "Search inventory...",
                        icon: Icon(Icons.search, color: Colors.grey),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Container(
                  height: 50,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 5))
                    ],
                  ),
                  child: Row(
                    children: ["All", "Sample", "Gift", "Flyer"].map((filter) {
                      final isSelected = _filterType == filter;
                      return GestureDetector(
                        onTap: () => setState(() => _filterType = filter),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 8),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color:
                                isSelected ? Colors.indigo : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            filter,
                            style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : Colors.grey.shade600,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                fontSize: 13),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                )
              ],
            ),
            const SizedBox(height: 32),
            if (filteredItems.isEmpty)
              Padding(
                padding: const EdgeInsets.all(40.0),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.inventory_2_outlined,
                          size: 64, color: Colors.indigo.withOpacity(0.2)),
                      const SizedBox(height: 16),
                      Text("No items found",
                          style: TextStyle(
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.bold,
                              fontSize: 16)),
                    ],
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 300,
                  childAspectRatio: 0.85,
                  crossAxisSpacing: 24,
                  mainAxisSpacing: 24,
                ),
                itemCount: filteredItems.length,
                itemBuilder: (context, index) {
                  final item = filteredItems[index];
                  return StaggeredItem(
                      index: index,
                      child: _buildInventoryCard(context, state, item));
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryStatCard(
      String title, String value, IconData icon, Color color,
      {bool isAlert = false}) {
    return Expanded(
      child: Container(
        height: 100,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: isAlert
              ? Border.all(color: Colors.red.withOpacity(0.3), width: 2)
              : null,
          boxShadow: [
            BoxShadow(
                color: color.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10))
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value,
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: isAlert ? Colors.red : const Color(0xFF1A1F36))),
                Text(title,
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500)),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildInventoryCard(
      BuildContext context, AppState state, InventoryItem item) {
    final isLow = item.quantity < 10;
    Color typeColor;
    IconData typeIcon;

    switch (item.type) {
      case 'Gift':
        typeColor = Colors.purple;
        typeIcon = Icons.card_giftcard;
        break;
      case 'Flyer':
        typeColor = Colors.orange;
        typeIcon = Icons.article_outlined;
        break;
      default:
        typeColor = Colors.blue;
        typeIcon = Icons.medication_outlined;
        break;
    }
    final progress = (item.quantity / 100).clamp(0.0, 1.0);

    return HoverCard(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 15,
                offset: const Offset(0, 5))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: typeColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12)),
                  child: Icon(typeIcon, color: typeColor, size: 24),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, color: Colors.grey.shade400),
                  onSelected: (val) {
                    if (val == 'edit')
                      _showAddEditItemDialog(context, state, item: item);
                    if (val == 'delete') state.deleteInventoryItem(item.id);
                  },
                  itemBuilder: (c) => [
                    const PopupMenuItem(
                        value: 'edit',
                        child: Row(children: [
                          Icon(Icons.edit, size: 16, color: Colors.blue),
                          SizedBox(width: 8),
                          Text("Edit")
                        ])),
                    const PopupMenuItem(
                        value: 'delete',
                        child: Row(children: [
                          Icon(Icons.delete, size: 16, color: Colors.red),
                          SizedBox(width: 8),
                          Text("Delete", style: TextStyle(color: Colors.red))
                        ])),
                  ],
                )
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6)),
                    child: Text(item.type.toUpperCase(),
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade600,
                            letterSpacing: 0.5)),
                  ),
                  const SizedBox(height: 8),
                  Text(item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1F36))),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Stock: ${item.quantity}",
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isLow ? Colors.red : Colors.green)),
                    if (isLow)
                      const Text("Low Stock",
                          style: TextStyle(
                              fontSize: 10,
                              color: Colors.red,
                              fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: Colors.grey.shade100,
                    valueColor: AlwaysStoppedAnimation<Color>(
                        isLow ? Colors.red : typeColor),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildStockBtn(Icons.remove, () {
                      if (item.quantity > 0)
                        state.updateStock(item.id, item.quantity - 1);
                    }),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        onTap: () => _showDispenseDialog(context, state, item),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade200),
                              borderRadius: BorderRadius.circular(8)),
                          child: const Text("Dispense",
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.indigo)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildStockBtn(Icons.add, () {
                      state.updateStock(item.id, item.quantity + 1);
                    }),
                  ],
                )
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildStockBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
            color: Colors.indigo.shade50,
            borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 16, color: Colors.indigo),
      ),
    );
  }

  void _showAddEditItemDialog(BuildContext context, AppState state,
      {InventoryItem? item}) {
    final isEdit = item != null;
    final nameCtrl = TextEditingController(text: isEdit ? item.name : "");
    final qtyCtrl =
        TextEditingController(text: isEdit ? item.quantity.toString() : "0");
    String type = isEdit ? item.type : 'Sample';

    showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
              builder: (context, setSt) => AlertDialog(
                title: Text(isEdit ? "Edit Item" : "Add Inventory Item"),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                          labelText: "Item Name",
                          prefixIcon: Icon(Icons.label_outline))),
                  const SizedBox(height: 12),
                  TextField(
                      controller: qtyCtrl,
                      decoration: const InputDecoration(
                          labelText: "Quantity",
                          prefixIcon: Icon(Icons.numbers)),
                      keyboardType: TextInputType.number),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                      value: type,
                      decoration: const InputDecoration(
                          labelText: "Type",
                          prefixIcon: Icon(Icons.category_outlined)),
                      items: ['Sample', 'Gift', 'Flyer']
                          .map(
                              (t) => DropdownMenuItem(value: t, child: Text(t)))
                          .toList(),
                      onChanged: (v) => setSt(() => type = v!))
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text("Cancel")),
                  ElevatedButton(
                      onPressed: () {
                        if (nameCtrl.text.isNotEmpty &&
                            qtyCtrl.text.isNotEmpty) {
                          if (isEdit) {
                            state.editInventoryItem(item.id, nameCtrl.text,
                                int.parse(qtyCtrl.text), type);
                          } else {
                            state.addInventoryItem(
                                nameCtrl.text, int.parse(qtyCtrl.text), type);
                          }
                          Navigator.pop(ctx);
                        }
                      },
                      child: Text(isEdit ? "Save Changes" : "Add Item"))
                ],
              ),
            ));
  }

  void _showDispenseDialog(
      BuildContext context, AppState state, InventoryItem item) {
    final qtyCtrl = TextEditingController(text: "1");
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
              title: Text("Dispense ${item.name}"),
              content: TextField(
                  controller: qtyCtrl,
                  decoration: const InputDecoration(
                      labelText: "Quantity to Dispense", suffixText: "units"),
                  keyboardType: TextInputType.number,
                  autofocus: true),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text("Cancel")),
                ElevatedButton(
                    onPressed: () {
                      int q = int.tryParse(qtyCtrl.text) ?? 0;
                      if (q > 0 && q <= item.quantity) {
                        state.updateStock(item.id, item.quantity - q);
                        Navigator.pop(ctx);
                      }
                    },
                    child: const Text("Dispense"))
              ],
            ));
  }
}
