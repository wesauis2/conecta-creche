import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import 'form_media_field.dart';
import 'form_media_recovery.dart';
import 'form_question.dart';

/// Abre a galeria do device (Photo Picker / seletor do sistema).
/// Imagens: multi-seleção; áudio/vídeo: um arquivo.
///
/// No Android o sistema pode matar a Activity enquanto o seletor está aberto;
/// [FormMediaRecovery.recoverOnStartup] recupera o arquivo nesse caso.
FormMediaBytesPicker createGalleryMediaPicker({ImagePicker? picker}) {
  final imagePicker = picker ?? ImagePicker();

  return (FormQuestionKind kind) async {
    // Após restart: usa a imagem já escolhida sem reabrir o seletor.
    final recovered = FormMediaRecovery.consume(kind: kind);
    if (recovered != null) {
      return recovered;
    }

    FormMediaRecovery.prepareForPicker();

    switch (kind) {
      case FormQuestionKind.image:
        final files = await imagePicker.pickMultiImage(
          maxWidth: 1280,
          maxHeight: 1280,
          imageQuality: 70,
        );
        if (files.isEmpty) {
          return null;
        }
        final file = files.first;
        final bytes = await file.readAsBytes();
        return FormMediaPick(
          bytes: bytes,
          mime: _mimeForName(file.name) ?? 'image/jpeg',
        );
      case FormQuestionKind.audio:
        final file = await imagePicker.pickMedia();
        if (file == null) {
          return null;
        }
        final bytes = await file.readAsBytes();
        return FormMediaPick(
          bytes: bytes,
          mime: _mimeForName(file.name) ?? 'audio/mp4',
        );
      case FormQuestionKind.video:
        final file = await imagePicker.pickVideo(
          source: ImageSource.gallery,
        );
        if (file == null) {
          return null;
        }
        final bytes = await file.readAsBytes();
        return FormMediaPick(
          bytes: bytes,
          mime: _mimeForName(file.name) ?? 'video/mp4',
        );
      case FormQuestionKind.choice:
      case FormQuestionKind.choiceOther:
      case FormQuestionKind.text:
        debugPrint('FormMediaGalleryPicker: kind não-mídia $kind');
        return null;
    }
  };
}

String? _mimeForName(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
    return 'image/jpeg';
  }
  if (lower.endsWith('.png')) {
    return 'image/png';
  }
  if (lower.endsWith('.webp')) {
    return 'image/webp';
  }
  if (lower.endsWith('.gif')) {
    return 'image/gif';
  }
  if (lower.endsWith('.mp3')) {
    return 'audio/mpeg';
  }
  if (lower.endsWith('.m4a') || lower.endsWith('.aac')) {
    return 'audio/mp4';
  }
  if (lower.endsWith('.mp4')) {
    return 'video/mp4';
  }
  if (lower.endsWith('.mov')) {
    return 'video/quicktime';
  }
  return null;
}
