import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/research_providers.dart';
import '../../domain/entities/character.dart';
import '../providers/composition_providers.dart';
import '../widgets/research_content.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    required this.onContinue,
    required this.onNavigate,
    required this.onSignOut,
  });
  final VoidCallback onContinue;
  final void Function(int) onNavigate;
  final VoidCallback onSignOut;
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(publicConnectionProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(
      researchControllerProvider.select((s) => s.value?.saved ?? const []),
    );
    final phone = ref.watch(
      researchControllerProvider.select((s) => s.value?.profile?.phone ?? ''),
    );
    final masked = phone.length >= 4 ? maskPhone(phone) : '••••';
    final connection = ref.watch(publicConnectionProvider);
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
                if (Theme.of(context).platform == TargetPlatform.android)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      sizeVariant: ButtonSizeVariant.medium,
                      shapeVariant: ButtonShapeVariant.round,
                    ),
                    onPressed: widget.onContinue,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Continuar investigación'),
                  )
                else
                  FilledButton.icon(
                    onPressed: widget.onContinue,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Continuar investigación'),
                  ),
              ],
            ),
          ),
        ),
        ListTile(
          title: Text('Espacio local · $masked'),
          subtitle: Text(switch (connection) {
            ConnectivityState.offline => 'Sin conexión',
            ConnectivityState.confirmed => 'Conexión confirmada',
            ConnectivityState.unknown => 'Conexión sin confirmar',
          }),
          trailing: TextButton(
            onPressed: widget.onSignOut,
            child: const Text('Cambiar'),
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
            onTap: () => widget.onNavigate(3),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.travel_explore),
            title: const Text('Explorar personajes'),
            subtitle: const Text('Catálogo público de Rick and Morty'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => widget.onNavigate(1),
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
