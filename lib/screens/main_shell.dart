import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/pju_provider.dart';
import '../widgets/pju_bottom_nav.dart';
import 'control_screen.dart';
import 'device_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';

/// Kerangka navigasi utama dengan 4 tab bawah:
/// Beranda, Kontrol, Riwayat, dan Perangkat.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  static const _screens = <Widget>[
    HomeScreen(),
    ControlScreen(),
    HistoryScreen(),
    DeviceScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isInitializing = context.select<PjuProvider, bool>(
      (p) => p.isInitializing,
    );

    return Scaffold(
      body: SafeArea(
        child: isInitializing
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 14),
                    Text('Menghubungkan ke sistem PJU...'),
                  ],
                ),
              )
            : IndexedStack(
                index: _currentIndex,
                children: _screens,
              ),
      ),
      bottomNavigationBar: PjuBottomNav(
        currentIndex: _currentIndex,
        onTap: (idx) => setState(() => _currentIndex = idx),
      ),
    );
  }
}
