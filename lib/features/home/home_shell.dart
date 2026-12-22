import 'package:flutter/material.dart';
import '../../core/theme/app_icons.dart';
import '../daily_tracking/daily_tracking_screen.dart';
import '../fatigue/fatigue_screen.dart';
import '../workout/workout_hub_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../progress/progress_screen.dart';
import '../settings/settings_screen.dart';

class HomeShell extends StatefulWidget {
  /// Permite verificar navegación sin iniciar Firebase.
  final List<WidgetBuilder>? pageBuilders;
  final int initialIndex;
  const HomeShell({super.key, this.pageBuilders, this.initialIndex = 0})
    : assert(initialIndex >= 0 && initialIndex < 6);
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _currentIndex = widget.initialIndex;
  final List<Widget?> _screens = List<Widget?>.filled(6, null);
  static const _labels = [
    'Hoy',
    'Fatiga',
    'Entreno',
    'Resumen',
    'Progreso',
    'Ajustes',
  ];
  static const _icons = [
    AppIcons.home,
    AppIcons.activity,
    AppIcons.workout,
    AppIcons.dashboard,
    AppIcons.progress,
    AppIcons.settings,
  ];

  Widget _screenAt(int index) => _screens[index] ??= widget.pageBuilders != null
      ? widget.pageBuilders![index](context)
      : switch (index) {
          0 => const DailyTrackingScreen(),
          1 => const FatigueScreen(),
          2 => const WorkoutHubScreen(),
          3 => const DashboardScreen(),
          4 => const ProgressScreen(),
          _ => const SettingsScreen(),
        };

  Future<void> _more() async {
    final index = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tu espacio',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text('Recuperación, resumen y ajustes de tu cuenta.'),
              const SizedBox(height: 16),
              for (final i in [1, 3, 5])
                Card(
                  child: ListTile(
                    leading: Icon(_icons[i]),
                    title: Text(_labels[i]),
                    trailing: const Icon(AppIcons.next, size: 18),
                    onTap: () => Navigator.pop(context, i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (index != null && mounted) setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    return Scaffold(
      body: Row(
        children: [
          if (wide) ...[
            SafeArea(
              child: NavigationRail(
                selectedIndex: _currentIndex,
                onDestinationSelected: (i) => setState(() => _currentIndex = i),
                labelType: NavigationRailLabelType.all,
                backgroundColor: Colors.white,
                leading: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Icon(AppIcons.workout, size: 28),
                ),
                destinations: [
                  for (var i = 0; i < _labels.length; i++)
                    NavigationRailDestination(
                      icon: Icon(_icons[i]),
                      label: Text(_labels[i]),
                    ),
                ],
              ),
            ),
            const VerticalDivider(width: 1),
          ],
          Expanded(child: _screenAt(_currentIndex)),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE4E8EF)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A17212F),
                      blurRadius: 20,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    _destination(
                      'Hoy',
                      AppIcons.home,
                      _currentIndex == 0,
                      () => setState(() => _currentIndex = 0),
                    ),
                    _destination(
                      'Entreno',
                      AppIcons.workout,
                      _currentIndex == 2,
                      () => setState(() => _currentIndex = 2),
                    ),
                    _destination(
                      'Progreso',
                      AppIcons.progress,
                      _currentIndex == 4,
                      () => setState(() => _currentIndex = 4),
                    ),
                    _destination(
                      'Más',
                      AppIcons.more,
                      [1, 3, 5].contains(_currentIndex),
                      _more,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _destination(
    String label,
    IconData icon,
    bool selected,
    VoidCallback onTap,
  ) {
    final color = selected
        ? Theme.of(context).colorScheme.primary
        : const Color(0xFF697586);
    return Expanded(
      child: Semantics(
        label: label,
        selected: selected,
        button: true,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: selected
                  ? color.withValues(alpha: .09)
                  : Colors.transparent,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 23),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
