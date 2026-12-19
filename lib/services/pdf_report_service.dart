import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../data/petty_cash_store.dart';
import '../models/petty_cash_models.dart';
import '../utils/formatters.dart';

class PdfReportService {
  static Future<Uint8List> buildReportPdf({
    required PettyCashStore store,
    required List<PettyCashTransaction> transactions,
    required List<KasbonRecord> kasbons,
    required String periodLabel,
  }) async {
    final doc = pw.Document();

    final totalIn = transactions
        .where((t) => t.type == TransactionType.topUp)
        .fold(0, (s, t) => s + t.amount);
    final totalOut = transactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0, (s, t) => s + t.amount);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Text(
            'PETTY CASH MANAGEMENT REPORT',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Periode: $periodLabel  |  Dicetak: ${formatShortDate(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          ),
          pw.Divider(height: 20),

          // Summary Box
          pw.TableHelper.fromTextArray(
            headers: ['Ringkasan Saldo', 'Nominal'],
            data: [
              ['Kas Kantor di Tangan', formatRupiah(store.officeCashBalance)],
              ['Uang di Tim (Kasbon Aktif)', formatRupiah(store.activeKasbonTotal)],
              [
                'Talangan Pribadi (Belum Diganti)',
                formatRupiah(store.unreimbursedPersonalTotal),
              ],
              ['Total Terima Cash (Periode)', formatRupiah(totalIn)],
              ['Total Belanja Langsung (Periode)', formatRupiah(totalOut)],
            ],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal50),
            cellPadding: const pw.EdgeInsets.all(6),
          ),
          pw.SizedBox(height: 18),

          pw.Text(
            'Mutasi Transaksi (${transactions.length})',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (transactions.isEmpty)
            pw.Text('Tidak ada transaksi pada periode ini.')
          else
            pw.TableHelper.fromTextArray(
              headers: ['Waktu', 'Kategori', 'Sumber', 'Keterangan', 'Nominal'],
              data: transactions
                  .map(
                    (tx) => [
                      formatShortDate(tx.createdAt),
                      tx.category,
                      tx.fundingSource == FundingSource.officeCash
                          ? 'Kas Kantor'
                          : 'Pribadi',
                      tx.receivedFrom != null && tx.receivedFrom!.isNotEmpty
                          ? '${tx.note} (Dari: ${tx.receivedFrom})'
                          : tx.note,
                      formatRupiah(tx.amount),
                    ],
                  )
                  .toList(),
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              cellPadding: const pw.EdgeInsets.all(5),
            ),

          if (kasbons.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Kasbon Tim (${kasbons.length})',
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: [
                'Waktu',
                'Email / Tim',
                'Keperluan',
                'Diberikan',
                'Terpakai',
                'Sisa',
                'Status',
              ],
              data: kasbons
                  .map(
                    (kb) => [
                      formatShortDate(kb.createdAt),
                      kb.displayTarget,
                      kb.purpose,
                      formatRupiah(kb.initialAmount),
                      formatRupiah(kb.totalUsed),
                      formatRupiah(kb.remainingWithMember),
                      kb.status == KasbonStatus.active ? 'Berjalan' : 'Selesai',
                    ],
                  )
                  .toList(),
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              cellPadding: const pw.EdgeInsets.all(5),
            ),
          ],
        ],
      ),
    );

    return doc.save();
  }
}
