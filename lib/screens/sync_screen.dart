import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../data/petty_cash_store.dart';
import '../services/google_sheets_service.dart';
import '../utils/formatters.dart';

class SyncScreen extends StatefulWidget {
  const SyncScreen({super.key, required this.store});

  final PettyCashStore store;

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  final GoogleSheetsService _service = GoogleSheetsService();
  final _webClientCtrl = TextEditingController();
  final _sheetIdCtrl = TextEditingController();

  GoogleSignInAccount? _account;
  DateTime? _lastSyncedAt;
  bool _isBusy = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  @override
  void dispose() {
    _webClientCtrl.dispose();
    _sheetIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadConfig() async {
    final cfg = await _service.loadConfig();
    if (!mounted) return;
    setState(() {
      _webClientCtrl.text = cfg.webClientId;
      _sheetIdCtrl.text = cfg.spreadsheetId;
      _lastSyncedAt = cfg.lastSyncedAt;
    });
  }

  Future<void> _handleSignIn() async {
    setState(() {
      _isBusy = true;
      _statusMessage = null;
    });
    try {
      await _service.saveConfig(
        webClientId: _webClientCtrl.text,
        spreadsheetId: _sheetIdCtrl.text,
      );
      final acc = await _service.signIn(webClientId: _webClientCtrl.text);
      if (!mounted) return;
      setState(() {
        _account = acc;
        _statusMessage =
            acc == null ? 'Login dibatalkan.' : 'Terhubung: ${acc.email}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusMessage = 'Gagal login: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _handleSync() async {
    final acc = _account;
    if (acc == null) return;
    setState(() {
      _isBusy = true;
      _statusMessage = 'Mengunggah data & nota ke Google Drive...';
    });
    try {
      await _service.saveConfig(
        webClientId: _webClientCtrl.text,
        spreadsheetId: _sheetIdCtrl.text,
      );
      final sheetId = await _service.syncToGoogle(
        store: widget.store,
        account: acc,
      );
      final cfg = await _service.loadConfig();
      if (!mounted) return;
      setState(() {
        _sheetIdCtrl.text = sheetId;
        _lastSyncedAt = cfg.lastSyncedAt;
        _statusMessage =
            'Berhasil sync ke Google Sheets! ID Spreadsheet: $sheetId';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusMessage = 'Gagal sync: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _copyCsv() async {
    final csv = widget.store.buildCsvReport();
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Data CSV disalin! Bisa langsung ditempel (Paste) di Google Sheets / Excel.',
        ),
      ),
    );
  }

  Future<void> _copySheetUrl() async {
    final id = _sheetIdCtrl.text.trim();
    if (id.isEmpty) return;
    final url = 'https://docs.google.com/spreadsheets/d/$id';
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Link disalin: $url')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Text(
          'Sync Google Drive & Sheets',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Text(
          'Simpan catatan ke file Google Spreadsheet di Google Drive-mu (4 tab: Ringkasan, Mutasi_Kas, Kasbon_Tim, Talangan_Pribadi) beserta foto nota.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (kIsWeb) ...[
                  TextField(
                    controller: _webClientCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Google Web Client ID (khusus preview Web)',
                      hintText: 'xxxx.apps.googleusercontent.com',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _sheetIdCtrl,
                  decoration: InputDecoration(
                    labelText: 'Spreadsheet ID (kosongkan untuk buat baru)',
                    border: const OutlineInputBorder(),
                    suffixIcon: _sheetIdCtrl.text.trim().isNotEmpty
                        ? IconButton(
                            onPressed: _copySheetUrl,
                            icon: const Icon(Icons.copy),
                            tooltip: 'Salin Link Google Sheets',
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                if (_lastSyncedAt != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      'Terakhir sync: ${formatShortDate(_lastSyncedAt!)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                if (_account == null)
                  FilledButton.icon(
                    onPressed: _isBusy ? null : _handleSignIn,
                    icon: const Icon(Icons.login),
                    label: const Text('Hubungkan Akun Google'),
                  )
                else ...[
                  Text(
                    'Akun aktif: ${_account!.email}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _isBusy ? null : _handleSync,
                    icon: const Icon(Icons.cloud_upload_outlined),
                    label: const Text('Sync ke Google Sheets Sekarang'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _isBusy
                        ? null
                        : () async {
                            await _service.signOut();
                            if (!mounted) return;
                            setState(() {
                              _account = null;
                              _statusMessage = 'Akun Google diputus.';
                            });
                          },
                    child: const Text('Ganti / Putus Akun Google'),
                  ),
                ],
                if (_statusMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _statusMessage!,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Export Cepat (Tanpa Setup Google Cloud)',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Salin seluruh data transaksi & kasbon dalam format CSV untuk langsung ditempel ke Google Sheets atau Excel.',
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: _copyCsv,
                  icon: const Icon(Icons.table_chart_outlined),
                  label: const Text('Salin CSV ke Clipboard'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
