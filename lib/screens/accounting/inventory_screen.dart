import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/accounting_models.dart';
import '../../services/accounting_service.dart';
import '../../services/firestore_accounting_service.dart';

class InventoryScreen extends StatefulWidget {
  final AccountingService accountingService;
  final FirestoreAccountingService? firestoreService;
  final String? companyId;
  final List<InventoryItem> initialItems;
  final Map<AppCurrency, double> exchangeRatesToYer;
  final AppCurrency selectedCurrency;
  final UserRole currentRole;
  final String actorName;

  const InventoryScreen({
    super.key,
    required this.accountingService,
    this.firestoreService,
    this.companyId,
    required this.initialItems,
    required this.exchangeRatesToYer,
    required this.selectedCurrency,
    required this.currentRole,
    required this.actorName,
  });

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  static const Color _bgMarbleBlack = Color(0xFF0A0A0C);
  static const Color _cardSurface = Color(0xFF141418);
  static const Color _royalGold = Color(0xFFD4AF37);
  static const Color _emeraldAccent = Color(0xFF25D366);

  late List<InventoryItem> _items;
  String? _selectedItemId;

  final TextEditingController _qtyController = TextEditingController();
  final TextEditingController _unitCostController = TextEditingController();
  AppCurrency _purchaseCurrency = AppCurrency.usd;

