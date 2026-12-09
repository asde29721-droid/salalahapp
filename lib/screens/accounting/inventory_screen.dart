import 'dart:async';
import 'package:flutter/material.dart';
import '../../نماذج/accounting_models.dart';
import '../../خدمات/accounting_service.dart';
import '../../خدمات/firestore_accounting_service.dart';

class InventoryScreen extends StatefulWidget {
  final AccountingService accountingService;
  final FirestoreAccountingService firestoreService;
  final String companyId;
  final List<AccountNode> accounts;
  final List<InventoryItem> inventoryItems;
  final Map<AppCurrency, double> exchangeRatesToYer;
  final AppCurrency selectedCurrency;
  final UserRole currentRole;
  final String actorName;
  final String actorId;

  const InventoryScreen({
    super.key,
    required this.accountingService,
    required this.firestoreService,
    required this.companyId,
    required this.accounts,
    required this.inventoryItems,
    required this.exchangeRatesToYer,
    this.selectedCurrency = AppCurrency.yer,
    this.currentRole = UserRole.owner,
    this.actorName = 'أبو سالم',
    this.actorId = 'owner-user',
  });

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  late List<InventoryItem> _items;
  StreamSubscription<List<InventoryItem>>? _itemsSub;

  final _skuController = TextEditingController();
  final _nameController = TextEditingController();
  final _unitController = TextEditingController(text: 'وحدة');
  final _qtyController = TextEditingController(text: '1');
  final _unitCostController = TextEditingController(text: '0');
  final _refController = TextEditingController();

