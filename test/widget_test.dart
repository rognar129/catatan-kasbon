import 'package:catatan_kasbon/data/petty_cash_store.dart';
import 'package:catatan_kasbon/l10n/app_strings.dart';
import 'package:catatan_kasbon/main.dart';
import 'package:catatan_kasbon/models/petty_cash_models.dart';
import 'package:catatan_kasbon/services/pdf_report_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Landing page opens and enters HomeShell via local mode', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CatatanKasbonApp());
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Petty Cash Management'), findsOneWidget);
    final localBtn = find.text('Lanjut Mode Lokal (Simpan di HP)');
    expect(find.text('Masuk dengan Google'), findsOneWidget);
    expect(localBtn, findsOneWidget);

    await tester.ensureVisible(localBtn);
    await tester.pumpAndSettle();
    await tester.tap(localBtn);
    await tester.pumpAndSettle();

    expect(find.text('Petty Cash Management'), findsOneWidget);
    expect(find.text('Kas Kantor di Tanganmu'), findsOneWidget);
    expect(find.text('Uang di Tim'), findsOneWidget);
    expect(find.text('Talangan Pribadi'), findsOneWidget);
  });

  test('PettyCashStore tracks categories, language, and email-based kasbon',
      () async {
    final store = PettyCashStore();
    await store.load();

    // Language switch
    expect(store.language, AppLanguage.id);
    await store.setLanguage(AppLanguage.en);
    expect(store.s.receiveCash, 'Receive');

    // Category CRUD
    await store.addCategory('Parkir');
    expect(store.categories, contains('Parkir'));
    await store.removeCategory('Parkir');
    expect(store.categories, isNot(contains('Parkir')));

    // Top-up with receivedFrom
    await store.addTopUp(
      amount: 1000000,
      receivedFrom: 'Finance',
      note: 'Drop kas',
    );
    expect(store.officeCashBalance, 1000000);
    expect(store.transactions.first.receivedFrom, 'Finance');

    // Direct expense & personal advance
    await store.addDirectExpense(
      amount: 100000,
      fundingSource: FundingSource.officeCash,
      category: 'ATK',
      note: 'Kertas',
    );
    await store.addDirectExpense(
      amount: 50000,
      fundingSource: FundingSource.personalCash,
      category: 'Konsumsi',
      note: 'Snack',
    );
    expect(store.officeCashBalance, 900000);
    expect(store.unreimbursedPersonalTotal, 50000);

    // Email-based Kasbon + multiple progressive usages (no auto-return)
    await store.addKasbon(
      memberEmail: 'budi@kantor.com',
      memberName: 'Budi',
      amount: 200000,
      purpose: 'Beli kabel',
    );
    expect(store.officeCashBalance, 700000);
    expect(store.activeKasbonTotal, 200000);

    final kasbonId = store.activeKasbons.first.id;
    await store.addKasbonUsage(
      kasbonId: kasbonId,
      item: KasbonUsageItem(
        id: 'u1',
        amount: 100000,
        category: 'Perlengkapan',
        note: 'Kabel LAN',
        usedAt: DateTime.now(),
      ),
    );
    await store.addKasbonUsage(
      kasbonId: kasbonId,
      item: KasbonUsageItem(
        id: 'u2',
        amount: 50000,
        category: 'ATK',
        note: 'Lakban',
        usedAt: DateTime.now(),
      ),
    );
    // Still active, funds not auto-returned to officeCashBalance yet!
    expect(store.activeKasbons.length, 1);
    expect(store.officeCashBalance, 700000);
    expect(store.activeKasbonTotal, 50000);

    await store.settleKasbon(
      kasbonId: kasbonId,
      spentAmount: 150000,
      isChangeReturned: true,
      usages: store.getKasbonById(kasbonId)!.usages,
    );
    expect(store.activeKasbonTotal, 0);
    expect(store.officeCashBalance, 750000);
    expect(store.getKasbonById(kasbonId)?.usages.length, 2);

    // Cash opname + draft completion + CSV/WhatsApp report
    await store.applyCashOpnameAdjustment(physicalAmount: 700000, asDraft: true);
    expect(store.officeCashBalance, 700000);
    expect(store.draftTransactions.length, 1);

    final draft = store.draftTransactions.first;
    await store.completeDraftTransaction(
      txId: draft.id,
      amount: 50000,
      category: 'Kurir / Ongkir',
      note: 'Ongkir dokumen',
      fundingSource: FundingSource.officeCash,
    );
    expect(store.draftTransactions, isEmpty);
    expect(store.buildCsvReport(), contains('Ongkir dokumen'));
    expect(store.buildTsvReport(), contains('Ongkir dokumen'));
    expect(
      store.buildWhatsAppSummary(),
      contains('PETTY CASH MANAGEMENT REPORT'),
    );

    final pdfBytes = await PdfReportService.buildReportPdf(
      store: store,
      transactions: store.transactions,
      kasbons: store.kasbons,
      periodLabel: 'Semua',
    );
    expect(pdfBytes, isNotEmpty);

    // CRUD Kasbon: update & delete
    await store.addKasbon(
      memberEmail: 'andi@kantor.com',
      amount: 100000,
      purpose: 'Beli bensin',
    );
    expect(store.officeCashBalance, 600000);
    final andiId = store.activeKasbons.first.id;
    await store.updateKasbon(
      kasbonId: andiId,
      memberEmail: 'andi@kantor.com',
      initialAmount: 150000,
      purpose: 'Beli bensin & tol',
    );
    expect(store.officeCashBalance, 550000);
    await store.deleteKasbon(andiId);
    expect(store.officeCashBalance, 700000);
    expect(store.activeKasbons, isEmpty);

    // Custom PocketCard + Transfer (EO Go To Jungle simulation)
    expect(store.pockets.length, 3);
    final jungleCard = await store.addPocket(
      name: 'Event Go To Jungle (Bank)',
      type: PocketType.cashWallet,
      colorValue: 0xFF2E7D32,
    );
    expect(store.pockets.length, 4);

    await store.addTopUp(
      amount: 10000000,
      pocketId: jungleCard.id,
      receivedFrom: 'Klien Party',
      note: 'Budget Go To Jungle',
    );
    expect(store.getPocketBalance(jungleCard), 10000000);

    await store.addTransfer(
      fromPocketId: jungleCard.id,
      toPocketId: PocketCard.defaultOfficeCashId,
      amount: 4000000,
      note: 'Tarik tunai lokasi',
    );
    expect(store.getPocketBalance(jungleCard), 6000000);
    expect(store.officeCashBalance, 4700000);
    expect(store.transactionsForPocket(jungleCard.id).length, 2);

    // Default cards can also be deleted when unused
    SharedPreferences.setMockInitialValues({});
    final freshStore = PettyCashStore();
    await freshStore.load();
    final deletedDefault = await freshStore.deletePocket(
      PocketCard.defaultPersonalAdvanceId,
    );
    expect(deletedDefault, isTrue);
    expect(freshStore.pockets.length, 2);
  });
}
