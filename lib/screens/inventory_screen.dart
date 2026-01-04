import 'dart:ui';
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

  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();
    final filteredItems = state.inventory.where((item) {
      final matchesType = _filterType == "All" || item.type == _filterType;
      final matchesSearch =
          item.name.toLowerCase().contains(state.searchQuery.toLowerCase());
      return matchesType && matchesSearch;
    }).toList();

    final totalItems = state.inventory.length;
    final lowStockCount = state.inventory.where((i) => i.quantity < 10).length;
    final totalQuantity = state.inventory.fold(0, (sum, i) => sum + i.quantity);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: View.of(context).viewInsets.bottom == 0
          ? GradientFloatingActionButton(
              icon: Icons.add,
              label: "Add New Item",
              onPressed: () => _showAddEditItemDialog(context, state),
            )
          : null,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 10, 32, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Summary Cards
            Row(
              children: [
                Expanded(
                  child: StaggeredItem(
                      index: 0,
                      child: CRMStatCard(
                          title: "Total Items",
                          value: "$totalItems",
                          subtitle: "SKUs in Stock",
                          icon: Icons.inventory_2_rounded,
                          gradientColors: const [
                            Color(0xFF4facfe),
                            Color(0xFF00f2fe)
                          ])),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: StaggeredItem(
                      index: 1,
                      child: CRMStatCard(
                          title: "Low Stock",
                          value: "$lowStockCount",
                          subtitle: "Needs Reorder",
                          icon: Icons.warning_amber_rounded,
                          gradientColors: const [
                            Color(0xFFff9a9e),
                            Color(0xFFfecfef)
                          ])),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: StaggeredItem(
                      index: 2,
                      child: CRMStatCard(
                          title: "Total Qty",
                          value: "$totalQuantity",
                          subtitle: "Units Available",
                          icon: Icons.numbers_rounded,
                          gradientColors: const [
                            Color(0xFF667eea),
                            Color(0xFF764ba2)
                          ])),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // 2. Search & Filter Bar (Glass Effect)
            StaggeredItem(
              index: 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 0, sigmaY: 0),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.8)),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.blue.withValues(alpha: 0.05),
                            blurRadius: 30,
                            offset: const Offset(0, 10))
                      ],
                    ),
                    child: Row(
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Icon(Icons.filter_list_rounded,
                              color: Color(0xFF5B58EB)),
                        ),
                        const Text("Filter: ",
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.grey)),
                        const Spacer(),
                        ...["All", "Tablet", "Syrup", "Injection"]
                            .map((filter) {
                          final isSelected = _filterType == filter;
                          return GestureDetector(
                            onTap: () => setState(() => _filterType = filter),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.indigo
                                    : Colors.indigo.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                filter,
                                style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.indigo.shade400,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            if (filteredItems.isEmpty)
              Padding(
                padding: const EdgeInsets.all(40.0),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.inventory_2_outlined,
                          size: 64,
                          color: Colors.indigo.withValues(alpha: 0.2)),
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
                addAutomaticKeepAlives: false, // OPTIMIZED: Less memory
                addRepaintBoundaries: true, // OPTIMIZED: Isolate repaints
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 200,
                  childAspectRatio: 0.82,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: filteredItems.length,
                itemBuilder: (context, index) {
                  final item = filteredItems[index];
                  return RepaintBoundary(
                    child: StaggeredItem(
                        index: index + 4,
                        child: _buildInventoryCard(context, state, item)),
                  );
                },
              ),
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
      case 'Tablet':
        typeColor = Colors.blue;
        typeIcon = Icons.tablet_mac;
        break;
      case 'Syrup':
        typeColor = Colors.orange;
        typeIcon = Icons.liquor;
        break;
      case 'Injection':
        typeColor = Colors.redAccent;
        typeIcon = Icons.vaccines;
        break;
      case 'Capsule':
        typeColor = Colors.purple;
        typeIcon = Icons.medication;
        break;
      case 'Gel':
        typeColor = Colors.teal;
        typeIcon = Icons.water_drop;
        break;
      default:
        typeColor = Colors.indigo;
        typeIcon = Icons.medication_liquid;
        break;
    }
    final progress = (item.quantity / 100).clamp(0.0, 1.0);

    return HoverCard(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 0, sigmaY: 0),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.6), width: 1.5),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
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
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                          gradient: LinearGradient(
                              colors: [
                                typeColor.withValues(alpha: 0.2),
                                typeColor.withValues(alpha: 0.05)
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight),
                          borderRadius: BorderRadius.circular(12)),
                      child: Icon(typeIcon, color: typeColor, size: 20),
                    ),
                    PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert,
                          size: 20, color: Colors.grey.shade600),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onSelected: (val) {
                        if (val == 'edit') {
                          _showAddEditItemDialog(context, state, item: item);
                        }
                        if (val == 'delete') {
                          state.deleteInventoryItem(item.id);
                        }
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
                              Text("Delete",
                                  style: TextStyle(color: Colors.red))
                            ])),
                      ],
                    )
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(6)),
                        child: Text(item.type.toUpperCase(),
                            style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade700,
                                letterSpacing: 0.5)),
                      ),
                      const SizedBox(height: 4),
                      Text(item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1F36))),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Stock: ${item.quantity}",
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isLow ? Colors.red : Colors.green)),
                        if (isLow)
                          const Text("Low",
                              style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(
                            isLow ? Colors.red : typeColor),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _buildStockBtn(Icons.remove, () {
                          if (item.quantity > 0) {
                            state.updateStock(item.id, item.quantity - 1);
                          }
                        }),
                        const SizedBox(width: 6),
                        Expanded(
                          child: InkWell(
                            onTap: () =>
                                _showDispenseDialog(context, state, item),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                  border:
                                      Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8)),
                              child: const Text("Dispense",
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.indigo)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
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
        ),
      ),
    );
  }

  Widget _buildStockBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 28,
        height: 28,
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
    String type = isEdit ? item.type : 'Tablet';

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
                      items: ['Tablet', 'Syrup', 'Capsule', 'Injection', 'Gel']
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
    // Sort doctors alphabetically
    final allDoctors = state.categories.expand((c) => c.doctors).toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    Doctor? selectedDoctor = allDoctors.isNotEmpty ? allDoctors.first : null;

    showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (context, setState) => AlertDialog(
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Dispense ${item.name}"),
                      Text("Current stock: ${item.quantity}",
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Doctor Selector
                      DropdownButtonFormField<Doctor>(
                          value: selectedDoctor,
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: "Assign to Doctor (Optional)",
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder()),
                          items: allDoctors
                              .map((d) => DropdownMenuItem(
                                    value: d,
                                    child: Text(d.name,
                                        overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (d) => setState(() => selectedDoctor = d)),
                      const SizedBox(height: 16),
                      TextField(
                          controller: qtyCtrl,
                          decoration: const InputDecoration(
                              labelText: "Quantity",
                              suffixText: "units",
                              prefixIcon: Icon(Icons.shopping_bag_outlined),
                              border: OutlineInputBorder()),
                          keyboardType: TextInputType.number,
                          autofocus: true),
                    ],
                  ),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text("Cancel")),
                    ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF5B58EB),
                            foregroundColor: Colors.white),
                        onPressed: () {
                          int q = int.tryParse(qtyCtrl.text) ?? 0;
                          if (q > 0 && q <= item.quantity) {
                            state.updateStock(item.id, item.quantity - q);

                            // Optional: Log this as a "Visit Report" automatically?
                            // For now we just deduct stock.
                            if (selectedDoctor != null) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                  content: Text(
                                      "Dispensed $q ${item.name} to ${selectedDoctor!.name}")));
                            }

                            Navigator.pop(ctx);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        "Invalid quantity! check stock.")));
                          }
                        },
                        icon: const Icon(Icons.check),
                        label: const Text("Confirm Dispense"))
                  ],
                )));
  }
}