  String? _selectedItemId;
  String _movementType = 'purchase'; // 'purchase' or 'sale'
  AppCurrency _movementCurrency = AppCurrency.yer;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _items = List<InventoryItem>.from(widget.inventoryItems);
    if (_items.isNotEmpty) {
      _selectedItemId = _items.first.id;
    }
    _itemsSub = widget.firestoreService
        .watchInventoryItems(widget.companyId)
        .listen((remoteItems) {
      if (mounted && remoteItems.isNotEmpty) {
        setState(() {
          _items = remoteItems;
          if (_selectedItemId == null ||
              !_items.any((e) => e.id == _selectedItemId)) {
            _selectedItemId = _items.first.id;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _itemsSub?.cancel();
    _skuController.dispose();
    _nameController.dispose();
    _unitController.dispose();
    _qtyController.dispose();
    _unitCostController.dispose();
    _refController.dispose();
    super.dispose();
  }

  double get _totalInventoryValueYer => _items.fold(
        0.0,
        (sum, item) => sum + (item.quantityOnHand * item.weightedAverageCostYer),
      );

  double _convertFromYer(double yerAmount) {
    final rate = widget.exchangeRatesToYer[widget.selectedCurrency] ?? 1.0;
    if (rate <= 0) return yerAmount;
    if (widget.selectedCurrency == AppCurrency.yer) return yerAmount;
    return yerAmount / rate;
  }

  String _formatMoney(double yerAmount) {
    final val = _convertFromYer(yerAmount);
    final symbol = widget.selectedCurrency.symbol;
    return '${val.toStringAsFixed(2)} $symbol';
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            isError ? const Color(0xFFB83232) : const Color(0xFF1F8A5B),
      ),
    );
  }

  AccountNode? _findAccountByHint(List<String> hints, AccountType preferredType) {
    for (final acc in widget.accounts) {
      if (!acc.isActive || !acc.allowsDirectPosting) continue;
      final lowerName = acc.name.toLowerCase();
      final lowerCode = acc.code.toLowerCase();
      for (final h in hints) {
        if (lowerName.contains(h.toLowerCase()) ||
            lowerCode.contains(h.toLowerCase())) {
          return acc;
        }
      }
    }
    for (final acc in widget.accounts) {
      if (acc.isActive &&
          acc.allowsDirectPosting &&
          acc.type == preferredType) {
        return acc;
      }
    }
    return null;
  }

  Future<void> _addNewItem() async {
    final sku = _skuController.text.trim();
    final name = _nameController.text.trim();
    final unit =
        _unitController.text.trim().isEmpty ? 'وحدة' : _unitController.text.trim();

    if (sku.isEmpty || name.isEmpty) {
      _showSnack('يرجى إدخال رمز الصنف واسم الصنف.', isError: true);
      return;
    }

    final newItem = InventoryItem(
      id: 'INV-${DateTime.now().microsecondsSinceEpoch}',
      sku: sku,
      name: name,
      unit: unit,
      quantityOnHand: 0,
      weightedAverageCostYer: 0,
      isActive: true,
    );

    setState(() => _isSubmitting = true);
    try {
      await widget.firestoreService.upsertInventoryItem(
        companyId: widget.companyId,
        item: newItem,
      );
      if (!mounted) return;
      setState(() {
        final idx = _items.indexWhere((e) => e.id == newItem.id);
        if (idx >= 0) {
          _items[idx] = newItem;
        } else {
          _items.insert(0, newItem);
        }
        _selectedItemId = newItem.id;
        _isSubmitting = false;
      });
      _skuController.clear();
      _nameController.clear();
      _showSnack('تمت إضافة الصنف "${newItem.name}" بنجاح.');
    } catch (e) {
      if (mounted) setState(() => _isSubmitting = false);
      _showSnack('تعذر حفظ الصنف: $e', isError: true);
    }
  }

  Future<void> _recordMovement() async {
    if (_isSubmitting) return;
    if (_selectedItemId == null || _items.isEmpty) {
      _showSnack('يرجى اختيار صنف أولاً.', isError: true);
      return;
    }

    final item = _items.firstWhere((e) => e.id == _selectedItemId);
    final qty = double.tryParse(_qtyController.text.trim()) ?? 0.0;
    final unitPriceForeign =
        double.tryParse(_unitCostController.text.trim()) ?? 0.0;
    final fxRate = widget.exchangeRatesToYer[_movementCurrency] ?? 1.0;

    if (qty <= 0) {
      _showSnack('يرجى إدخال كمية صحيحة أكبر من صفر.', isError: true);
      return;
    }
    if (unitPriceForeign <= 0) {
      _showSnack('يرجى إدخال تكلفة/سعر وحدة صحيح.', isError: true);
      return;
    }
    if (fxRate <= 0) {
      _showSnack('سعر الصرف غير صالح.', isError: true);
      return;
    }

    final isPurchase = _movementType == 'purchase';
    if (!isPurchase && qty > item.quantityOnHand) {
      _showSnack(
        'الكمية المطلوب صرفها (${qty.toStringAsFixed(2)}) تتجاوز الرصيد المتاح (${item.quantityOnHand.toStringAsFixed(2)}).',
        isError: true,
      );
      return;
    }

    final totalYer = qty * unitPriceForeign * fxRate;
    final newQty =
        isPurchase ? item.quantityOnHand + qty : item.quantityOnHand - qty;
    final newAvgCostYer = isPurchase
        ? widget.accountingService.calculateWeightedAverageCost(
            currentQty: item.quantityOnHand,
            currentAvgCostYer: item.weightedAverageCostYer,
            incomingQty: qty,
            incomingUnitCostYer: unitPriceForeign * fxRate,
          )
        : item.weightedAverageCostYer;

    final updatedItem = InventoryItem(
      id: item.id,
      sku: item.sku,
      name: item.name,
      unit: item.unit,
      quantityOnHand: newQty,
      weightedAverageCostYer: newAvgCostYer,
      isActive: item.isActive,
    );

    final refText = _refController.text.trim().isEmpty
        ? (isPurchase
            ? 'PUR-${DateTime.now().millisecondsSinceEpoch}'
            : 'SAL-${DateTime.now().millisecondsSinceEpoch}')
        : _refController.text.trim();

    setState(() => _isSubmitting = true);
    try {
      await widget.firestoreService.upsertInventoryItem(
        companyId: widget.companyId,
        item: updatedItem,
      );

      final inventoryAcc = _findAccountByHint(
        ['مخزون', 'inventory', '12'],
        AccountType.asset,
      );
      final counterAcc = isPurchase
          ? _findAccountByHint(
              ['مورد', 'صندوق', 'بنك', 'payable', 'cash', '21', '11'],
              AccountType.liability,
            )
          : _findAccountByHint(
              ['عميل', 'صندوق', 'بنك', 'receivable', 'cash', '11', '12'],
              AccountType.asset,
            );

      if (inventoryAcc != null && counterAcc != null) {
        final lines = isPurchase
            ? [
                JournalLine(
                  accountId: inventoryAcc.id,
                  accountName: inventoryAcc.name,
                  debitForeign: totalYer,
                  creditForeign: 0,
                  currency: AppCurrency.yer,
                  exchangeRateToYer: 1.0,
                  lineMemo: 'شراء مخزون: ${item.name} ($qty ${item.unit})',
                ),
                JournalLine(
                  accountId: counterAcc.id,
                  accountName: counterAcc.name,
                  debitForeign: 0,
                  creditForeign: totalYer,
                  currency: AppCurrency.yer,
                  exchangeRateToYer: 1.0,
                  lineMemo: 'التزام/تسوية شراء مخزون: ${item.name}',
                ),
              ]
            : [
                JournalLine(
                  accountId: counterAcc.id,
                  accountName: counterAcc.name,
                  debitForeign: totalYer,
                  creditForeign: 0,
                  currency: AppCurrency.yer,
                  exchangeRateToYer: 1.0,
                  lineMemo: 'بيع/صرف مخزون: ${item.name} ($qty ${item.unit})',
                ),
                JournalLine(
                  accountId: inventoryAcc.id,
                  accountName: inventoryAcc.name,
                  debitForeign: 0,
                  creditForeign: totalYer,
                  currency: AppCurrency.yer,
                  exchangeRateToYer: 1.0,
                  lineMemo: 'تخفيض مخزون: ${item.name} ($qty ${item.unit})',
                ),
              ];

        final entry = JournalEntry(
          id: 'INV-JV-${DateTime.now().microsecondsSinceEpoch}',
          referenceNumber: refText,
          date: DateTime.now(),
          voucherType: isPurchase
              ? VoucherType.inventoryPurchase
              : VoucherType.inventorySale,
          description: isPurchase
              ? 'شراء مخزني للصنف ${item.name} (${qty.toStringAsFixed(2)} ${item.unit})'
              : 'صرف/بيع مخزني للصنف ${item.name} (${qty.toStringAsFixed(2)} ${item.unit})',
          lines: lines,
          status: EntryStatus.draft,
          createdBy: widget.actorName,
          createdAt: DateTime.now(),
        );

        final accountsMap = {for (final a in widget.accounts) a.id: a};
        await widget.firestoreService.postAndPersistEntry(
          companyId: widget.companyId,
          entry: entry,
          accountsById: accountsMap,
          actorId: widget.actorId,
          actorName: widget.actorName,
          actorRole: widget.currentRole,
        );
      }

      if (!mounted) return;
      setState(() {
        final idx = _items.indexWhere((e) => e.id == updatedItem.id);
        if (idx >= 0) _items[idx] = updatedItem;
        _isSubmitting = false;
      });
      _refController.clear();
      _showSnack(
        isPurchase
            ? 'تم تسجيل الشراء وتحديث المتوسط المرجح للتكلفة (${updatedItem.weightedAverageCostYer.toStringAsFixed(2)} ر.ي).'
            : 'تم تسجيل الصرف/البيع وتحديث رصيد المخزون بنجاح.',
      );
    } catch (e) {
      if (mounted) setState(() => _isSubmitting = false);
      _showSnack('تعذر تسجيل الحركة المخزنية: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E141B),
        appBar: AppBar(
          backgroundColor: const Color(0xFF151E28),
          foregroundColor: Colors.white,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'إدارة المخزون والتكلفة المرجحة (IAS 2)',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
              ),
              Text(
                'إجمالي قيمة المخزون: ${_formatMoney(_totalInventoryValueYer)}',
                style: const TextStyle(fontSize: 12, color: Color(0xFFE5BE63)),
              ),
            ],
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            _buildAddItemCard(),
            const SizedBox(height: 12),
            _buildMovementCard(),
            const SizedBox(height: 16),
            const Text(
              'أرصدة الأصناف وتقييم التكلفة',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            if (_items.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF151E28),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: const Center(
                  child: Text(
                    'لا توجد أصناف مخزنية مسجلة بعد. أضف صنفاً جديداً للبدء.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              )
            else
              ..._items.map(_buildItemTile),
          ],
        ),
      ),
    );
  }

  Widget _buildAddItemCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'إضافة صنف مخزني جديد',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _skuController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'رمز الصنف (SKU)',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'اسم الصنف',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _unitController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'الوحدة',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _isSubmitting ? null : _addNewItem,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1F8A5B),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.add_box_outlined),
            label: const Text('حفظ الصنف في المخزون'),
          ),
        ],
      ),
    );
  }

  Widget _buildMovementCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'تسجيل حركة مخزنية (شراء / بيع)',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  initialValue: _items.any((e) => e.id == _selectedItemId)
                      ? _selectedItemId
                      : null,
                  dropdownColor: const Color(0xFF1D2937),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'اختر الصنف',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                  items: _items
                      .map(
                        (item) => DropdownMenuItem(
                          value: item.id,
                          child: Text('${item.sku} - ${item.name}'),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _selectedItemId = val),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _movementType,
                  dropdownColor: const Color(0xFF1D2937),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'نوع الحركة',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'purchase', child: Text('شراء/إدخال')),
                    DropdownMenuItem(value: 'sale', child: Text('بيع/صرف')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _movementType = val);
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
                  controller: _qtyController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'الكمية',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _unitCostController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'تكلفة/سعر الوحدة',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<AppCurrency>(
                  initialValue: _movementCurrency,
                  dropdownColor: const Color(0xFF1D2937),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'العملة',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                  items: AppCurrency.values
                      .map(
                        (c) => DropdownMenuItem(value: c, child: Text(c.code)),
                      )
                      .toList(),
                  onChanged: (c) {
                    if (c != null) setState(() => _movementCurrency = c);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _refController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'رقم مرجع الفاتورة/الحركة (اختياري)',
              labelStyle: TextStyle(color: Colors.white70),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _isSubmitting ? null : _recordMovement,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC89D3C),
              foregroundColor: const Color(0xFF0E141B),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: const Icon(Icons.sync_alt),
            label: Text(
              _isSubmitting ? 'جاري التنفيذ...' : 'اعتماد الحركة المخزنية',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemTile(InventoryItem item) {
    final totalValYer = item.quantityOnHand * item.weightedAverageCostYer;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.sku} • ${item.name}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'الرصيد: ${item.quantityOnHand.toStringAsFixed(2)} ${item.unit} • متوسط التكلفة: ${item.weightedAverageCostYer.toStringAsFixed(2)} ر.ي',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            _formatMoney(totalValYer),
            style: const TextStyle(
              color: Color(0xFF4ADE80),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
