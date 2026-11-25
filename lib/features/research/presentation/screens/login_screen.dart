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
                Icon(
                  Icons.blur_circular,
                  size: 58,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 30),
                Text(
                  'VERSEKIT',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    letterSpacing: 4,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tu universo de investigación.',
                  style: Theme.of(context).textTheme.displaySmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Explora. Descubre. Conserva.\nTu espacio te espera en este dispositivo.',
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: phone,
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
                const Text(
                  'Incluye el código de país con + o 00. Sin prefijo, 10 dígitos usan +52.',
                  style: TextStyle(color: Colors.white70),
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
                const SizedBox(height: 18),
                const Text(
                  'Este acceso identifica espacios locales; no protege tus datos como una cuenta segura.',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
