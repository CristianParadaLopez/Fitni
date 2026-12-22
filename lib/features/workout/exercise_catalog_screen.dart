import 'package:looksmuxcle/core/theme/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'workout_providers.dart';

class ExerciseCatalogScreen extends ConsumerWidget {
  const ExerciseCatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(exerciseCatalogProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Catálogo de ejercicios')),
      body: catalog.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Error: $error')),
        data: (entries) {
          if (entries.isEmpty) {
            return const Center(
              child: Text('Todavía no hay ejercicios registrados.'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final entry = entries[index];
              return Card(
                child: ExpansionTile(
                  leading: CircleAvatar(child: Text('${entry.totalSeries}')),
                  title: Text(entry.nombre),
                  subtitle: Text(
                    '${entry.grupoMuscular} · ${entry.totalSeries} series',
                  ),
                  children: [
                    if (entry.alias.isEmpty)
                      const ListTile(
                        dense: true,
                        title: Text('No hay alias detectados'),
                      )
                    else
                      ...entry.alias.map(
                        (alias) => ListTile(
                          dense: true,
                          leading: const Icon(AppIcons.history, size: 18),
                          title: Text(alias),
                          subtitle: const Text('Nombre original conservado'),
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
