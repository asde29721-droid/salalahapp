import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salalahapp/models/accounting_models.dart';

class DraftLineController {
  String accountId;
  AppCurrency currency;
  final TextEditingController rateController;
  final TextEditingController debitController;
  final TextEditingController creditController;
  final TextEditingController memoController;

  DraftLineController({
    required this.accountId,
    required this.currency,
    required double defaultRate,
  })  : rateController = TextEditingController(
          text: (currency == AppCurrency.yer ? 1.0 : defaultRate)
              .toStringAsFixed(2),
        ),
        debitController = TextEditingController(text: '0.00'),
        creditController = TextEditingController(text: '0.00'),
        memoController = TextEditingController();

  double get rate {
    if (currency == AppCurrency.yer) return 1.0;
    return double.tryParse(rateController.text.trim()) ?? 0.0;
  }

  double get debitForeign =>
      double.tryParse(debitController.text.trim()) ?? 0.0;
  double get creditForeign =>
      double.tryParse(creditController.text.trim()) ?? 0.0;
  double get debitYer => debitForeign * rate;
  double get creditYer => creditForeign * rate;

  void dispose() {
    rateController.dispose();
    debitController.dispose();
    creditController.dispose();
    memoController.dispose();
  }
}

class JournalLinesCard extends StatelessWidget {
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

  final List<DraftLineController> draftLines;
  final List<AccountNode> postableAccounts;
  final double Function(AppCurrency) rateForCurrency;
  final VoidCallback onAddLine;
  final void Function(int index) onRemoveLine;
  final VoidCallback onChanged;

  const JournalLinesCard({
    super.key,
    required this.draftLines,
    required this.postableAccounts,
    required this.rateForCurrency,
    required this.onAddLine,
    required this.onRemoveLine,
    required this.onChanged,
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
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'أطراف القيد المزدوج',
                style: GoogleFonts.cairo(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton.icon(
                onPressed: onAddLine,
                icon: const Icon(Icons.add, color: _gold),
                label: Text(
                  'إضافة سطر',
                  style: GoogleFonts.cairo(
                    color: _gold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          ...List.generate(draftLines.length, (i) {
            final line = draftLines[i];
            return Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _bgDark,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          value: line.accountId.isEmpty ? null : line.accountId,
                          dropdownColor: const Color(0xFF1C1C24),
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontSize: 12.5,
                          ),
                          decoration: InputDecoration(
                            labelText: 'الحساب',
                            labelStyle: GoogleFonts.cairo(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          items: postableAccounts
                              .map(
                                (a) => DropdownMenuItem(
                                  value: a.id,
                                  child: Text('${a.code} - ${a.name}'),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              line.accountId = val;
                              onChanged();
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<AppCurrency>(
                          value: line.currency,
                          dropdownColor: const Color(0xFF1C1C24),
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontSize: 12.5,
                          ),
                          decoration: InputDecoration(
                            labelText: 'العملة',
                            labelStyle: GoogleFonts.cairo(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          items: AppCurrency.primaryCurrencies
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c.code),
                                ),
                              )
                              .toList(),
                          onChanged: (c) {
                            if (c != null) {
                              line.currency = c;
                              line.rateController.text =
                                  rateForCurrency(c).toStringAsFixed(2);
                              onChanged();
                            }
                          },
                        ),
                      ),
                      if (draftLines.length > 2)
                        IconButton(
                          onPressed: () => onRemoveLine(i),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: line.debitController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: GoogleFonts.cairo(color: Colors.white),
                          onChanged: (_) => onChanged(),
                          decoration: InputDecoration(
                            labelText: 'مدين',
                            labelStyle: GoogleFonts.cairo(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: line.creditController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: GoogleFonts.cairo(color: Colors.white),
                          onChanged: (_) => onChanged(),
                          decoration: InputDecoration(
                            labelText: 'دائن',
                            labelStyle: GoogleFonts.cairo(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: line.rateController,
                          enabled: line.currency != AppCurrency.yer,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: GoogleFonts.cairo(
                            color: line.currency == AppCurrency.yer
                                ? Colors.white54
                                : Colors.white,
                          ),
                          onChanged: (_) => onChanged(),
                          decoration: InputDecoration(
                            labelText: 'سعر الصرف (ر.ي)',
                            labelStyle: GoogleFonts.cairo(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
