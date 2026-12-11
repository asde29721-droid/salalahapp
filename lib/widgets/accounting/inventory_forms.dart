import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salalahapp/models/accounting_models.dart';

class AddInventoryItemCard extends StatelessWidget {
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

  final TextEditingController skuController;
  final TextEditingController nameController;
  final TextEditingController unitController;
  final bool isSubmitting;
  final VoidCallback onAddItem;

  const AddInventoryItemCard({
    super.key,
    required this.skuController,
    required this.nameController,
    required this.unitController,
    required this.isSubmitting,
    required this.onAddItem,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'إضافة صنف مخزني جديد',
            style: GoogleFonts.cairo(
              color: _gold,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: skuController,
                  style: GoogleFonts.cairo(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'رمز الصنف (SKU)',
                    labelStyle: GoogleFonts.cairo(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: nameController,
                  style: GoogleFonts.cairo(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'اسم الصنف',
                    labelStyle: GoogleFonts.cairo(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: unitController,
                  style: GoogleFonts.cairo(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'الوحدة',
                    labelStyle: GoogleFonts.cairo(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: isSubmitting ? null : onAddItem,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1F8A5B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.add_box_outlined),
            label: Text(
              'حفظ الصنف في المخزون',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class InventoryMovementCard extends StatelessWidget {
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

  final List<InventoryItem> items;
  final String? selectedItemId;
  final String movementType;
  final AppCurrency movementCurrency;
  final TextEditingController qtyController;
  final TextEditingController unitCostController;
  final TextEditingController refController;
  final bool isSubmitting;
  final ValueChanged<String?> onSelectItem;
  final ValueChanged<String> onChangeMovementType;
  final ValueChanged<AppCurrency> onChangeCurrency;
  final VoidCallback onSubmitMovement;

  const InventoryMovementCard({
    super.key,
    required this.items,
    required this.selectedItemId,
    required this.movementType,
    required this.movementCurrency,
    required this.qtyController,
    required this.unitCostController,
    required this.refController,
    required this.isSubmitting,
    required this.onSelectItem,
    required this.onChangeMovementType,
    required this.onChangeCurrency,
    required this.onSubmitMovement,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'تسجيل حركة مخزنية (شراء / بيع)',
            style: GoogleFonts.cairo(
              color: _gold,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  value: items.any((e) => e.id == selectedItemId)
                      ? selectedItemId
                      : null,
                  dropdownColor: const Color(0xFF1C1C24),
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'اختر الصنف',
                    labelStyle: GoogleFonts.cairo(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  items: items
                      .map(
                        (item) => DropdownMenuItem(
                          value: item.id,
                          child: Text('${item.sku} - ${item.name}'),
                        ),
                      )
                      .toList(),
                  onChanged: onSelectItem,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: movementType,
                  dropdownColor: const Color(0xFF1C1C24),
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'نوع الحركة',
                    labelStyle: GoogleFonts.cairo(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'purchase', child: Text('شراء/إدخال')),
                    DropdownMenuItem(value: 'sale', child: Text('بيع/صرف')),
                  ],
                  onChanged: (val) {
                    if (val != null) onChangeMovementType(val);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: qtyController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: GoogleFonts.cairo(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'الكمية',
                    labelStyle: GoogleFonts.cairo(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: unitCostController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: GoogleFonts.cairo(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'تكلفة/سعر الوحدة',
                    labelStyle: GoogleFonts.cairo(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<AppCurrency>(
                  value: movementCurrency,
                  dropdownColor: const Color(0xFF1C1C24),
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'العملة',
                    labelStyle: GoogleFonts.cairo(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  items: AppCurrency.primaryCurrencies
                      .map(
                        (c) => DropdownMenuItem(value: c, child: Text(c.code)),
                      )
                      .toList(),
                  onChanged: (c) {
                    if (c != null) onChangeCurrency(c);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: refController,
            style: GoogleFonts.cairo(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'رقم مرجع الفاتورة/الحركة (اختياري)',
              labelStyle: GoogleFonts.cairo(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: isSubmitting ? null : onSubmitMovement,
            style: ElevatedButton.styleFrom(
              backgroundColor: _gold,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.sync_alt),
            label: Text(
              isSubmitting ? 'جاري التنفيذ...' : 'اعتماد الحركة المخزنية',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
