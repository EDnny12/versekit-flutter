import 'package:material_ui/material_ui.dart';

import '../../domain/entities/character.dart';
import '../../domain/use_cases/research_use_cases.dart';
import '../../../../core/errors/failure.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onLogin});
  final Future<void> Function(String, String) onLogin;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final phone = TextEditingController();
  final code = TextEditingController();
  String? error, codeError;
  bool verifying = false, busy = false;
  @override
  void dispose() {
    phone.dispose();
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bienvenido a VerseKit',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Abre tu espacio de investigación en este dispositivo.',
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: phone,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (error != null) setState(() => error = null);
                  },
                  autofillHints: const [AutofillHints.telephoneNumber],
                  decoration: InputDecoration(
                    labelText: 'Número de celular',
                    hintText: '+52 55 1234 5678',
                    errorText: error,
                    prefixIcon: const Icon(Icons.phone_android),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Incluye el código de país con + o 00. Sin prefijo, 10 dígitos usan +52.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 22),
                if (verifying)
                  Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Verificación simulada: no se enviará ningún SMS. Usa el código de demostración $demoCode.',
                      ),
                    ),
                  ),
                if (verifying) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: code,
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (codeError != null) setState(() => codeError = null);
                    },
                    decoration: InputDecoration(
                      labelText: 'Código de demostración',
                      errorText: codeError,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: busy
                        ? null
                        : () async {
                            final normalized = normalizePhone(phone.text);
                            if (normalized == null) {
                              setState(
                                () => error = 'Introduce un número válido con código de país.',
                              );
                              return;
                            }
                            if (!verifying) {
                              setState(() {
                                error = null;
                                verifying = true;
                              });
                              return;
                            }
                            setState(() {
                              busy = true;
                              codeError = null;
                            });
                            try {
                              await widget.onLogin(normalized, code.text);
                            } on Failure catch (failure) {
                              if (mounted &&
                                  failure.code == FailureCode.invalidCode) {
                                setState(
                                  () => codeError =
                                      'Usa el código de demostración $demoCode.',
                                );
                              } else if (mounted &&
                                  failure.code == FailureCode.invalidInput) {
                                setState(
                                  () => error = 'Introduce un número válido con código de país.',
                                );
                              }
                            }
                            if (mounted) setState(() => busy = false);
                          },
                    child: Text(
                      verifying ? 'Confirmar acceso simulado' : 'Continuar',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
