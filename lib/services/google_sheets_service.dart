import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/petty_cash_store.dart';
import '../models/petty_cash_models.dart';
import '../utils/formatters.dart';

class _GoogleAuthClient extends http.BaseClient {
  _GoogleAuthClient(this._headers);

  final Map<String, String> _headers;
  final http.Client _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _inner.send(request);
  }
}

class GoogleSyncConfig {
  const GoogleSyncConfig({
    this.webClientId = '',
    this.spreadsheetId = '',
    this.driveFolderId = '',
    this.lastSyncedAt,
  });

  final String webClientId;
  final String spreadsheetId;
  final String driveFolderId;
  final DateTime? lastSyncedAt;
}

class GoogleSheetsService {
  static const defaultWebClientId =
      '668511139244-1mh9btqbi44l1qgnk8mju97735uimfoo.apps.googleusercontent.com';

  static const _webClientIdKey = 'google_web_client_id';
  static const _spreadsheetIdKey = 'google_spreadsheet_id';
  static const _driveFolderIdKey = 'google_drive_folder_id';
  static const _lastSyncKey = 'google_last_sync_at';
  static const _localModeKey = 'petty_cash_local_mode';

  static const _scopes = [
    sheets.SheetsApi.spreadsheetsScope,
    drive.DriveApi.driveFileScope,
  ];

  GoogleSignIn? _signIn;

