import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'data/petty_cash_store.dart';
import 'screens/dashboard_screen.dart';
import 'screens/history_screen.dart';
import 'screens/kasbon_screen.dart';
import 'screens/landing_screen.dart';
import 'screens/sync_screen.dart';
import 'screens/talangan_screen.dart';
import 'services/google_sheets_service.dart';
import 'widgets/transaction_sheets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CatatanKasbonApp());
}

class CatatanKasbonApp extends StatelessWidget {
  const CatatanKasbonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Catatan Kasbon & Petty Cash',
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final pages = [
          DashboardScreen(
            store: widget.store,
            onNavigateTab: (idx) => setState(() => _currentIndex = idx),
          ),
          KasbonScreen(store: widget.store),
          TalanganScreen(store: widget.store),
          HistoryScreen(store: widget.store),
          SyncScreen(
            store: widget.store,
            googleService: widget.googleService,
            account: widget.account,
            onAccountChanged: widget.onAccountChanged,
            onLogoutToLanding: widget.onLogoutToLanding,
          ),
        ];

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Petty Cash Kantor'),
                Text(
                  widget.account != null
                      ? widget.account!.email
                      : 'Mode Lokal HP',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            actions: [
              PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'demo') {
                    await widget.store.seedDemoData();
                  } else if (value == 'clear') {
                    await widget.store.clearAll();
                  } else if (value == 'landing') {
                    widget.onLogoutToLanding();
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'demo',
                    child: Text('Isi Data Contoh'),
                  ),
                  PopupMenuItem(
                    value: 'clear',
                    child: Text('Kosongkan Semua Data'),
                  ),
                  PopupMenuItem(
                    value: 'landing',
                    child: Text('Kembali ke Landing Page'),
                  ),
                ],
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: pages[_currentIndex],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => showQuickDraftSheet(context, widget.store),
            icon: const Icon(Icons.flash_on),
            label: const Text('Catat Kilat'),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (idx) =>
                setState(() => _currentIndex = idx),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Icon(Icons.groups_outlined),
                selectedIcon: Icon(Icons.groups),
                label: 'Kasbon Tim',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Talangan',
              ),
              NavigationDestination(
                icon: Icon(Icons.history),
                label: 'Riwayat',
              ),
              NavigationDestination(
                icon: Icon(Icons.cloud_upload_outlined),
                selectedIcon: Icon(Icons.cloud_upload),
                label: 'Backup',
              ),
            ],
          ),
        );
      },
    );
  }
}
