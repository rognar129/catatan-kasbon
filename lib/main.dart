import 'package:flutter/material.dart';
import '../data/petty_cash_store.dart';
import '../l10n/app_strings.dart';
import '../screens/dashboard_screen.dart';
import '../screens/history_screen.dart';
import '../screens/kasbon_screen.dart';
import '../screens/landing_screen.dart';
import '../screens/report_screen.dart';
import '../screens/sync_screen.dart';
import '../screens/talangan_screen.dart';
import '../services/google_sheets_service.dart';
import '../widgets/transaction_sheets.dart';
import 'package:google_sign_in/google_sign_in.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CatatanKasbonApp());
}

class CatatanKasbonApp extends StatelessWidget {
  const CatatanKasbonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Petty Cash Management',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.light,
      ),
      home: const AppRoot(),
    );
  }
}

class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  final PettyCashStore _store = PettyCashStore();
  final GoogleSheetsService _googleService = GoogleSheetsService();

  bool _isReady = false;
  bool _enteredApp = false;
  GoogleSignInAccount? _account;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    await _store.load();
    final silentAcc = await _googleService.signInSilently();
    final localMode = await _googleService.isLocalMode();
    if (!mounted) return;
    setState(() {
      _account = silentAcc;
      _enteredApp = silentAcc != null || localMode;
      _isReady = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isReady) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!_enteredApp) {
      return LandingScreen(
        store: _store,
        googleService: _googleService,
        onSignedInGoogle: (acc) {
          setState(() {
            _account = acc;
            _enteredApp = true;
          });
        },
        onContinueLocal: () {
          setState(() {
            _enteredApp = true;
          });
        },
      );
    }

    return HomeShell(
      store: _store,
      googleService: _googleService,
      account: _account,
      onAccountChanged: (acc) => setState(() => _account = acc),
      onLogoutToLanding: () async {
        await _googleService.signOut();
        if (!mounted) return;
        setState(() {
          _account = null;
          _enteredApp = false;
        });
      },
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({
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
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  void _openBackupScreen(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => Scaffold(
          appBar: AppBar(title: Text(widget.store.s.menuBackup)),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: SyncScreen(
                store: widget.store,
                googleService: widget.googleService,
                account: widget.account,
                onAccountChanged: widget.onAccountChanged,
                onLogoutToLanding: () {
                  Navigator.pop(ctx);
                  widget.onLogoutToLanding();
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final s = widget.store.s;
        final pages = [
          DashboardScreen(
            store: widget.store,
            onNavigateTab: (idx) => setState(() => _currentIndex = idx),
          ),
          KasbonScreen(store: widget.store),
          TalanganScreen(store: widget.store),
          HistoryScreen(store: widget.store),
          ReportScreen(
            store: widget.store,
            onOpenBackup: () => _openBackupScreen(context),
          ),
        ];

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.appTitle),
                Text(
                  widget.account != null
                      ? widget.account!.email
                      : (s.isEn ? 'Local Phone Mode' : 'Mode Lokal HP'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: s.menuBackup,
                onPressed: () => _openBackupScreen(context),
                icon: const Icon(Icons.cloud_upload_outlined),
              ),
              TextButton(
                onPressed: () => widget.store.toggleLanguage(),
                child: Text(
                  widget.store.language == AppLanguage.id ? 'ID' : 'EN',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'categories') {
                    await showCategorySettingsSheet(context, widget.store);
                  } else if (value == 'backup') {
                    _openBackupScreen(context);
                  } else if (value == 'demo') {
                    await widget.store.seedDemoData();
                  } else if (value == 'clear') {
                    await widget.store.clearAll();
                  } else if (value == 'landing') {
                    widget.onLogoutToLanding();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'categories',
                    child: Text(s.menuCategories),
                  ),
                  PopupMenuItem(
                    value: 'backup',
                    child: Text(s.menuBackup),
                  ),
                  PopupMenuItem(
                    value: 'demo',
                    child: Text(s.menuDemo),
                  ),
                  PopupMenuItem(
                    value: 'clear',
                    child: Text(s.menuClear),
                  ),
                  PopupMenuItem(
                    value: 'landing',
                    child: Text(s.menuLanding),
                  ),
                ],
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: pages[_currentIndex],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => showQuickDraftSheet(context, widget.store),
            icon: const Icon(Icons.flash_on),
            label: Text(s.quickDraft),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (idx) =>
                setState(() => _currentIndex = idx),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.dashboard_outlined),
                selectedIcon: const Icon(Icons.dashboard),
                label: s.navHome,
              ),
              NavigationDestination(
                icon: const Icon(Icons.groups_outlined),
                selectedIcon: const Icon(Icons.groups),
                label: s.navKasbon,
              ),
              NavigationDestination(
                icon: const Icon(Icons.person_outline),
                selectedIcon: const Icon(Icons.person),
                label: s.navTalangan,
              ),
              NavigationDestination(
                icon: const Icon(Icons.history),
                label: s.navHistory,
              ),
              NavigationDestination(
                icon: const Icon(Icons.assessment_outlined),
                selectedIcon: const Icon(Icons.assessment),
                label: s.navReport,
              ),
            ],
          ),
        );
      },
    );
  }
}
