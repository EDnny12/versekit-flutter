import '../entities/public_catalog_safety.dart';

/// The rules engine accepts a deliberately small grammar. Unknown requests are
/// never forwarded as public catalog parameters.
enum CopilotIntent {
  searchLocal,
  searchPublic,
  readiness,
  compare,
  unsupported,
}

class CopilotRequest {
  const CopilotRequest(
    this.intent, {
    this.name = '',
    this.secondName = '',
    this.status = '',
    this.statusQuestion = false,
  });
  final CopilotIntent intent;
  final String name;
  final String secondName;
  final String status;
  final bool statusQuestion;
}

class InterpretCopilot {
  const InterpretCopilot();

  CopilotRequest execute(String input, String filter) {
    final text = input.trim();
    if (text.isEmpty || text.length > 120) {
      return const CopilotRequest(CopilotIntent.unsupported);
    }
    if (containsPrivateIdentifier(text)) {
      return const CopilotRequest(CopilotIntent.unsupported);
    }
    final normalized = _normalize(text);
    if (RegExp(
      r'^(muestrame |ver )?(mis )?(expedientes|archivo)( locales)?[?.!]*$',
    ).hasMatch(normalized)) {
      return CopilotRequest(CopilotIntent.searchLocal, status: filter);
    }
    if (RegExp(
      r'^(que tengo disponible sin conexion|resumen (de |sin conexion|de mis )?expedientes|preparacion)[?.!]*$',
    ).hasMatch(normalized)) {
      return const CopilotRequest(CopilotIntent.readiness);
    }
    if (RegExp(
      r'\b(mi|mis|telefono|celular|perfil|nota|notas|guardados|expedientes|usuario|direccion|correo)\b',
    ).hasMatch(normalized)) {
      return const CopilotRequest(CopilotIntent.unsupported);
    }
    final statusQuestion = RegExp(
      r'^(?:(?:dime si )?esta (?:vivo|viva|muerto|muerta|fallecido|fallecida) (.+?)|(.+?) esta (?:vivo|viva|muerto|muerta|fallecido|fallecida)|cual es el estado de (.+?))[?.!]*$',
    ).firstMatch(normalized);
    if (statusQuestion != null) {
      final name =
          (statusQuestion[1] ?? statusQuestion[2] ?? statusQuestion[3])!.trim();
      if (_validName(name)) {
        return CopilotRequest(
          CopilotIntent.searchPublic,
          name: name,
          statusQuestion: true,
        );
      }
      return const CopilotRequest(CopilotIntent.unsupported);
    }
    final compare = RegExp(
      r'^compar(?:a|ar) (?:a )?(.+?) (?:y|con) (.+?)[?.!]*$',
    ).firstMatch(normalized);
    if (compare != null && _validName(compare[1]!) && _validName(compare[2]!)) {
      return CopilotRequest(
        CopilotIntent.compare,
        name: compare[1]!,
        secondName: compare[2]!,
      );
    }
    final search = RegExp(
      r'^(?:busca|buscar|muestrame) (?:a )?(?:los |las )?(.+?)[?.!]*$',
    ).firstMatch(normalized);
    if (search != null) {
      var name = search[1]!.trim();
      var status = filter;
      final state = RegExp(
        r'\s+(vivos?|vivas?|muertos?|muertas?|fallecidos?|desconocidos?)$',
      ).firstMatch(name);
      if (state != null) {
        final word = state[1]!;
        status = word.startsWith('viv')
            ? 'alive'
            : word.startsWith('desconocid')
            ? 'unknown'
            : 'dead';
        name = name.substring(0, state.start).trim();
      }
      if (_validName(name)) {
        return CopilotRequest(
          CopilotIntent.searchPublic,
          name: name,
          status: status,
        );
      }
      return const CopilotRequest(CopilotIntent.unsupported);
    }
    // A bare name preserves the existing private archive search.
    if (_validName(normalized) && normalized.split(' ').length <= 3) {
      return CopilotRequest(
        CopilotIntent.searchLocal,
        name: normalized,
        status: filter,
      );
    }
    return const CopilotRequest(CopilotIntent.unsupported);
  }

  bool _validName(String name) =>
      name.length <= 60 &&
      name.split(' ').length <= 3 &&
      RegExp(r"^[a-z0-9][a-z0-9 .'-]*$").hasMatch(name) &&
      !containsPrivateIdentifier(name);
  String _normalize(String value) => value
      .toLowerCase()
      .replaceFirst(RegExp(r'^[¿¡]+'), '')
      .replaceAll(RegExp('[áàä]'), 'a')
      .replaceAll(RegExp('[éèë]'), 'e')
      .replaceAll(RegExp('[íìï]'), 'i')
      .replaceAll(RegExp('[óòö]'), 'o')
      .replaceAll(RegExp('[úùü]'), 'u')
      .replaceAll('ñ', 'n');
}
