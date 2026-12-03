import 'package:flutter/material.dart';

/// Ayuda visual de frambuesa: muestra únicamente las dos láminas oficiales.
class AyudaVisualScreen extends StatefulWidget {
  const AyudaVisualScreen({super.key});

  @override
  State<AyudaVisualScreen> createState() => _AyudaVisualScreenState();
}

class _AyudaVisualScreenState extends State<AyudaVisualScreen> {
  String? _imagenSeleccionada;

  static const _gamaColores =
      'assets/ayuda visual/ayuda_visual_frambuesa_pagina_2.png';
  static const _defectos =
      'assets/ayuda visual/ayuda_visual_frambuesa_pagina_1.png';

  @override
  Widget build(BuildContext context) {
    final seleccion = _imagenSeleccionada;
    final esGama = seleccion == _gamaColores;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ayuda visual'),
        leading: seleccion == null
            ? null
            : IconButton(
                tooltip: 'Volver',
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _imagenSeleccionada = null),
              ),
      ),
      body: seleccion == null
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  _OpcionAyudaVisual(
                    texto: 'Gama de colores frambuesa',
                    onPressed: () =>
                        setState(() => _imagenSeleccionada = _gamaColores),
                  ),
                  const SizedBox(height: 16),
                  _OpcionAyudaVisual(
                    texto: 'Defectos de frambuesa',
                    onPressed: () =>
                        setState(() => _imagenSeleccionada = _defectos),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Text(
                    esGama ? 'Gama de colores frambuesa' : 'Defectos de frambuesa',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                Expanded(
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 5,
                    child: Center(
                      child: Image.asset(
                        seleccion,
                        fit: BoxFit.contain,
                        width: double.infinity,
                        errorBuilder: (context, error, stackTrace) =>
                            const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('No se pudo cargar la imagen.'),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _OpcionAyudaVisual extends StatelessWidget {
  final String texto;
  final VoidCallback onPressed;

  const _OpcionAyudaVisual({
    required this.texto,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: FilledButton(
        onPressed: onPressed,
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
