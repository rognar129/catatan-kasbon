import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../data/petty_cash_store.dart';
import '../services/google_sheets_service.dart';
import '../utils/formatters.dart';

class SyncScreen extends StatefulWidget {
  const SyncScreen({
    super.key,
    required this.store,
    required this.googleService,
    required this.account,
    required this.onAccountChanged,
    required this.onLogoutToLanding,
  });

  final PettyCashStore store;
  final GoogleSheetsService googleService;
  final GoogleSignInAccount? account;
  final ValueChanged<GoogleSignInAccount?> onAccountChanged;
  final VoidCallback onLogoutToLanding;

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  final _webClientCtrl = TextEditingController();
  final _sheetIdCtrl = TextEditingController();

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
    final cfg = await widget.googleService.loadConfig();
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
      await widget.googleService.saveConfig(
        webClientId: _webClientCtrl.text,
        spreadsheetId: _sheetIdCtrl.text,
      );
      final acc = await widget.googleService.signIn(
        webClientId: _webClientCtrl.text,
      );
      if (!mounted) return;
      widget.onAccountChanged(acc);
      setState(() {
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

  Future<void> _handleBackup() async {
    final acc = widget.account;
    if (acc == null) return;
    setState(() {
      _isBusy = true;
      _statusMessage = 'Mencadangkan data & foto nota ke Google Drive...';
    });
    try {
      await widget.googleService.saveConfig(
        webClientId: _webClientCtrl.text,
        spreadsheetId: _sheetIdCtrl.text,
      );
      final sheetId = await widget.googleService.syncToGoogle(
        store: widget.store,
        account: acc,
      );
      final cfg = await widget.googleService.loadConfig();
      if (!mounted) return;
      setState(() {
        _sheetIdCtrl.text = sheetId;
        _lastSyncedAt = cfg.lastSyncedAt;
        _statusMessage =
            'Backup berhasil! Google Sheets siap dibuka & dibagikan.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusMessage = 'Gagal backup: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _copyText(String text, String snackMessage) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(snackMessage)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final sheetId = _sheetIdCtrl.text.trim();
    final acc = widget.account;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Card(
          elevation: 0,
          color: colors.primaryContainer,
          child: ListTile(
            leading: Icon(Icons.smartphone, color: colors.onPrimaryContainer),
            title: Text(
              'Core Data Tersimpan di HP',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: colors.onPrimaryContainer,
              ),
            ),
            subtitle: Text(
              'Semua transaksi aman di perangkatmu. Google Sheets & Drive digunakan untuk backup dan berbagi laporan.',
              style: TextStyle(color: colors.onPrimaryContainer),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Backup ke Google Drive & Sheets',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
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
                      labelText: 'Google Web Client ID (khusus browser)',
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
                    suffixIcon: sheetId.isNotEmpty
                        ? IconButton(
                            onPressed: () => _copyText(
                              'https://docs.google.com/spreadsheets/d/$sheetId',
                              'Link Google Sheets disalin!',
                            ),
                            icon: const Icon(Icons.share),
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
                      'Backup terakhir: ${formatShortDate(_lastSyncedAt!)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                if (acc == null)
                  FilledButton.icon(
                    onPressed: _isBusy ? null : _handleSignIn,
                    icon: const Icon(Icons.login),
                    label: const Text('Hubungkan Akun Google untuk Backup'),
                  )
                else ...[
                  Text(
                    'Akun Google: ${acc.email}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _isBusy ? null : _handleBackup,
                    icon: const Icon(Icons.cloud_upload_outlined),
                    label: const Text('Backup Sekarang ke Google Sheets'),
                  ),
                  if (sheetId.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => _copyText(
                        'https://docs.google.com/spreadsheets/d/$sheetId',
                        'Link Google Sheets disalin, siap dibagikan!',
                      ),
                      icon: const Icon(Icons.share),
                      label: const Text('Bagikan Link Google Sheets'),
                    ),
                  ],
                ],
                if (_statusMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(_statusMessage!, style: theme.textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Bagikan Laporan Cepat (Share)',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => _copyText(
                    widget.store.buildWhatsAppSummary(),
                    'Ringkasan laporan disalin! Siap ditempel ke WhatsApp.',
                  ),
                  icon: const Icon(Icons.chat_outlined),
                  label: const Text('Salin Ringkasan untuk WhatsApp'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _copyText(
                    widget.store.buildCsvReport(),
                    'Data CSV disalin! Siap ditempel ke Google Sheets / Excel.',
                  ),
                  icon: const Icon(Icons.table_chart_outlined),
                  label: const Text('Salin Data CSV (Excel / Sheets)'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _isBusy ? null : widget.onLogoutToLanding,
          icon: const Icon(Icons.logout),
          label: Text(
            acc != null
                ? 'Keluar Akun Google (Kembali ke Landing Page)'
                : 'Kembali ke Landing Page',
          ),
        ),
      ],
    );
  }
}
