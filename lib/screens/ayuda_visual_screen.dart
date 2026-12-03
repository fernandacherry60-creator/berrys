import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Ayuda visual local basada exclusivamente en el catálogo de defectos
/// que ya utiliza QUALYX. No modifica ni calcula resultados del muestreo.
class AyudaVisualScreen extends StatelessWidget {
  const AyudaVisualScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final condicion = kDefectosAnden
        .where((d) => d.categoria == 'condicion')
        .toList();
    final apariencia = kDefectosAnden
        .where((d) => d.categoria == 'apariencia')
        .toList();
    final procesoPorArea = <String, List<DefectoProceso>>{
      for (final area in kAreasActivas)
        area: kDefectosProceso.where((d) => d.area == area).toList(),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Ayuda visual')),
      body: Column(
        children: [
          const BannerConexion(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/branding/qualyx-logo.webp',
                          width: 76,
                          height: 76,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.eco_outlined,
                            size: 64,
                            color: AppColors.berry,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Guía de consulta de calidad',
                                  style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800)),
                              SizedBox(height: 5),
                              Text(
                                'Selecciona una sección para consultar los defectos registrados en el catálogo de QUALYX.',
                                style: TextStyle(color: AppColors.inkSoft),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 14, 16, 8),
                        child: Text(
                          'Ayuda visual oficial · Defectos en frambuesa',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                      InteractiveViewer(
                        minScale: 1,
                        maxScale: 4,
                        child: Image.asset(
                          'assets/ayuda visual/ayuda_visual_frambuesa_pagina_1.png',
                          width: double.infinity,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('No se pudo cargar la lámina de defectos.'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 14, 16, 8),
                        child: Text(
                          'Escala de colores y pesos requeridos',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                      InteractiveViewer(
                        minScale: 1,
                        maxScale: 4,
                        child: Image.asset(
                          'assets/ayuda visual/ayuda_visual_frambuesa_pagina_2.png',
                          width: double.infinity,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('No se pudo cargar la lámina de colores y pesos.'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _GrupoVisual(
                  titulo: 'Andenes · Condición',
                  descripcion: 'Defectos que se evalúan en la condición de la fruta.',
                  icono: Icons.health_and_safety_outlined,
                  color: AppColors.danger,
                  nombres: [for (final d in condicion) d.etiqueta],
                ),
                const SizedBox(height: 10),
                _GrupoVisual(
                  titulo: 'Andenes · Apariencia',
                  descripcion: 'Características visuales evaluadas en apariencia.',
                  icono: Icons.visibility_outlined,
                  color: AppColors.berry,
                  nombres: [for (final d in apariencia) d.etiqueta],
                ),
                const SizedBox(height: 10),
                for (final entry in procesoPorArea.entries) ...[
                  _GrupoVisual(
                    titulo: 'Fruta proceso · ${kEtiquetaArea[entry.key] ?? entry.key}',
                    descripcion: 'Defectos incluidos en el área de enfoque.',
                    icono: _iconoArea(entry.key),
                    color: AppColors.primaryLight,
                    nombres: [for (final d in entry.value) d.etiqueta],
                  ),
                  const SizedBox(height: 10),
                ],
                Card(
                  color: AppColors.surface,
                  child: const Padding(
                    padding: EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, color: AppColors.inkSoft),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Esta guía muestra los nombres y las categorías del catálogo vigente. No sustituye los criterios ni las decisiones del evaluador.',
                            style: TextStyle(color: AppColors.inkSoft),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: OutlinedButton.icon(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Regresar al menú principal'),
        ),
      ),
    );
  }

  static IconData _iconoArea(String area) {
    switch (area) {
      case 'Cosecha':
        return Icons.grass_outlined;
      case 'Agronomia':
        return Icons.spa_outlined;
      case 'Actividades':
        return Icons.agriculture_outlined;
      case 'Inocuidad':
        return Icons.clean_hands_outlined;
      default:
        return Icons.category_outlined;
    }
  }
}

class _GrupoVisual extends StatelessWidget {
  final String titulo;
  final String descripcion;
  final IconData icono;
  final Color color;
  final List<String> nombres;

  const _GrupoVisual({
    required this.titulo,
    required this.descripcion,
    required this.icono,
    required this.color,
    required this.nombres,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color.withOpacity(0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icono, color: color, size: 27),
        ),
        title: Text(titulo,
            style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(descripcion),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        children: [
          for (final nombre in nombres)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 7),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Icon(Icons.remove_red_eye_outlined,
                      size: 19, color: color),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(nombre,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
