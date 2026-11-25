import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/research_providers.dart';
import '../widgets/research_content.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    required this.onContinue,
    required this.onNavigate,
  });
  final VoidCallback onContinue;
  final void Function(int) onNavigate;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(
      researchControllerProvider.select((s) => s.value?.saved ?? const []),
    );
    return researchFrame(
      context,
      'Multiverse Intelligence',
      'Tu próxima misión empieza aquí.',
      [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _OrbitalMark(),
                const SizedBox(height: 18),
                Text(
                  'VERSEKIT / CENTRO DE OPERACIONES',
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(letterSpacing: 1.5),
                ),
                const SizedBox(height: 8),
                Text(
                  'Explora. Descubre. Conserva.',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tu espacio de investigación está listo para acompañarte, incluso cuando la conexión falla.',
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onContinue,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Continuar investigación'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'PREPARACIÓN DE EXPEDICIÓN',
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(letterSpacing: 1.2),
        ),
        const SizedBox(height: 10),
        Card(
          child: ListTile(
            leading: const Icon(Icons.bookmark_outline),
            title: Text('${saved.length} expedientes disponibles'),
            subtitle: Text(
              saved.isEmpty
                  ? 'Guarda una ficha para consultarla sin conexión.'
                  : 'Texto guardado en este dispositivo · imágenes requieren conexión',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => onNavigate(3),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.travel_explore),
            title: const Text('Explorar personajes'),
            subtitle: const Text('Catálogo público de Rick and Morty'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => onNavigate(1),
          ),
        ),
      ],
    );
  }
}

// A static mark keeps the identity visible without a continuous animation loop.
class _OrbitalMark extends StatelessWidget {
  const _OrbitalMark();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 86,
      height: 64,
      child: CustomPaint(
        painter: _OrbitPainter(Theme.of(context).colorScheme.primary),
      ),
    ),
  );
}

class _OrbitPainter extends CustomPainter {
  const _OrbitPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final stroke = Paint()
      ..color = color.withValues(alpha: .65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-.45);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 80, height: 35),
      stroke,
    );
    canvas.rotate(.9);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 80, height: 35),
      stroke,
    );
    canvas.restore();
    canvas.drawCircle(center, 7, Paint()..color = color);
    canvas.drawCircle(
      Offset(center.dx + 30, center.dy - 15),
      3,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_OrbitPainter oldDelegate) => oldDelegate.color != color;
}