  final TextEditingController _newSkuController = TextEditingController();
  final TextEditingController _newNameController = TextEditingController();
  final TextEditingController _newUnitController = TextEditingController();
  final TextEditingController _newSalePriceYerController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _items = List.from(widget.initialItems);
    if (_items.isNotEmpty) {
      _selectedItemId = _items.first.id;
    }
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _unitCostController.dispose();
    _newSkuController.dispose();
    _newNameController.dispose();
    _newUnitController.dispose();
    _newSalePriceYerController.dispose();
    super.dispose();
  }

  void _persistItemAndAudit(InventoryItem item) {
    final fs = widget.firestoreService;
    final cid = widget.companyId;
    if (fs != null && cid != null) {
      fs.saveInventoryItem(cid, item).catchError((_) {});
      if (widget.accountingService.auditLogs.isNotEmpty) {
        fs.saveAuditLog(cid, widget.accountingService.auditLogs.last).catchError((_) {});
      }
    }
  }

  void _showSnack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: error ? Colors.red[800] : Colors.green[800],
      ),
    );
  }

  void _recordPurchase() {
    if (_selectedItemId == null) {
      return _showSnack('اختر صنفاً من المخزون أولاً.', error: true);
    }
    final qty = double.tryParse(_qtyController.text.trim()) ?? 0.0;
    final cost = double.tryParse(_unitCostController.text.trim()) ?? -1.0;
    final rate = widget.exchangeRatesToYer[_purchaseCurrency] ?? 1.0;

    final idx = _items.indexWhere((i) => i.id == _selectedItemId);
    if (idx == -1) return;

    final res = widget.accountingService.applyPurchaseToInventory(
      item: _items[idx],
      addedQuantity: qty,
      unitCostForeign: cost,
      exchangeRateToYer: rate,
      actorId: 'USR-01',
      actorName: widget.actorName,
      actorRole: widget.currentRole,
    );

    if (!res.isSuccess || res.data == null) {
      return _showSnack(res.errorMessage ?? 'تعذر تسجيل الشراء.', error: true);
    }

    final updated = res.data!;
    _persistItemAndAudit(updated);

    setState(() {
      _items[idx] = updated;
      _qtyController.clear();
      _unitCostController.clear();
    });
    _showSnack('تم تحديث الكمية واحتساب المتوسط المرجح للتكلفة بنجاح.');
  }

  void _addNewItem() {
    final name = _newNameController.text.trim();
    final sku = _newSkuController.text.trim().isEmpty
        ? 'SKU-${_items.length + 101}'
        : _newSkuController.text.trim();
    final unit = _newUnitController.text.trim().isEmpty ? 'وحدة' : _newUnitController.text.trim();
    final salePrice = double.tryParse(_newSalePriceYerController.text.trim()) ?? 0.0;

    if (name.isEmpty) {
      return _showSnack('أدخل اسم الصنف الجديد.', error: true);
    }

    final item = InventoryItem(
      id: 'ITM-${DateTime.now().millisecondsSinceEpoch}',
      sku: sku,
      name: name,
      unit: unit,
      quantityOnHand: 0,
      weightedAvgCostYer: 0,
      salePriceYer: salePrice,
      preferredCurrency: _purchaseCurrency,
    );

    final fs = widget.firestoreService;
    final cid = widget.companyId;
    if (fs != null && cid != null) {
      fs.saveInventoryItem(cid, item).catchError((_) {});
    }

    setState(() {
      _items.add(item);
      _selectedItemId = item.id;
      _newSkuController.clear();
      _newNameController.clear();
      _newUnitController.clear();
      _newSalePriceYerController.clear();
    });
    _showSnack('تمت إضافة الصنف ($name) إلى المخزون.');
  }

  @override
  Widget build(BuildContext context) {
    final totalStockYer = _items.fold(0.0, (s, i) => s + i.totalStockValueYer);
    final rate = widget.exchangeRatesToYer[widget.selectedCurrency] ?? 1.0;
    final convertedTotal = totalStockYer / rate;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgMarbleBlack,
        appBar: AppBar(
          backgroundColor: _cardSurface,
          title: Text(
            'المخزون والمتوسط المرجح',
            style: GoogleFonts.cairo(color: _royalGold, fontWeight: FontWeight.bold),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _royalGold.withOpacity(0.6)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'إجمالي قيمة المخزون الفعلي',
                      style: GoogleFonts.cairo(color: _royalGold, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'بالعملة الأساسية (YER): ${totalStockYer.toStringAsFixed(0)} ر.ي',
                      style: GoogleFonts.cairo(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'المعادل بـ (${widget.selectedCurrency.code}): ${convertedTotal.toStringAsFixed(2)} ${widget.selectedCurrency.symbol}',
                      style: GoogleFonts.cairo(color: _emeraldAccent, fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'تسجيل شراء / توريد (تحديث المتوسط المرجح)',
                      style: GoogleFonts.cairo(color: _royalGold, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _selectedItemId,
                      dropdownColor: _cardSurface,
                      decoration: _inputStyle('اختر الصنف'),
                      items: _items
                          .map((i) => DropdownMenuItem(
                                value: i.id,
                                child: Text('${i.name} (${i.sku})', style: const TextStyle(color: Colors.white)),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedItemId = v),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _qtyController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: const TextStyle(color: Colors.white),
                            decoration: _inputStyle('الكمية المضافة'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _unitCostController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: const TextStyle(color: Colors.white),
                            decoration: _inputStyle('تكلفة الوحدة'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<AppCurrency>(
                      value: _purchaseCurrency,
                      dropdownColor: _cardSurface,
                      decoration: _inputStyle('عملة الشراء'),
                      items: AppCurrency.values
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text('${c.code} - ${c.arabicName}', style: const TextStyle(color: Colors.white)),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _purchaseCurrency = v ?? AppCurrency.usd),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 56,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _royalGold,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.calculate_outlined, size: 24),
                        label: Text(
                          'تحديث المخزون واحتساب المتوسط المرجح',
                          style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                        onPressed: _recordPurchase,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'تعريف صنف جديد',
                      style: GoogleFonts.cairo(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _newNameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: _inputStyle('اسم الصنف'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _newSkuController,
                            style: const TextStyle(color: Colors.white),
                            decoration: _inputStyle('رمز الصنف (SKU)'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _newUnitController,
                            style: const TextStyle(color: Colors.white),
                            decoration: _inputStyle('الوحدة (جركن / كرتون)'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _newSalePriceYerController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration: _inputStyle('سعر البيع الاسترشادي (ر.ي)'),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: _royalGold),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.add, color: _royalGold),
                        label: Text(
                          'إضافة صنف إلى القائمة',
                          style: GoogleFonts.cairo(color: _royalGold, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        onPressed: _addNewItem,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'قائمة الأصناف والمخزون (${_items.length})',
                style: GoogleFonts.cairo(color: _royalGold, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              ..._items.map((item) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _cardSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _royalGold.withOpacity(0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.name} (${item.sku})',
                          style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'الكمية المتاحة: ${item.quantityOnHand.toStringAsFixed(2)} ${item.unit}',
                          style: GoogleFonts.cairo(color: _emeraldAccent, fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'المتوسط المرجح للتكلفة: ${item.weightedAvgCostYer.toStringAsFixed(2)} ر.ي | قيمة الرصيد: ${item.totalStockValueYer.toStringAsFixed(0)} ر.ي',
                          style: GoogleFonts.cairo(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputStyle(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.cairo(color: Colors.white70),
      filled: true,
      fillColor: _bgMarbleBlack,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.white24),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _royalGold, width: 1.5),
      ),
    );
  }
}
