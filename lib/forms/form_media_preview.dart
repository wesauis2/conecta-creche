import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'form_media_answer.dart';

/// Miniatura (e toque -> tela cheia) para [FormMediaAnswer] de imagem.
/// Áudio/vídeo ficam só com o rótulo (sem player na v1 Spark).
class FormMediaPreview extends StatelessWidget {
  const FormMediaPreview({
    super.key,
    required this.media,
    this.maxHeight = 160,
    this.showLabel = true,
  });

  final FormMediaAnswer media;
  final double maxHeight;
  final bool showLabel;

  bool get _isImage => media.mime.startsWith('image/');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showLabel)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              media.displayLabel,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        if (_isImage) _ImageThumb(media: media, maxHeight: maxHeight),
      ],
    );
  }
}

class _ImageThumb extends StatelessWidget {
  const _ImageThumb({required this.media, required this.maxHeight});

  final FormMediaAnswer media;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final bytes = _decode(media.bytesBase64);
    if (bytes == null) {
      return Text(
        'Não foi possível exibir a imagem.',
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      );
    }

    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showFormMediaFullscreen(context, media),
        child: SizedBox(
          height: maxHeight,
          width: double.infinity,
          child: Image.memory(
            bytes,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const Padding(
              padding: EdgeInsets.all(24),
              child: Icon(Icons.broken_image_outlined),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dialog em tela cheia (fundo escuro) para inspecionar a imagem.
Future<void> showFormMediaFullscreen(
  BuildContext context,
  FormMediaAnswer media,
) async {
  if (!media.mime.startsWith('image/')) {
    return;
  }
  final bytes = _decode(media.bytesBase64);
  if (bytes == null) {
    return;
  }

  await showDialog<void>(
    context: context,
    barrierColor: Colors.black87,
    builder: (dialogContext) {
      return Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              minScale: 0.5,
              maxScale: 4,
              child: Center(
                child: Image.memory(bytes, fit: BoxFit.contain),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  tooltip: 'Fechar',
                  color: Colors.white,
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

Uint8List? _decode(String base64) {
  try {
    return base64Decode(base64);
  } on FormatException {
    return null;
  }
}
