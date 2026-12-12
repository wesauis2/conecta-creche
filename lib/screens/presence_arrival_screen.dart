import 'package:flutter/material.dart';

import '../presence/child.dart';
import '../presence/child_repository.dart';
import '../presence/presence_clock.dart';
import '../presence/presence_open_guard.dart';
import '../presence/presence_record.dart';
import '../presence/presence_repository.dart';
import '../users/user_profile.dart';

/// Lista crianças ativas do dia e permite **só** registrar chegada.
///
/// Usada pelo FAB da visão agregada da gestão: sem ocorrência, saída,
/// parecer ou gestão do catálogo.
class PresenceArrivalScreen extends StatefulWidget {
  const PresenceArrivalScreen({
    super.key,
    required this.profile,
    required this.childRepository,
    required this.presenceRepository,
    required this.dayKey,
  });

  final UserProfile profile;
  final ChildRepository childRepository;
  final PresenceRepository presenceRepository;
  final String dayKey;

  @override
  State<PresenceArrivalScreen> createState() => _PresenceArrivalScreenState();
}

class _PresenceArrivalScreenState extends State<PresenceArrivalScreen> {
  late final Stream<List<Child>> _childrenStream =
      widget.childRepository.watchChildren(activeOnly: true);
  late final Stream<List<PresenceRecord>> _recordsStream =
      widget.presenceRepository.watchByDayKey(dayKey: widget.dayKey);

  Future<void> _registerArrival(Child child) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Registrar chegada?'),
        content: Text('Confirma a chegada de ${child.name} agora?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Registrar chegada'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    try {
      await widget.presenceRepository.registerArrival(
        childId: child.id,
        dayKey: widget.dayKey,
        arrivedAt: PresenceClock.now(),
        createdBy: widget.profile.uid,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Chegada de ${child.name} registrada.')),
        );
      }
    } on OpenPresenceRecordException {
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Chegada bloqueada'),
          content: Text(
            '${child.name} já tem registro aberto neste dia. '
            'Registre a saída antes.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Entendi'),
            ),
          ],
        ),
      );
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível registrar a chegada: $error'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crianças'),
      ),
      body: StreamBuilder<List<Child>>(
        stream: _childrenStream,
        builder: (context, childrenSnapshot) {
          if (childrenSnapshot.hasError) {
            return const Center(
              child: Text('Não foi possível carregar as crianças.'),
            );
          }
          if (!childrenSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final children = [...childrenSnapshot.data!]
            ..sort((a, b) => a.name.compareTo(b.name));

          return StreamBuilder<List<PresenceRecord>>(
            stream: _recordsStream,
            builder: (context, recordsSnapshot) {
              if (recordsSnapshot.hasError) {
                return const Center(
                  child: Text('Não foi possível carregar a presença do dia.'),
                );
              }
              if (!recordsSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final openChildIds = {
                for (final record in recordsSnapshot.data!)
                  if (record.isOpen) record.childId,
              };

              if (children.isEmpty) {
                return const Center(
                  child: Text('Nenhuma criança ativa cadastrada.'),
                );
              }

              return ListView.separated(
                key: const ValueKey('gestao-arrival-list'),
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                itemCount: children.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final child = children[index];
                  final present = openChildIds.contains(child.id);
                  return Material(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      key: ValueKey('gestao-arrival-${child.id}'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: present ? null : () => _registerArrival(child),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    child.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    present
                                        ? 'Já presente neste dia'
                                        : 'Toque para registrar chegada',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            if (!present)
                              Text(
                                'Chegada',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
