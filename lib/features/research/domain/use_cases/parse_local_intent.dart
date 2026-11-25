import 'dart:convert';

import 'interpret_copilot.dart';

/// A local model may propose a read-only archive operation, never a cloud call.
class ParseLocalIntent {
  const ParseLocalIntent();
  CopilotRequest? execute(String text) {
    if (text.length > 512) return null;
    try {
      final value = jsonDecode(text);
      if (value is! Map ||
          value.length != 4 ||
          value['intent'] is! String ||
          value['name'] is! String ||
          value['secondName'] is! String ||
          value['status'] is! String) {
        return null;
      }
      final name = value['name'] as String;
      final second = value['secondName'] as String;
      final status = value['status'] as String;
      bool valid(String s) =>
          s.length <= 60 && RegExp(r"^[a-zA-Z0-9 .'-]*$").hasMatch(s);
      if (!valid(name) ||
          !valid(second) ||
          !const ['', 'alive', 'dead', 'unknown'].contains(status)) {
        return null;
      }
      switch (value['intent']) {
        case 'search':
          if (second.isNotEmpty) return null;
          return CopilotRequest(
            CopilotIntent.searchLocal,
            name: name,
            status: status,
          );
        case 'readiness':
          if (name.isNotEmpty || second.isNotEmpty || status.isNotEmpty) {
            return null;
          }
          return const CopilotRequest(CopilotIntent.readiness);
        case 'compare':
          if (name.isEmpty || second.isEmpty || status.isNotEmpty) return null;
          return CopilotRequest(
            CopilotIntent.compare,
            name: name,
            secondName: second,
          );
        default:
          return null;
      }
    } on FormatException {
      return null;
    }
  }
}
