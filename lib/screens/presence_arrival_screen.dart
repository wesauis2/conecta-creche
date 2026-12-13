import 'package:flutter/material.dart';

import '../classes/class_repository.dart';
import '../classes/school_class.dart';
import '../presence/child.dart';
import '../presence/child_repository.dart';
import '../presence/presence_child_scope.dart';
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
    this.classRepository,
  });

  final UserProfile profile;
  final ChildRepository childRepository;
  final PresenceRepository presenceRepository;
  final String dayKey;
  final ClassRepository? classRepository;

  @override
  State<PresenceArrivalScreen> createState() => _PresenceArrivalScreenState();
}

class _PresenceArrivalScreenState extends State<PresenceArrivalScreen> {
  late final Stream<List<Child>> _childrenStream =
      widget.childRepository.watchChildren(activeOnly: true);
  late final Stream<List<PresenceRecord>> _recordsStream =
      widget.presenceRepository.watchByDayKey(dayKey: widget.dayKey);

  bool get _scopesChildrenByClass =>
      !widget.profile.role.canInactivateChild &&
      widget.classRepository != null;

  List<Child> _visibleChildren(
    List<Child> children,
    Set<String> viewerClassIds,
  ) {
    return children
        .where(
          (child) => isChildVisibleInPresence(
            viewerRole: widget.profile.role,
            viewerClassIds: viewerClassIds,
            childClassId: child.classId,
          ),
        )
        .toList(growable: false);
  }

  Set<String> _viewerClassIds(List<SchoolClass> classes) {
    return classIdsForCaregiver(
      caregiverUid: widget.profile.uid,
      classes: classes.map(
        (schoolClass) => (
          id: schoolClass.id,
          caregiverUids: schoolClass.caregiverUids,
          active: schoolClass.active,
        ),
      ),
    );
  }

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
          final allChildren = [...childrenSnapshot.data!]
            ..sort((a, b) => a.name.compareTo(b.name));

          if (_scopesChildrenByClass) {
            return StreamBuilder<List<SchoolClass>>(
              stream: widget.classRepository!.watchClasses(activeOnly: true),
              builder: (context, classesSnapshot) {
                if (classesSnapshot.hasError) {
                  return const Center(
                    child: Text('Não foi possível carregar as turmas.'),
                  );
                }
                if (!classesSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final children = _visibleChildren(
                  allChildren,
                  _viewerClassIds(classesSnapshot.data!),
                );
                return _arrivalList(children);
              },
            );
          }

          return _arrivalList(allChildren);
        },
      ),
    );
  }

  Widget _arrivalList(List<Child> children) {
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
  }
}
