import 'package:conecta_creche/mural/mural_read.dart';
import 'package:conecta_creche/mural/mural_reads_repository.dart';
import 'package:conecta_creche/screens/mural_readers_sheet.dart';
import 'package:conecta_creche/users/user_repository.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('lista nome e quando das visualizações', (tester) async {
    final firestore = FakeFirebaseFirestore();
    final reads = MuralReadsRepositoryImpl(firestore: firestore);
    await firestore.collection('users').doc('uid-a').set({
      'uid': 'uid-a',
      'displayName': 'Ana Responsável',
    });
    await reads.recordRead(
      postId: 'post-1',
      uid: 'uid-a',
      channel: MuralReadChannel.mural,
      seenAt: DateTime.utc(2026, 11, 2, 15),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () => showMuralReadersSheet(
                  context: context,
                  postId: 'post-1',
                  readsRepository: reads,
                  userRepository: UserRepository(firestore: firestore),
                ),
                child: const Text('Abrir'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Quem visualizou'), findsOneWidget);
    expect(find.byKey(const ValueKey('mural-readers-list')), findsOneWidget);
    expect(find.text('Ana Responsável'), findsOneWidget);
    expect(find.textContaining('02/11/2026'), findsWidgets);
    expect(find.textContaining('Mural'), findsOneWidget);
  });
}
