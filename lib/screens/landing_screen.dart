import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/google_sheets_service.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({
    super.key,
    required this.googleService,
    required this.onSignedInGoogle,
    required this.onContinueLocal,
  });

  final GoogleSheetsService googleService;
  final ValueChanged<GoogleSignInAccount> onSignedInGoogle;
  final VoidCallback onContinueLocal;

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final _webClientCtrl = TextEditingController();
  bool _isBusy = false;
  bool _showWebClientInput = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSavedClientId();
  }

  @override
  void dispose() {
    _webClientCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSavedClientId() async {
    final cfg = await widget.googleService.loadConfig();
    if (!mounted) return;
    _webClientCtrl.text = cfg.webClientId;
  }

  Future<void> _loginWithGoogle() async {
    if (kIsWeb && _webClientCtrl.text.trim().isEmpty) {
      setState(() {
        _showWebClientInput = true;
        _error =
            'Untuk login Google di browser, isi Web Client ID Google Cloud dulu atau gunakan Mode Lokal.';
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      final cfg = await widget.googleService.loadConfig();
      await widget.googleService.saveConfig(
        webClientId: _webClientCtrl.text,
        spreadsheetId: cfg.spreadsheetId,
      );
      final account = await widget.googleService.signIn(
        webClientId: _webClientCtrl.text,
      );
      if (!mounted) return;
      if (account != null) {
        widget.onSignedInGoogle(account);
      } else {
        setState(() => _error = 'Login Google dibatalkan.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Gagal login Google: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _continueLocal() async {
    await widget.googleService.setLocalMode(true);
    widget.onContinueLocal();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 36,
                      backgroundColor: colors.primaryContainer,
                      foregroundColor: colors.onPrimaryContainer,
                      child: const Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 36,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Petty Cash & Kasbon Kantor',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Data utama tersimpan aman di HP-mu. Google Sheets & Drive siap sebagai backup dan berbagi laporan.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _FeatureRow(
                    icon: Icons.smartphone,
                    title: 'Core Offline di HP',
                    subtitle:
                        'Pencatatan cepat kapan saja tanpa harus menunggu internet.',
                  ),
                  const SizedBox(height: 12),
                  _FeatureRow(
                    icon: Icons.pie_chart_outline,
                    title: 'Uang Kantor & Pribadi Terpisah',
                    subtitle:
                        'Pantau Kas Kantor, Kasbon Tim, dan Talangan Pribadi dengan jelas.',
                  ),
                  const SizedBox(height: 12),
                  _FeatureRow(
                    icon: Icons.cloud_upload_outlined,
                    title: 'Backup & Share ke Google Sheets',
                    subtitle:
                        'Cadangkan data & foto nota ke Google Drive dan bagikan ke finance.',
                  ),
                  const SizedBox(height: 28),
                  if (kIsWeb && _showWebClientInput) ...[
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
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.errorContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _error!,
                        style: TextStyle(color: colors.onErrorContainer),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  FilledButton.icon(
                    onPressed: _isBusy ? null : _loginWithGoogle,
                    icon: _isBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.login),
                    label: const Text('Masuk dengan Google'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _isBusy ? null : _continueLocal,
                    icon: const Icon(Icons.phone_android),
                    label: const Text('Lanjut Mode Lokal (Simpan di HP)'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: colors.secondaryContainer,
          foregroundColor: colors.onSecondaryContainer,
          child: Icon(icon, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
