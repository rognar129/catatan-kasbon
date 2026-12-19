import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import '../data/petty_cash_store.dart';
import '../models/petty_cash_models.dart';
import '../services/pdf_report_service.dart';
import '../utils/formatters.dart';

enum ReportPeriod { all, month, week, today }

class ReportScreen extends StatefulWidget {
  const ReportScreen({
    super.key,
    required this.store,
    required this.onOpenBackup,
  });

  final PettyCashStore store;
  final VoidCallback onOpenBackup;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  ReportPeriod _period = ReportPeriod.all;
  String? _selectedPocketId;
  bool _isGeneratingPdf = false;

  bool _matchesPeriod(DateTime dt) {
    final now = DateTime.now();
    switch (_period) {
      case ReportPeriod.all:
        return true;
      case ReportPeriod.today:
        return dt.year == now.year &&
            dt.month == now.month &&
            dt.day == now.day;
      case ReportPeriod.week:
        final startOfWeek = DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: now.weekday - 1));
        return !dt.isBefore(startOfWeek);
      case ReportPeriod.month:
        return dt.year == now.year && dt.month == now.month;
    }
  }

  String _periodLabel() {
    final s = widget.store.s;
    switch (_period) {
      case ReportPeriod.all:
        return s.periodAll;
      case ReportPeriod.month:
        return s.periodMonth;
      case ReportPeriod.week:
        return s.periodWeek;
      case ReportPeriod.today:
        return s.periodToday;
    }
  }

  Future<void> _copyText(String text, String snackMsg) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(snackMsg)),
    );
  }

  Future<void> _exportPdf(
    List<PettyCashTransaction> txs,
    List<KasbonRecord> kbs,
  ) async {
    setState(() => _isGeneratingPdf = true);
    try {
      await Printing.layoutPdf(
        name: 'Rekap_Petty_Cash.pdf',
        onLayout: (_) => PdfReportService.buildReportPdf(
          store: widget.store,
          transactions: txs,
          kasbons: kbs,
          periodLabel: _periodLabel(),
        ),
      );
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final store = widget.store;
    final s = store.s;

    final baseTx = store.transactionsForPocket(_selectedPocketId);
    final baseKasbon = store.kasbonsForPocket(_selectedPocketId);
    final filteredTx =
        baseTx.where((t) => _matchesPeriod(t.createdAt)).toList();
    final filteredKasbon =
        baseKasbon.where((k) => _matchesPeriod(k.createdAt)).toList();

    final totalIn = filteredTx
        .where((t) => t.type == TransactionType.topUp)
        .fold(0, (sum, t) => sum + t.amount);
    final totalOut = filteredTx
        .where((t) => t.type == TransactionType.expense)
        .fold(0, (sum, t) => sum + t.amount);

    final waText = store.buildWhatsAppSummary(
      txList: filteredTx,
      kasbonList: filteredKasbon,
      periodLabel: _periodLabel(),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Text(s.reportTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),

        // Filter Periode
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: Text(s.periodAll),
                selected: _period == ReportPeriod.all,
                onSelected: (_) => setState(() => _period = ReportPeriod.all),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text(s.periodMonth),
                selected: _period == ReportPeriod.month,
                onSelected: (_) =>
                    setState(() => _period = ReportPeriod.month),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text(s.periodWeek),
                selected: _period == ReportPeriod.week,
                onSelected: (_) => setState(() => _period = ReportPeriod.week),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text(s.periodToday),
                selected: _period == ReportPeriod.today,
                onSelected: (_) =>
                    setState(() => _period = ReportPeriod.today),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String?>(
          initialValue: _selectedPocketId,
          decoration: InputDecoration(
            labelText: s.selectCardLabel,
            isDense: true,
            border: const OutlineInputBorder(),
          ),
          items: [
            DropdownMenuItem<String?>(
              value: null,
              child: Text(s.allCards),
            ),
            ...store.pockets.map(
              (p) => DropdownMenuItem<String?>(
                value: p.id,
                child: Text(p.name),
              ),
            ),
          ],
          onChanged: (val) => setState(() => _selectedPocketId = val),
        ),
        const SizedBox(height: 14),

        // Ringkasan Angka Periode
        Card(
          elevation: 0,
          color: colors.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _SummaryLine(
                  label: s.officeCashTitle,
                  value: formatRupiah(store.officeCashBalance),
                  bold: true,
                ),
                const Divider(height: 18),
                _SummaryLine(
                  label: '${s.receiveCash} (${_periodLabel()})',
                  value: formatRupiah(totalIn),
                ),
                const SizedBox(height: 6),
                _SummaryLine(
                  label: '${s.expense} (${_periodLabel()})',
                  value: formatRupiah(totalOut),
                ),
                const SizedBox(height: 6),
                _SummaryLine(
                  label: s.teamCashTitle,
                  value: formatRupiah(store.activeKasbonTotal),
                ),
                const SizedBox(height: 6),
                _SummaryLine(
                  label: s.personalAdvanceTitle,
                  value: formatRupiah(store.unreimbursedPersonalTotal),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Output 1: WhatsApp
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.green.shade100,
                      foregroundColor: Colors.green.shade800,
                      child: const Icon(Icons.chat_outlined),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'WhatsApp (WA)',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    waText,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () => _copyText(
                    waText,
                    s.isEn
                        ? 'WhatsApp summary copied!'
                        : 'Rekap WhatsApp disalin! Siap ditempel ke chat.',
                  ),
                  icon: const Icon(Icons.copy),
                  label: Text(s.exportWa),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Output 2: Excel / Sheet
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.teal.shade100,
                      foregroundColor: Colors.teal.shade800,
                      child: const Icon(Icons.table_chart_outlined),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Excel / Google Sheets',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FilledButton.tonalIcon(
                  onPressed: () => _copyText(
                    store.buildTsvReport(
                      txList: filteredTx,
                      kasbonList: filteredKasbon,
                    ),
                    s.isEn
                        ? 'Table copied! Paste directly into Excel or Google Sheets.'
                        : 'Tabel disalin! Tempel langsung di Excel / Google Sheets (otomatis rapi per kolom).',
                  ),
                  icon: const Icon(Icons.grid_on_outlined),
                  label: Text(s.exportExcel),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: widget.onOpenBackup,
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: Text(s.menuBackup),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Output 3: PDF
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.red.shade100,
                      foregroundColor: Colors.red.shade800,
                      child: const Icon(Icons.picture_as_pdf_outlined),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'PDF',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: _isGeneratingPdf
                      ? null
                      : () => _exportPdf(filteredTx, filteredKasbon),
                  icon: _isGeneratingPdf
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf),
                  label: Text(s.exportPdf),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style.copyWith(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
