import 'package:flutter/material.dart';

import '../mural/mural_read.dart';
import '../mural/mural_reads_repository.dart';
import '../presence/presence_clock.dart';
import '../users/user_repository.dart';
import '../util/pt_br_datetime.dart';

/// Lista quem visualizou um post (nome + quando), para gestão/publicador.
Future<void> showMuralReadersSheet({
  required BuildContext context,
  required String postId,
  required MuralReadsRepository readsRepository,
  UserRepository? userRepository,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      return _MuralReadersSheet(
        postId: postId,
        readsRepository: readsRepository,
        userRepository: userRepository,
      );
    },
  );
}

class _MuralReadersSheet extends StatelessWidget {
  const _MuralReadersSheet({
    required this.postId,
    required this.readsRepository,
    this.userRepository,
  });

  final String postId;
  final MuralReadsRepository readsRepository;
  final UserRepository? userRepository;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.7;

    return SafeArea(
      child: SizedBox(
        height: maxHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'Quem visualizou',
                style: theme.textTheme.titleMedium,
              ),
            ),
            Expanded(
              child: StreamBuilder<List<MuralRead>>(
                stream: readsRepository.watchReads(postId),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Não foi possível carregar as visualizações.',
                          style: TextStyle(color: theme.colorScheme.error),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final rows = _aggregateByUid(snapshot.data!);
                  if (rows.isEmpty) {
                    return const Center(
                      child: Text('Nenhuma visualização ainda.'),
                    );
                  }

                  return ListView.separated(
                    key: const ValueKey('mural-readers-list'),
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final row = rows[index];
                      return _ReaderTile(
                        row: row,
                        userRepository: userRepository,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AggregatedReader {
  const _AggregatedReader({
    required this.uid,
    required this.firstSeenAt,
    required this.lastSeenAt,
    required this.channels,
  });

  final String uid;
  final DateTime firstSeenAt;
  final DateTime lastSeenAt;
  final Set<MuralReadChannel> channels;
}

List<_AggregatedReader> _aggregateByUid(List<MuralRead> reads) {
  final byUid = <String, _AggregatedReader>{};
  for (final read in reads) {
    if (read.uid.isEmpty) continue;
    final existing = byUid[read.uid];
    if (existing == null) {
      byUid[read.uid] = _AggregatedReader(
        uid: read.uid,
        firstSeenAt: read.firstSeenAt,
        lastSeenAt: read.lastSeenAt,
        channels: {read.channel},
      );
      continue;
    }
    byUid[read.uid] = _AggregatedReader(
      uid: read.uid,
      firstSeenAt: read.firstSeenAt.isBefore(existing.firstSeenAt)
          ? read.firstSeenAt
          : existing.firstSeenAt,
      lastSeenAt: read.lastSeenAt.isAfter(existing.lastSeenAt)
          ? read.lastSeenAt
          : existing.lastSeenAt,
      channels: {...existing.channels, read.channel},
    );
  }
  final rows = byUid.values.toList()
    ..sort((a, b) => b.lastSeenAt.compareTo(a.lastSeenAt));
  return rows;
}

class _ReaderTile extends StatelessWidget {
  const _ReaderTile({
    required this.row,
    this.userRepository,
  });

  final _AggregatedReader row;
  final UserRepository? userRepository;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final when = PtBrDateTime.dateTime(
      PresenceClock.asSaoPaulo(row.firstSeenAt),
    );
    final channels = row.channels.map((c) => c.label).join(' · ');
    final subtitle = [
      when,
      if (channels.isNotEmpty) channels,
      if (!row.lastSeenAt.isAtSameMomentAs(row.firstSeenAt))
        'última ${PtBrDateTime.dateTime(PresenceClock.asSaoPaulo(row.lastSeenAt))}',
    ].join(' · ');

    final users = userRepository;
    if (users == null) {
      return ListTile(
        title: Text(row.uid),
        subtitle: Text(subtitle),
      );
    }

    return FutureBuilder<String?>(
      future: users.displayNameForUid(row.uid),
      builder: (context, snapshot) {
        final name = snapshot.data;
        return ListTile(
          key: ValueKey('mural-reader-${row.uid}'),
          title: Text(
            name ?? 'Usuário',
            style: theme.textTheme.bodyLarge,
          ),
          subtitle: Text(subtitle),
        );
      },
    );
  }
}
