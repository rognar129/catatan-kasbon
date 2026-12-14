import 'package:flutter/material.dart';
import 'data/petty_cash_store.dart';
import 'screens/dashboard_screen.dart';
import 'screens/history_screen.dart';
import 'screens/kasbon_screen.dart';
import 'screens/sync_screen.dart';
import 'screens/talangan_screen.dart';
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
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final PettyCashStore _store = PettyCashStore();
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _store.load();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final pages = [
          DashboardScreen(
            store: _store,
            onNavigateTab: (idx) => setState(() => _currentIndex = idx),
          ),
          KasbonScreen(store: _store),
          TalanganScreen(store: _store),
          HistoryScreen(store: _store),
          SyncScreen(store: _store),
        ];

        return Scaffold(
          appBar: AppBar(
            title: const Text('Petty Cash Kantor'),
            actions: [
              PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'demo') {
                    await _store.seedDemoData();
                  } else if (value == 'clear') {
                    await _store.clearAll();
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
                ],
              ),
            ],
          ),
          body: !_store.isLoaded
              ? const Center(child: CircularProgressIndicator())
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: pages[_currentIndex],
                  ),
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => showQuickDraftSheet(context, _store),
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
                icon: Icon(Icons.cloud_sync_outlined),
                selectedIcon: Icon(Icons.cloud_sync),
                label: 'Sync',
              ),
            ],
          ),
        );
      },
    );
  }
}
