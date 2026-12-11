import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/offline_outbox_service.dart';

class VoucherOfflineBanner extends StatelessWidget {
  static const Color _gold = Color(0xFFD4AF37);

  final OfflineOutboxService outboxService;
  final VoidCallback onSyncNow;

  const VoucherOfflineBanner({
    super.key,
    required this.outboxService,
    required this.onSyncNow,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: outboxService.isOnlineNotifier,
      builder: (context, isOnline, _) {
        return ValueListenableBuilder<int>(
          valueListenable: outboxService.pendingCountNotifier,
          builder: (context, pendingCount, _) {
            if (isOnline && pendingCount == 0) return const SizedBox.shrink();
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: _gold.withAlpha(32),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _gold.withAlpha(140)),
              ),
              child: Row(
                children: [
                  Icon(
                    isOnline ? Icons.cloud_upload_outlined : Icons.wifi_off,
                    color: _gold,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      !isOnline
                          ? 'وضع عدم الاتصال نشط • القيود الجديدة تُحفظ مشفّرة محلياً ($pendingCount بانتظار المزامنة).'
                          : 'يوجد $pendingCount قيد محفوظ في الخزنة المشفّرة بانتظار الترحيل للسحابة.',
                      style: GoogleFonts.cairo(color: Colors.white, fontSize: 12),
                    ),
                  ),
                  if (isOnline && pendingCount > 0)
                    TextButton(
                      onPressed: onSyncNow,
                      child: Text(
                        'مزامنة الآن',
                        style: GoogleFonts.cairo(
                          color: _gold,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class VoucherPeriodBanner extends StatelessWidget {
  final String periodKey;
  final bool isLocked;

  const VoucherPeriodBanner({
    super.key,
    required this.periodKey,
    required this.isLocked,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isLocked
            ? const Color(0xFFB83232).withAlpha(46)
            : const Color(0xFF1F8A5B).withAlpha(40),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isLocked
              ? const Color(0xFFF87171).withAlpha(178)
              : const Color(0xFF4ADE80).withAlpha(153),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isLocked ? Icons.lock : Icons.lock_open,
            color: isLocked ? const Color(0xFFF87171) : const Color(0xFF4ADE80),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isLocked
                  ? 'الفترة المالية ($periodKey) مقفلة — القيود المرحّلة محمية ولا يمكن ترحيل قيود جديدة فيها.'
                  : 'الفترة المالية ($periodKey) مفتوحة للترحيل وفق القيد المزدوج ومسار التدقيق.',
              style: GoogleFonts.cairo(color: Colors.white, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class VoucherHeaderCard extends StatelessWidget {
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

  final TextEditingController refController;
  final TextEditingController docRefController;
  final TextEditingController descController;
  final VoucherType voucherType;
  final DateTime entryDate;
  final String Function(VoucherType) voucherLabel;
  final ValueChanged<VoucherType> onVoucherTypeChanged;
  final VoidCallback onPickDate;

  const VoucherHeaderCard({
    super.key,
    required this.refController,
    required this.docRefController,
    required this.descController,
    required this.voucherType,
    required this.entryDate,
    required this.voucherLabel,
    required this.onVoucherTypeChanged,
    required this.onPickDate,
  });

  @override
  Widget build(BuildContext context) {
    final dateText =
        '${entryDate.year}-${entryDate.month.toString().padLeft(2, '0')}-${entryDate.day.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: refController,
                  style: GoogleFonts.cairo(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'رقم المرجع (مثال: JV-1001)',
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
                  controller: docRefController,
                  style: GoogleFonts.cairo(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'مستند داعم (اختياري)',
                    labelStyle: GoogleFonts.cairo(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<VoucherType>(
                  value: voucherType,
                  dropdownColor: const Color(0xFF1C1C24),
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'نوع القيد',
                    labelStyle: GoogleFonts.cairo(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  items: VoucherType.values
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(voucherLabel(t)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) onVoucherTypeChanged(v);
                  },
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: onPickDate,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _gold,
                  side: BorderSide(color: _gold.withAlpha(110)),
                ),
                icon: const Icon(Icons.calendar_today, size: 15),
                label: Text(dateText, style: GoogleFonts.cairo(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: descController,
            style: GoogleFonts.cairo(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'بيان القيد المحاسبي',
              labelStyle: GoogleFonts.cairo(color: Colors.white70, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class VoucherBalanceCard extends StatelessWidget {
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

  final double totalDebitYer;
  final double totalCreditYer;
  final double imbalanceYer;
  final bool isBalanced;
  final bool isLocked;
  final bool isSubmitting;
  final String Function(double) formatYer;
  final VoidCallback onSubmit;

  const VoucherBalanceCard({
    super.key,
    required this.totalDebitYer,
    required this.totalCreditYer,
    required this.imbalanceYer,
    required this.isBalanced,
    required this.isLocked,
    required this.isSubmitting,
    required this.formatYer,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final canPost = !isSubmitting && !isLocked;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isBalanced
              ? const Color(0xFF4ADE80).withAlpha(128)
              : Colors.white12,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'إجمالي المدين: ${formatYer(totalDebitYer)}',
                style: GoogleFonts.cairo(
                  color: const Color(0xFF38BDF8),
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
              Text(
                'إجمالي الدائن: ${formatYer(totalCreditYer)}',
                style: GoogleFonts.cairo(
                  color: const Color(0xFF4ADE80),
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
          if (!isBalanced && (totalDebitYer > 0 || totalCreditYer > 0)) ...[
            const SizedBox(height: 6),
            Text(
              'القيد غير متوازن • الفرق: ${formatYer(imbalanceYer)}',
              style: GoogleFonts.cairo(
                color: const Color(0xFFF87171),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: canPost ? onSubmit : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.check_circle_outline),
              label: Text(
                isLocked
                    ? 'الفترة مقفلة — الترحيل متوقف'
                    : isSubmitting
                        ? 'جاري الحفظ...'
                        : 'ترحيل واعتماد القيد المحاسبي',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VoucherEntryTile extends StatelessWidget {
  static const Color _cardDark = Color(0xFF141419);

  final JournalEntry entry;
  final bool canReverse;
  final bool isSubmitting;
  final String Function(VoucherType) voucherLabel;
  final String Function(double) formatYer;
  final String Function(EntryStatus) statusLabel;
  final Color Function(EntryStatus) statusColor;
  final VoidCallback onReverse;

  const VoucherEntryTile({
    super.key,
    required this.entry,
    required this.canReverse,
    required this.isSubmitting,
    required this.voucherLabel,
    required this.formatYer,
    required this.statusLabel,
    required this.statusColor,
    required this.onReverse,
  });

  @override
  Widget build(BuildContext context) {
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
                  '${entry.referenceNumber} • ${entry.description}',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${voucherLabel(entry.voucherType)} • ${formatYer(entry.totalDebitYer)} • الحالة: ${statusLabel(entry.status)}',
                  style: GoogleFonts.cairo(
                    color: statusColor(entry.status),
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          if (canReverse)
            TextButton(
              onPressed: isSubmitting ? null : onReverse,
              child: Text(
                'قيد عكسي',
                style: GoogleFonts.cairo(
                  color: const Color(0xFFFBBF24),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
