import 'dart:convert';
import 'dart:typed_data';

import 'package:conecta_creche/forms/form_media_answer.dart';
import 'package:conecta_creche/forms/form_media_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Uint8List _tinyJpeg() {
  final image = img.Image(width: 16, height: 12);
  img.fill(image, color: img.ColorRgb8(10, 20, 30));
  return Uint8List.fromList(img.encodeJpg(image, quality: 70));
}

void main() {
  testWidgets('mostra Image.memory para anexo de imagem', (tester) async {
    final bytes = _tinyJpeg();
    final media = FormMediaAnswer(
      mime: 'image/jpeg',
      bytesBase64: base64Encode(bytes),
      width: 16,
      height: 12,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FormMediaPreview(media: media),
        ),
      ),
    );
    await tester.pump(); // decode frame

    expect(find.byType(Image), findsOneWidget);
    expect(find.textContaining('Imagem'), findsOneWidget);

    final context = tester.element(find.byType(FormMediaPreview));
    // Não usar pumpAndSettle: InteractiveViewer mantém ticks e trava o settle.
    final opened = showFormMediaFullscreen(context, media);
    await tester.pump();
    expect(find.byIcon(Icons.close), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await opened;
  });
}
