import 'package:catatan_kasbon/data/petty_cash_store.dart';
import 'package:catatan_kasbon/main.dart';
import 'package:catatan_kasbon/models/petty_cash_models.dart';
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

    final localBtn = find.text('Lanjut Mode Lokal (Simpan di HP)');
    expect(find.text('Masuk dengan Google'), findsOneWidget);
    expect(localBtn, findsOneWidget);

    await tester.ensureVisible(localBtn);
    await tester.pumpAndSettle();
    await tester.tap(localBtn);
    await tester.pumpAndSettle();

    expect(find.text('Petty Cash Kantor'), findsOneWidget);
    expect(find.text('Kas Kantor di Tanganmu'), findsOneWidget);
    expect(find.text('Uang di Tim'), findsOneWidget);
    expect(find.text('Talangan Pribadi'), findsOneWidget);
  });

  test('PettyCashStore tracks office cash, kasbon, and personal advance', () async {
    final store = PettyCashStore();
    await store.load();

    await store.addTopUp(amount: 1000000, note: 'Drop kas');
    expect(store.officeCashBalance, 1000000);

    await store.addDirectExpense(
      amount: 100000,
      fundingSource: FundingSource.officeCash,
      category: 'ATK',
      note: 'Kertas',
    );
    expect(store.officeCashBalance, 900000);

    await store.addDirectExpense(
      amount: 50000,
      fundingSource: FundingSource.personalCash,
      category: 'Konsumsi',
      note: 'Snack',
    );
    expect(store.officeCashBalance, 900000);
    expect(store.unreimbursedPersonalTotal, 50000);

    await store.addKasbon(
      memberName: 'Budi',
      amount: 200000,
      purpose: 'Beli kabel',
    );
    expect(store.officeCashBalance, 700000);
    expect(store.activeKasbonTotal, 200000);

    final kasbonId = store.activeKasbons.first.id;
    await store.settleKasbon(
      kasbonId: kasbonId,
      spentAmount: 150000,
      isChangeReturned: true,
    );
    expect(store.activeKasbonTotal, 0);
    expect(store.officeCashBalance, 750000);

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
    expect(store.buildWhatsAppSummary(), contains('LAPORAN PETTY CASH KANTOR'));

    // CRUD Kasbon: update & delete
    await store.addKasbon(
      memberName: 'Andi',
      amount: 100000,
      purpose: 'Beli bensin',
    );
    expect(store.officeCashBalance, 600000);
    final andiId = store.activeKasbons.first.id;
    await store.updateKasbon(
      kasbonId: andiId,
      memberName: 'Andi',
      initialAmount: 150000,
      purpose: 'Beli bensin & tol',
    );
    expect(store.officeCashBalance, 550000);
    await store.deleteKasbon(andiId);
    expect(store.officeCashBalance, 700000);
    expect(store.activeKasbons, isEmpty);
  });
}