  Future<GoogleSyncConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final lastRaw = prefs.getString(_lastSyncKey);
    final savedClientId = prefs.getString(_webClientIdKey) ?? '';
    return GoogleSyncConfig(
      webClientId:
          savedClientId.isNotEmpty ? savedClientId : defaultWebClientId,
      spreadsheetId: prefs.getString(_spreadsheetIdKey) ?? '',
      driveFolderId: prefs.getString(_driveFolderIdKey) ?? '',
      lastSyncedAt: lastRaw != null ? DateTime.tryParse(lastRaw) : null,
    );
  }

  Future<void> saveConfig({
    required String webClientId,
    required String spreadsheetId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_webClientIdKey, webClientId.trim());
    await prefs.setString(_spreadsheetIdKey, spreadsheetId.trim());
  }

  GoogleSignIn _getSignIn(String webClientId) {
    if (_signIn != null) return _signIn!;
    _signIn = GoogleSignIn(
      clientId: kIsWeb && webClientId.isNotEmpty ? webClientId : null,
      scopes: _scopes,
    );
    return _signIn!;
  }

  Future<bool> isLocalMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_localModeKey) ?? false;
  }

  Future<void> setLocalMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_localModeKey, value);
  }

  Future<GoogleSignInAccount?> signInSilently() async {
    try {
      final cfg = await loadConfig();
      if (kIsWeb && cfg.webClientId.isEmpty) return null;
      final client = _getSignIn(cfg.webClientId);
      return await client.signInSilently().timeout(
            const Duration(seconds: 1),
            onTimeout: () => null,
          );
    } catch (_) {
      return null;
    }
  }

  Future<GoogleSignInAccount?> signIn({required String webClientId}) async {
    if (kIsWeb && webClientId.trim().isEmpty) {
      throw StateError(
        'Untuk login Google di browser, isi Web Client ID Google Cloud terlebih dahulu (atau pilih Mode Lokal HP).',
      );
    }
    _signIn = null;
    final client = _getSignIn(webClientId.trim());
    final account = await client.signIn();
    if (account != null) {
      await setLocalMode(false);
    }
    return account;
  }

  Future<void> signOut() async {
    try {
      await _signIn?.signOut();
    } catch (_) {}
    await setLocalMode(false);
  }

  Future<String> syncToGoogle({
    required PettyCashStore store,
    required GoogleSignInAccount account,
  }) async {
    final headers = await account.authHeaders;
    final authClient = _GoogleAuthClient(headers);
    final sheetsApi = sheets.SheetsApi(authClient);
    final driveApi = drive.DriveApi(authClient);
    final prefs = await SharedPreferences.getInstance();

    var folderId = prefs.getString(_driveFolderIdKey) ?? '';
    if (folderId.isEmpty) {
      final folder = drive.File(
        name: 'PettyCash_Kantor_Nota',
        mimeType: 'application/vnd.google-apps.folder',
      );
      final createdFolder = await driveApi.files.create(folder, $fields: 'id');
      folderId = createdFolder.id ?? '';
      if (folderId.isNotEmpty) {
        await prefs.setString(_driveFolderIdKey, folderId);
      }
    }

    // Upload nota yang belum punya link Google Drive
    for (final tx in store.transactions) {
      if (tx.receiptPath != null &&
          tx.receiptPath!.isNotEmpty &&
          (tx.receiptDriveUrl == null || tx.receiptDriveUrl!.isEmpty)) {
        try {
          final bytes = await XFile(tx.receiptPath!).readAsBytes();
          final fileMeta = drive.File(
            name: 'nota_${tx.id}.jpg',
            parents: folderId.isNotEmpty ? [folderId] : null,
          );
          final uploaded = await driveApi.files.create(
            fileMeta,
            uploadMedia: drive.Media(Stream.value(bytes), bytes.length),
            $fields: 'id,webViewLink',
          );
          if (uploaded.webViewLink != null) {
            await store.updateTransactionDriveUrl(tx.id, uploaded.webViewLink!);
          }
        } catch (_) {
          // Lewati jika file lokal sudah tidak tersedia
        }
      }
    }

    var spreadsheetId = prefs.getString(_spreadsheetIdKey) ?? '';
    if (spreadsheetId.isEmpty) {
      final spreadsheet = sheets.Spreadsheet(
        properties: sheets.SpreadsheetProperties(
          title: 'Catatan_PettyCash_Kantor',
        ),
        sheets: [
          sheets.Sheet(properties: sheets.SheetProperties(title: 'Ringkasan')),
          sheets.Sheet(properties: sheets.SheetProperties(title: 'Mutasi_Kas')),
          sheets.Sheet(properties: sheets.SheetProperties(title: 'Kasbon_Tim')),
          sheets.Sheet(
            properties: sheets.SheetProperties(title: 'Talangan_Pribadi'),
          ),
        ],
      );
      final created = await sheetsApi.spreadsheets.create(spreadsheet);
      spreadsheetId = created.spreadsheetId ?? '';
      await prefs.setString(_spreadsheetIdKey, spreadsheetId);
    }

    await _writeTab(sheetsApi, spreadsheetId, 'Ringkasan', [
      ['Ringkasan Petty Cash Kantor', 'Nilai'],
      ['Terakhir Sync', formatShortDate(DateTime.now())],
      ['Kas Kantor di Tanganmu', store.officeCashBalance],
      ['Uang di Tim (Kasbon Aktif)', store.activeKasbonTotal],
      ['Sisa Kasbon Belum Kembali', store.pendingKasbonChangeTotal],
      ['Talangan Pribadi Belum Diganti', store.unreimbursedPersonalTotal],
      ['Total Dana Masuk dari Kantor', store.totalTopUp],
      ['Total Pengeluaran Langsung', store.totalDirectExpense],
    ]);

    await _writeTab(sheetsApi, spreadsheetId, 'Mutasi_Kas', [
      [
        'ID',
        'Tanggal',
        'Jenis',
        'Sumber Dana',
        'Dari',
        'Kategori',
        'Nominal',
        'Keterangan',
        'Status',
        'Link Foto Nota',
      ],
      ...store.transactions.map((tx) => [
            tx.id,
            formatShortDate(tx.createdAt),
            tx.type.name,
            tx.fundingSource == FundingSource.officeCash
                ? 'Kas Kantor'
                : 'Uang Pribadi',
            tx.receivedFrom ?? '',
            tx.category,
            tx.amount,
            tx.note,
            tx.isDraft ? 'Draft' : 'Selesai',
            tx.receiptDriveUrl ?? '',
          ]),
    ]);

    await _writeTab(sheetsApi, spreadsheetId, 'Kasbon_Tim', [
      [
        'ID Kasbon',
        'Tanggal Beri',
        'Email Anggota',
        'Nama',
        'Keperluan',
        'Nominal Awal',
        'Status',
        'Total Belanja Nota',
        'Sisa Uang',
        'Kembalian Diterima',
      ],
      ...store.kasbons.map((kb) => [
            kb.id,
            formatShortDate(kb.createdAt),
            kb.memberEmail,
            kb.memberName,
            kb.purpose,
            kb.initialAmount,
            kb.status == KasbonStatus.active ? 'Berjalan' : 'Selesai',
            kb.spentAmount,
            kb.returnedAmount,
            kb.isChangeReturned ? 'Ya' : 'Belum',
          ]),
    ]);

    final personalList = store.transactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              t.fundingSource == FundingSource.personalCash,
        )
        .toList();

    await _writeTab(sheetsApi, spreadsheetId, 'Talangan_Pribadi', [
      ['Tanggal', 'Kategori', 'Keperluan', 'Nominal', 'Status Reimburse'],
      ...personalList.map((tx) => [
            formatShortDate(tx.createdAt),
            tx.category,
            tx.note,
            tx.amount,
            tx.isReimbursed ? 'Sudah Diganti' : 'Belum Diganti',
          ]),
    ]);

    await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());
    return spreadsheetId;
  }

  Future<void> _writeTab(
    sheets.SheetsApi api,
    String spreadsheetId,
    String tabName,
    List<List<Object>> rows,
  ) async {
    await api.spreadsheets.values.clear(
      sheets.ClearValuesRequest(),
      spreadsheetId,
      '$tabName!A:Z',
    );
    await api.spreadsheets.values.update(
      sheets.ValueRange(values: rows),
      spreadsheetId,
      '$tabName!A1',
      valueInputOption: 'USER_ENTERED',
    );
  }
}
