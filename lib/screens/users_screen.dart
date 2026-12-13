import 'package:flutter/material.dart';

import '../presence/child.dart';
import '../presence/child_repository.dart';
import '../users/user_profile.dart';
import '../users/user_repository.dart';
import '../users/user_role.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({
    super.key,
    required this.profile,
    required this.userRepository,
    required this.childRepository,
  });

  final UserProfile profile;
  final UserRepository userRepository;
  final ChildRepository childRepository;

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  static const _filterRoles = <UserRole>[
    UserRole.convidado,
    UserRole.responsavel,
    UserRole.cuidador,
    UserRole.gestao,
    UserRole.admin,
  ];

  UserRole _selectedFilter = UserRole.convidado;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<UserProfile> _filterUsers(List<UserProfile> users) {
    final query = _searchQuery.trim().toLowerCase();
    return users.where((user) {
      if (!matchesManagedUserFilter(
        userRole: user.role,
        filter: _selectedFilter,
      )) {
        return false;
      }
      if (query.isEmpty) {
        return true;
      }
      final name = (user.displayName ?? '').toLowerCase();
      final email = (user.email ?? '').toLowerCase();
      return name.contains(query) || email.contains(query);
    }).toList();
  }

  Future<void> _changeRole(UserProfile target) async {
    final caller = widget.profile;
    if (target.uid == caller.uid) {
      return;
    }
    if (!caller.role.canManage(target.role)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não é possível gerenciar um papel acima do seu.'),
        ),
      );
      return;
    }

    final assignable = UserRole.values
        .where(caller.role.canAssign)
        .toList(growable: false);

    final selected = await showModalBottomSheet<UserRole>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        final maxHeight = MediaQuery.sizeOf(context).height * 0.55;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                  child: Text(
                    'Alterar acesso',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Text(
                    target.displayName?.trim().isNotEmpty == true
                        ? target.displayName!
                        : (target.email ?? target.uid),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: assignable.length,
                    itemBuilder: (context, index) {
                      final role = assignable[index];
                      return ListTile(
                        title: Text(role.label),
                        trailing: role == target.role
                            ? Icon(
                                Icons.check,
                                color: Theme.of(context).colorScheme.primary,
                              )
                            : null,
                        onTap: () => Navigator.of(context).pop(role),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );

    if (selected == null || selected == target.role || !mounted) {
      return;
    }

    try {
      await widget.userRepository.updateUserRole(
        targetUid: target.uid,
        newRole: selected,
        callerRole: caller.role,
        targetCurrentRole: target.role,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Acesso atualizado para ${selected.label}.'),
          ),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível alterar o acesso: $error')),
        );
      }
    }
  }

  Future<void> _editLinkedChildren(UserProfile target) async {
    final label = target.displayName?.trim().isNotEmpty == true
        ? target.displayName!
        : (target.email ?? target.uid);

    final selected = await showDialog<Set<String>>(
      context: context,
      builder: (context) => _SelectChildrenDialog(
        childRepository: widget.childRepository,
        responsibleUid: target.uid,
        responsibleLabel: label,
      ),
    );

    if (selected == null || !mounted) {
      return;
    }

    try {
      await widget.childRepository.setResponsibleActiveChildren(
        uid: target.uid,
        activeChildIds: selected,
        updatedBy: widget.profile.uid,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Crianças de $label atualizadas.')),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível salvar as crianças: $error'),
          ),
        );
      }
    }
  }

  String _emptyMessage() {
    if (_selectedFilter == UserRole.convidado) {
      return 'Nenhum convidado aguardando.';
    }
    return 'Nenhum usuário neste filtro.';
  }

  String _initials(UserProfile user) {
    final name = user.displayName?.trim();
    if (name != null && name.isNotEmpty) {
      final parts = name.split(RegExp(r'\s+'));
      if (parts.length >= 2) {
        return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
      }
      return name[0].toUpperCase();
    }
    final email = user.email?.trim();
    if (email != null && email.isNotEmpty) {
      return email[0].toUpperCase();
    }
    return '?';
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.profile.canManageUsers) {
      return Scaffold(
        appBar: AppBar(title: const Text('Usuários')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Você não tem permissão para ver esta área.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Usuários')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Pesquisar',
                hintText: 'Nome ou e-mail',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                for (final role in _filterRoles) ...[
                  FilterChip(
                    label: Text(role.filterLabel),
                    selected: _selectedFilter == role,
                    onSelected: (_) {
                      setState(() => _selectedFilter = role);
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<UserProfile>>(
              stream: widget.userRepository.watchManagedUsers(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Não foi possível carregar os usuários.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final filtered = _filterUsers(snapshot.data!);
                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _emptyMessage(),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final user = filtered[index];
                    final isSelf = user.uid == widget.profile.uid;
                    final canEdit = !isSelf &&
                        widget.profile.role.canManage(user.role);
                    final canLinkChildren =
                        user.role == UserRole.responsavel;
                    final name = user.displayName?.trim().isNotEmpty == true
                        ? user.displayName!.trim()
                        : (user.email ?? user.uid);
                    final email = user.email?.trim();
                    final photoUrl = user.photoUrl;

                    return Material(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: canEdit ? () => _changeRole(user) : null,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Theme.of(context)
                                  .colorScheme
                                  .outlineVariant,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundImage: photoUrl != null
                                    ? NetworkImage(photoUrl)
                                    : null,
                                child: photoUrl == null
                                    ? Text(
                                        _initials(user),
                                        style: const TextStyle(fontSize: 12),
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    if (email != null &&
                                        email.isNotEmpty &&
                                        email != name)
                                      Text(
                                        email,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                              if (canLinkChildren)
                                IconButton(
                                  tooltip: 'Crianças vinculadas',
                                  onPressed: () => _editLinkedChildren(user),
                                  icon: const Icon(Icons.link),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectChildrenDialog extends StatefulWidget {
  const _SelectChildrenDialog({
    required this.childRepository,
    required this.responsibleUid,
    required this.responsibleLabel,
  });

  final ChildRepository childRepository;
  final String responsibleUid;
  final String responsibleLabel;

  @override
  State<_SelectChildrenDialog> createState() => _SelectChildrenDialogState();
}

class _SelectChildrenDialogState extends State<_SelectChildrenDialog> {
  Set<String>? _selected;
  String _query = '';
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    _loadInitialSelection();
  }

  Future<void> _loadInitialSelection() async {
    try {
      final linked = await widget.childRepository
          .listChildrenForResponsible(widget.responsibleUid);
      if (!mounted) {
        return;
      }
      setState(() {
        _selected = linked
            .where((child) => child.active)
            .map((child) => child.id)
            .toSet();
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _loadError = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Crianças de ${widget.responsibleLabel}'),
      content: SizedBox(
        width: double.maxFinite,
        height: 360,
        child: _loadError != null
            ? Text(
                'Não foi possível carregar os vínculos.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              )
            : _selected == null
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Buscar',
                          hintText: 'Nome da criança',
                          prefixIcon: Icon(Icons.search),
                        ),
                        onChanged: (value) => setState(() => _query = value),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: StreamBuilder<List<Child>>(
                          stream: widget.childRepository
                              .watchChildren(activeOnly: true),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Text(
                                'Não foi possível carregar as crianças.',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              );
                            }
                            if (!snapshot.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            final query = _query.trim().toLowerCase();
                            final children = snapshot.data!.where((child) {
                              if (query.isEmpty) {
                                return true;
                              }
                              return child.name.toLowerCase().contains(query);
                            }).toList(growable: false);

                            if (children.isEmpty) {
                              return const Center(
                                child: Text(
                                  'Nenhuma criança ativa cadastrada.',
                                  textAlign: TextAlign.center,
                                ),
                              );
                            }

                            return ListView.builder(
                              itemCount: children.length,
                              itemBuilder: (context, index) {
                                final child = children[index];
                                final checked =
                                    _selected!.contains(child.id);
                                return CheckboxListTile(
                                  value: checked,
                                  title: Text(child.name),
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  onChanged: (value) {
                                    setState(() {
                                      if (value == true) {
                                        _selected!.add(child.id);
                                      } else {
                                        _selected!.remove(child.id);
                                      }
                                    });
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _selected == null
              ? null
              : () => Navigator.of(context).pop(_selected),
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
