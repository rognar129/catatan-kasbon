import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../data/petty_cash_store.dart';
import '../l10n/app_strings.dart';
import '../services/google_sheets_service.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({
    super.key,
    required this.store,
    required this.googleService,
    required this.onSignedInGoogle,
    required this.onContinueLocal,
  });

  final PettyCashStore store;
  final GoogleSheetsService googleService;
  final ValueChanged<GoogleSignInAccount> onSignedInGoogle;
  final VoidCallback onContinueLocal;

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  bool _isBusy = false;
  String? _error;

  Future<void> _loginWithGoogle() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      final cfg = await widget.googleService.loadConfig();
      final clientId = cfg.webClientId.isNotEmpty
          ? cfg.webClientId
          : GoogleSheetsService.defaultWebClientId;
      await widget.googleService.saveConfig(
        webClientId: clientId,
        spreadsheetId: cfg.spreadsheetId,
      );
      final account = await widget.googleService.signIn(webClientId: clientId);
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

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final s = widget.store.s;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: SegmentedButton<AppLanguage>(
                  segments: const [
                    ButtonSegment(value: AppLanguage.id, label: Text('ID')),
                    ButtonSegment(value: AppLanguage.en, label: Text('EN')),
                  ],
                  selected: {widget.store.language},
                  onSelectionChanged: (val) =>
                      widget.store.setLanguage(val.first),
                ),
              ),
            ],
          ),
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
                        s.appTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.landingSubtitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _FeatureRow(
                        icon: Icons.smartphone,
                        title: s.landingFeature1Title,
                        subtitle: s.landingFeature1Sub,
                      ),
                      const SizedBox(height: 12),
                      _FeatureRow(
                        icon: Icons.pie_chart_outline,
                        title: s.landingFeature2Title,
                        subtitle: s.landingFeature2Sub,
                      ),
                      const SizedBox(height: 12),
                      _FeatureRow(
                        icon: Icons.cloud_upload_outlined,
                        title: s.landingFeature3Title,
                        subtitle: s.landingFeature3Sub,
                      ),
                      const SizedBox(height: 28),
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
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.login),
                        label: Text(s.signInGoogle),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _isBusy ? null : _continueLocal,
                        icon: const Icon(Icons.phone_android),
                        label: Text(s.continueLocal),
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
      },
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
