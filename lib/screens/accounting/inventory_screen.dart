import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';
import 'package:salalahapp/services/firestore_accounting_service.dart';
import 'package:salalahapp/widgets/accounting/inventory_forms.dart';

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
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

  late List<InventoryItem> _items;
  StreamSubscription<List<InventoryItem>>? _itemsSub;

  final _skuController = TextEditingController();
  final _nameController = TextEditingController();
  final _unitController = TextEditingController(text: 'وحدة');
  final _qtyController = TextEditingController(text: '1');
  final _unitCostController = TextEditingController(text: '0');
  final _refController = TextEditingController();

  String? _selectedItemId;
  String _movementType = 'purchase';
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
        (sum, item) => sum + (item.quantityOnHand * item.weightedAvgCostYer),
      );

  double _convertFromYer(double yerAmount) {
    if (widget.selectedCurrency == AppCurrency.yer) return yerAmount;
    final rate = widget.exchangeRatesToYer[widget.selectedCurrency] ?? 1.0;
    if (rate <= 0) return yerAmount;
    return yerAmount / rate;
  }

  String _formatMoney(double yerAmount) {
    final val = _convertFromYer(yerAmount);
    return '${val.toStringAsFixed(2)} ${widget.selectedCurrency.symbol}';
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.cairo(color: Colors.white)),
        backgroundColor:
            isError ? const Color(0xFFB83232) : const Color(0xFF1F8A5B),
        behavior: SnackBarBehavior.floating,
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
    if (_isSubmitting) return;
    final sku = _skuController.text.trim();
    final name = _nameController.text.trim();
    final unit = _unitController.text.trim().isEmpty
        ? 'وحدة'
        : _unitController.text.trim();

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
      weightedAvgCostYer: 0,
      salePriceYer: 0,
      preferredCurrency: widget.selectedCurrency,
    );

    setState(() => _isSubmitting = true);
    try {
      final res = await widget.firestoreService.saveInventoryItemAndAudit(
        companyId: widget.companyId,
        item: newItem,
        actionLabel: 'ADD_INVENTORY_ITEM',
        details: 'إضافة صنف مخزني جديد: ${newItem.name} (${newItem.sku})',
        actorId: widget.actorId,
        actorName: widget.actorName,
        actorRole: widget.currentRole,
      );
      if (!mounted) return;
      if (!res.isSuccess || res.data == null) {
        setState(() => _isSubmitting = false);
        _showSnack(res.errorMessage ?? 'تعذر حفظ الصنف.', isError: true);
        return;
      }
      final saved = res.data!;
      setState(() {
        final idx = _items.indexWhere((e) => e.id == saved.id);
        if (idx >= 0) {
          _items[idx] = saved;
        } else {
          _items.insert(0, saved);
        }
        _selectedItemId = saved.id;
        _isSubmitting = false;
      });
      _skuController.clear();
      _nameController.clear();
      _showSnack('تمت إضافة الصنف "${saved.name}" بنجاح.');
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
    final fxRate = _movementCurrency == AppCurrency.yer
        ? 1.0
        : (widget.exchangeRatesToYer[_movementCurrency] ?? 1.0);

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
    final totalYer = qty * unitPriceForeign * fxRate;

    InventoryItem updatedItem;
    if (isPurchase) {
      final res = widget.accountingService.applyPurchaseToInventory(
        item: item,
        addedQuantity: qty,
        unitCostForeign: unitPriceForeign,
        exchangeRateToYer: fxRate,
        actorId: widget.actorId,
        actorName: widget.actorName,
        actorRole: widget.currentRole,
      );
      if (!res.isSuccess || res.data == null) {
        _showSnack(res.errorMessage ?? 'تعذر حساب حركة الشراء.', isError: true);
        return;
      }
      updatedItem = res.data!;
    } else {
      final res = widget.accountingService.applySaleToInventory(
        item: item,
        soldQuantity: qty,
        actorId: widget.actorId,
        actorName: widget.actorName,
        actorRole: widget.currentRole,
      );
      if (!res.isSuccess || res.data == null) {
        _showSnack(res.errorMessage ?? 'تعذر حساب حركة البيع.', isError: true);
        return;
      }
      updatedItem = res.data!.$1;
    }

    final refText = _refController.text.trim().isEmpty
        ? (isPurchase
            ? 'PUR-${DateTime.now().millisecondsSinceEpoch}'
            : 'SAL-${DateTime.now().millisecondsSinceEpoch}')
        : _refController.text.trim();

    final actionLabel = isPurchase ? 'INVENTORY_PURCHASE' : 'INVENTORY_SALE';
    final details = isPurchase
        ? 'شراء $qty ${item.unit} من ${item.name} بتكلفة إجمالية ${totalYer.toStringAsFixed(2)} ر.ي'
        : 'صرف/بيع $qty ${item.unit} من ${item.name} بقيمة ${totalYer.toStringAsFixed(2)} ر.ي';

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

    setState(() => _isSubmitting = true);
    try {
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
        final atomicRes =
            await widget.firestoreService.persistInventoryWithJournalEntry(
          companyId: widget.companyId,
          item: updatedItem,
          entry: entry,
          accountsById: accountsMap,
          actionLabel: actionLabel,
          details: details,
          actorId: widget.actorId,
          actorName: widget.actorName,
          actorRole: widget.currentRole,
        );

        if (!mounted) return;
        if (!atomicRes.isSuccess || atomicRes.data == null) {
          setState(() => _isSubmitting = false);
          _showSnack(
            atomicRes.errorMessage ?? 'تعذر اعتماد حركة المخزون والقيد معاً.',
            isError: true,
          );
          return;
        }
        updatedItem = atomicRes.data!.$1;
      } else {
        final saveRes = await widget.firestoreService.saveInventoryItemAndAudit(
          companyId: widget.companyId,
          item: updatedItem,
          actionLabel: actionLabel,
          details: details,
          actorId: widget.actorId,
          actorName: widget.actorName,
          actorRole: widget.currentRole,
        );
        if (!mounted) return;
        if (!saveRes.isSuccess) {
          setState(() => _isSubmitting = false);
          _showSnack(
            saveRes.errorMessage ?? 'تعذر حفظ حركة المخزون.',
            isError: true,
          );
          return;
        }
      }

      setState(() {
        final idx = _items.indexWhere((e) => e.id == updatedItem.id);
        if (idx >= 0) _items[idx] = updatedItem;
        _isSubmitting = false;
      });
      _refController.clear();
      _showSnack(
        isPurchase
            ? 'تم تسجيل الشراء وترحيل القيد وتحديث المتوسط المرجح (${updatedItem.weightedAvgCostYer.toStringAsFixed(2)} ر.ي).'
            : 'تم تسجيل الصرف/البيع وترحيل القيد وتحديث المخزون بنجاح.',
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
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _cardDark,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'إدارة المخزون والتكلفة المرجحة (IAS 2)',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'إجمالي قيمة المخزون: ${_formatMoney(_totalInventoryValueYer)}',
                style: GoogleFonts.cairo(fontSize: 11.5, color: _gold),
              ),
            ],
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            AddInventoryItemCard(
              skuController: _skuController,
              nameController: _nameController,
              unitController: _unitController,
              isSubmitting: _isSubmitting,
              onAddItem: _addNewItem,
            ),
            const SizedBox(height: 12),
            InventoryMovementCard(
              items: _items,
              selectedItemId: _selectedItemId,
              movementType: _movementType,
              movementCurrency: _movementCurrency,
              qtyController: _qtyController,
              unitCostController: _unitCostController,
              refController: _refController,
              isSubmitting: _isSubmitting,
              onSelectItem: (val) => setState(() => _selectedItemId = val),
              onChangeMovementType: (val) =>
                  setState(() => _movementType = val),
              onChangeCurrency: (c) => setState(() => _movementCurrency = c),
              onSubmitMovement: _recordMovement,
            ),
            const SizedBox(height: 16),
            Text(
              'أرصدة الأصناف وتقييم التكلفة',
              style: GoogleFonts.cairo(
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
                  color: _cardDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: Center(
                  child: Text(
                    'لا توجد أصناف مخزنية مسجلة بعد. أضف صنفاً جديداً للبدء.',
                    style: GoogleFonts.cairo(color: Colors.white70),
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

  Widget _buildItemTile(InventoryItem item) {
    final totalValYer = item.quantityOnHand * item.weightedAvgCostYer;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _cardDark,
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
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'الرصيد: ${item.quantityOnHand.toStringAsFixed(2)} ${item.unit} • متوسط التكلفة: ${item.weightedAvgCostYer.toStringAsFixed(2)} ر.ي',
                  style: GoogleFonts.cairo(
                    color: Colors.white70,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          Text(
            _formatMoney(totalValYer),
            style: GoogleFonts.cairo(
              color: const Color(0xFF4ADE80),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
