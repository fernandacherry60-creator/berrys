import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'login_screen.dart';

/// Primera pantalla solicitada por la clienta: selección de cultivo.
/// Solo Frambuesa está habilitada en esta versión.
class CultivoSelectionScreen extends StatefulWidget {
  const CultivoSelectionScreen({super.key});

  @override
  State<CultivoSelectionScreen> createState() => _CultivoSelectionScreenState();
}

class _CultivoSelectionScreenState extends State<CultivoSelectionScreen> {
  bool _frambuesaSeleccionada = false;

  @override
  Widget build(BuildContext context) {
    if (_frambuesaSeleccionada) return const LoginScreen();
    final cultivos = <({String nombre, IconData icono, bool activo})>[
      (nombre: 'Frambuesa', icono: Icons.grain, activo: true),
      (nombre: 'Zarzamora', icono: Icons.bubble_chart, activo: false),
      (nombre: 'Fresa', icono: Icons.local_florist, activo: false),
      (nombre: 'Arándano', icono: Icons.circle, activo: false),
    ];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          children: [
            const SizedBox(height: 12),
            Center(
              child: Image.asset(
                'assets/branding/qualyx-logo.webp',
                height: 150,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Text(
                  'QUALYX\nCONTROL DE CALIDAD · BERRIES',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Selecciona el cultivo',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Elige el cultivo que vas a muestrear.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 22),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.18,
              children: [
                for (final cultivo in cultivos)
                  Opacity(
                    opacity: cultivo.activo ? 1 : 0.45,
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: cultivo.activo ? () => setState(() => _frambuesaSeleccionada = true) : null,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                cultivo.icono,
                                size: 42,
                                color: AppColors.primary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                cultivo.nombre,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                              if (!cultivo.activo) ...[
                                const SizedBox(height: 4),
                                const Text(
                                  'Próximamente',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.inkSoft,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const Center(
              child: Text(
                'Frambuesa disponible',
                style: TextStyle(
                  color: AppColors.ok,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
