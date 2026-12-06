import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/data_models.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/doctors_provider.dart';
import '../../providers/navigation_provider.dart';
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
    var inventoryProvider = context.watch<InventoryProvider>();
    var navProvider = context.watch<NavigationProvider>();

    final filteredItems = inventoryProvider.inventory.where((item) {
      final matchesType = _filterType == "All" || item.type == _filterType;
      final matchesSearch = item.name
          .toLowerCase()
          .contains(navProvider.searchQuery.toLowerCase());
      return matchesType && matchesSearch;
    }).toList();

    final totalItems = inventoryProvider.totalItems;
    final lowStockCount = inventoryProvider.lowStockCount;
    final totalQuantity = inventoryProvider.totalQuantity;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: View.of(context).viewInsets.bottom == 0
          ? GradientFloatingActionButton(
              icon: Icons.add,
              label: "Add New Item",
              onPressed: () =>
                  _showAddEditItemDialog(context, inventoryProvider),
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
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFF1A237E).withValues(alpha: 0.08),
                        blurRadius: 20,
                        offset: const Offset(0, 10)),
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 3)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: 0.92),
                            Colors.white.withValues(alpha: 0.80),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.9)),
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
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 4),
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
                        child: _buildInventoryCard(
                            context, inventoryProvider, item)),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInventoryCard(
      BuildContext context, InventoryProvider provider, InventoryItem item) {
    final isLow = item.quantity < 20;
    Color typeColor;
    IconData typeIcon;

    switch (item.type) {
      case 'Tablet':
        typeColor = Colors.blue;
        typeIcon = Icons.circle;
        break;
      case 'Syrup':
        typeColor = Colors.orange;
        typeIcon = Icons.medication_liquid;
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
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF1A237E).withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 8)),
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 5,
                offset: const Offset(0, 3)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.95),
                    Colors.white.withValues(alpha: 0.85),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.9), width: 1.5),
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
                            _showAddEditItemDialog(context, provider,
                                item: item);
                          }
                          if (val == 'delete') {
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text("Delete Item?"),
                                content: Text(
                                    "Are you sure you want to delete \"${item.name}\"?"),
                                actions: [
                                  TextButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: const Text("Cancel")),
                                  TextButton(
                                      onPressed: () {
                                        provider.deleteInventoryItem(item.id);
                                        Navigator.pop(ctx);
                                      },
                                      child: const Text("Delete",
                                          style: TextStyle(color: Colors.red))),
                                ],
                              ),
                            );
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
                              provider.updateStock(item.id, item.quantity - 1);
                            }
                          }),
                          const SizedBox(width: 6),
                          Expanded(
                            child: InkWell(
                              onTap: () =>
                                  _showDispenseDialog(context, provider, item),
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
                            provider.updateStock(item.id, item.quantity + 1);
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

  void _showAddEditItemDialog(BuildContext context, InventoryProvider provider,
      {InventoryItem? item}) {
    final isEdit = item != null;
    final nameCtrl = TextEditingController(text: isEdit ? item.name : "");
    final qtyCtrl =
        TextEditingController(text: isEdit ? item.quantity.toString() : "0");
    String type = isEdit ? item.type : 'Tablet';
    // Every type used by the app's items, plus this item's own type, so the
    // dropdown always contains the current value (otherwise it asserts/crashes)
    final types = <String>[
      'Tablet',
      'Capsule',
      'Syrup',
      'Injection',
      'Gel',
      'Cream',
      'Drops',
      'Spray',
    ];
    if (!types.contains(type)) types.add(type);
    String? qtyError;

    showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
              builder: (context, setSt) => AlertDialog(
                titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                title: Text(isEdit ? "Edit Item" : "Add Inventory Item",
                    style: const TextStyle(fontSize: 18)),
                content: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                            labelText: "Item Name",
                            prefixIcon: Icon(Icons.label_outline),
                            isDense: true)),
                    const SizedBox(height: 12),
                    TextField(
                        controller: qtyCtrl,
                        decoration: InputDecoration(
                            labelText: "Quantity",
                            prefixIcon: const Icon(Icons.numbers),
                            errorText: qtyError,
                            isDense: true),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(7),
                        ]),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                        value: type,
                        decoration: const InputDecoration(
                            labelText: "Type",
                            prefixIcon: Icon(Icons.category_outlined),
                            isDense: true),
                        items: types
                            .map((t) =>
                                DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSt(() => type = v);
                        })
                  ]),
                ),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text("Cancel")),
                  ElevatedButton(
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        final qty = int.tryParse(qtyCtrl.text.trim());
                        if (qty == null || qty < 0) {
                          setSt(() =>
                              qtyError = "Enter a whole number (0 or more)");
                          return;
                        }
                        if (name.isNotEmpty) {
                          if (isEdit) {
                            provider.editInventoryItem(
                                item.id, name, qty, type);
                          } else {
                            provider.addInventoryItem(name, qty, type);
                          }
                          Navigator.pop(ctx);
                        }
                      },
                      child: Text(isEdit ? "Save" : "Add"))
                ],
              ),
            ));
  }

  void _showDispenseDialog(
      BuildContext context, InventoryProvider provider, InventoryItem item) {
    var doctorsProvider = context.read<DoctorsProvider>();
    final qtyCtrl = TextEditingController(text: "1");
    // Sort doctors alphabetically
    final allDoctors = doctorsProvider.categories
        .expand((c) => c.doctors)
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    Doctor? selectedDoctor = allDoctors.isNotEmpty ? allDoctors.first : null;

    showDialog(
        context: context,
        builder: (ctx) => Scaffold(
              backgroundColor: Colors.transparent,
              body: Center(
                child: SingleChildScrollView(
                  child: StatefulBuilder(
                    builder: (context, setState) => Dialog(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Title
                            Text("Dispense ${item.name}",
                                style: const TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text("Current stock: ${item.quantity}",
                                style: TextStyle(
                                    fontSize: 13, color: Colors.grey.shade600)),
                            const SizedBox(height: 24),

                            // Doctor Selector
                            DropdownButtonFormField<Doctor>(
                                value: selectedDoctor,
                                isExpanded: true,
                                decoration: InputDecoration(
                                    labelText: "Assign to Doctor (Optional)",
                                    prefixIcon:
                                        const Icon(Icons.person_outline),
                                    border: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(12))),
                                items: allDoctors
                                    .map((d) => DropdownMenuItem(
                                          value: d,
                                          child: Text(d.name,
                                              overflow: TextOverflow.ellipsis),
                                        ))
                                    .toList(),
                                onChanged: (d) =>
                                    setState(() => selectedDoctor = d)),
                            const SizedBox(height: 16),
                            // Quantity Input
                            TextField(
                                controller: qtyCtrl,
                                decoration: InputDecoration(
                                    labelText: "Quantity",
                                    suffixText: "units",
                                    prefixIcon:
                                        const Icon(Icons.shopping_bag_outlined),
                                    border: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(12))),
                                keyboardType: TextInputType.number,
                                autofocus: true),
                            const SizedBox(height: 24),

                            // Actions
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text("Cancel")),
                                const SizedBox(width: 12),
                                ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF5B58EB),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12)),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 12)),
                                    onPressed: () {
                                      int q = int.tryParse(qtyCtrl.text) ?? 0;
                                      if (q > 0 && q <= item.quantity) {
                                        provider.updateStock(
                                            item.id, item.quantity - q);

                                        if (selectedDoctor != null) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(SnackBar(
                                                  content: Text(
                                                      "Dispensed $q ${item.name} to ${selectedDoctor!.name}")));
                                        }

                                        Navigator.pop(ctx);
                                      } else {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(const SnackBar(
                                                content: Text(
                                                    "Invalid quantity! check stock.")));
                                      }
                                    },
                                    icon: const Icon(Icons.check, size: 18),
                                    label: const Text("Confirm Dispense"))
                              ],
                            )
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ));
  }
}
