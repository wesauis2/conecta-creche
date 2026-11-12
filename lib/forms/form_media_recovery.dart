import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

import 'form_media_field.dart';
import 'form_question.dart';

/// Recupera imagem após o Android matar a MainActivity no Photo Picker
/// (comportamento documentado do [image_picker]).
///
/// Chamar [recoverOnStartup] no `main` antes do [runApp]. O [FormMediaField]
/// consome o pick recuperado ao montar (ou no próximo Anexar).
class FormMediaRecovery {
  FormMediaRecovery._();

  static FormMediaPick? _pending;
  static FormQuestionKind? _pendingKind;

  /// Há um anexo recuperado esperando ser aplicado.
  static bool get hasPending => _pending != null;

  /// Hint para a UI (ex.: SnackBar na home após restart).
  static final ValueNotifier<String?> hint = ValueNotifier<String?>(null);

  /// Limpa só o texto do hint (mantém o pick pendente).
  static void acknowledgeHint() {
    hint.value = null;
  }

  /// Photo Picker do sistema (processo separado) + limpa cache de imagens.
  static void configureAndroidPicker() {
    final platform = ImagePickerPlatform.instance;
    if (platform is ImagePickerAndroid) {
      platform.useAndroidPhotoPicker = true;
    }
  }

  /// Libera memória antes de abrir o seletor (reduz chance de kill).
  static void prepareForPicker() {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  }

  /// Lê dados perdidos do plugin após recreação da Activity.
  static Future<void> recoverOnStartup({ImagePicker? picker}) async {
    configureAndroidPicker();
    try {
      final response = await (picker ?? ImagePicker()).retrieveLostData();
      if (response.isEmpty) {
        return;
      }
      if (response.exception != null) {
        debugPrint('FormMediaRecovery: ${response.exception}');
        return;
      }
      final files = response.files;
      if (files == null || files.isEmpty) {
        return;
      }
      final file = files.first;
      final bytes = await file.readAsBytes();
      _pending = FormMediaPick(
        bytes: bytes,
        mime: _mimeForName(file.name) ?? 'image/jpeg',
      );
      _pendingKind = FormQuestionKind.image;
      hint.value =
          'Imagem selecionada. Abra a ocorrência e o anexo será aplicado.';
      debugPrint(
        'FormMediaRecovery: recuperou ${bytes.lengthInBytes} bytes '
        '(${file.name})',
      );
    } on Object catch (error) {
      debugPrint('FormMediaRecovery: falha ao recuperar ($error)');
    }
  }

  /// Consome o pick se o kind bater (ou se kind for null no pending).
  static FormMediaPick? consume({FormQuestionKind? kind}) {
    final pick = _pending;
    if (pick == null) {
      return null;
    }
    if (kind != null &&
        _pendingKind != null &&
        kind != _pendingKind &&
        kind != FormQuestionKind.image) {
      return null;
    }
    _pending = null;
    _pendingKind = null;
    hint.value = null;
    return pick;
  }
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
  return null;
}
