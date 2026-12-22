import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_icons.dart';
import '../../core/services/export_service.dart';
import '../../core/services/providers.dart';
import '../workout/exercise_catalog_screen.dart';
import '../workout/exercise_library_screen.dart';

final exportServiceProvider = Provider((ref) => ExportService());

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.read(authServiceProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Tu espacio',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 8),
              const Text('Tus ejercicios, tus datos y tu cuenta.'),
              const SizedBox(height: 26),
              Text('Biblioteca', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(AppIcons.workout),
                      title: const Text('Explorar ejercicios'),
                      subtitle: const Text(
                        'Demostraciones y técnica en español',
                      ),
                      trailing: const Icon(AppIcons.next, size: 18),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ExerciseLibraryScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(AppIcons.list),
                      title: const Text('Catálogo histórico'),
                      subtitle: const Text(
                        'Ejercicios y nombres originales conservados',
                      ),
                      trailing: const Icon(AppIcons.next, size: 18),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ExerciseCatalogScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Mis datos', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(AppIcons.download),
                      title: const Text('Exportar datos a Excel'),
                      subtitle: const Text(
                        'Descargar una copia de tus registros',
                      ),
                      trailing: const Icon(AppIcons.next, size: 18),
                      onTap: () => _exportar(ref, context),
                    ),
                    const Divider(height: 1, indent: 56),
                    const ListTile(
                      leading: Icon(AppIcons.shield),
                      title: Text('Historial protegido'),
                      subtitle: Text(
                        'La normalización masiva permanece desactivada.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Acerca de', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: const Icon(AppIcons.info),
                  title: const Text('Créditos y licencias'),
                  subtitle: const Text('LooksMuscle · Lucide · AscendAPI'),
                  trailing: const Icon(AppIcons.next, size: 18),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'LooksMuscle',
                  ),
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => auth.signOut(),
                icon: const Icon(AppIcons.logout),
                label: const Text('Cerrar sesión'),
              ),
              const SizedBox(height: 24),
              Text(
                'Mapa corporal: Ryan Graves (CC BY 4.0). '
                'Adaptado para interactividad. Animaciones: ExerciseDB / AscendAPI.',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportar(WidgetRef ref, BuildContext context) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Generando exportación...')),
    );
    try {
      await ref.read(exportServiceProvider).exportToXlsx(uid);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Error al exportar: $e')));
    }
  }
}
