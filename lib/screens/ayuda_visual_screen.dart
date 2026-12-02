import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/common.dart';

class AyudaVisualScreen extends StatelessWidget {
  const AyudaVisualScreen({super.key});

  static const _referencias = [
    (
      'Condición de la fruta',
      'Consulta el criterio de condición y los porcentajes registrados en el muestreo.',
      Icons.eco_outlined,
    ),
    (
      'Apariencia',
      'Utiliza esta referencia para revisar apariencia, reempaque y rechazo.',
      Icons.visibility_outlined,
    ),
    (
      'Frutos con larva',
      'Consulta visual y criterio de larvas para registrar el conteo correspondiente.',
      Icons.bug_report_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ayuda visual')),
      body: Column(
        children: [
          const BannerConexion(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/branding/qualyx-logo.webp',
                          width: 82,
                          height: 82,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Text(
                            'Referencias visuales de evaluación de calidad',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                for (final referencia in _referencias)
                  _AyudaCard(
                    title: referencia.$1,
                    description: referencia.$2,
                    icon: referencia.$3,
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Regresar al menú principal'),
          ),
        ),
      ),
    );
  }
}

class _AyudaCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;

  const _AyudaCard({
    required this.title,
    required this.description,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            height: 160,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Icon(icon, size: 64, color: AppColors.primary),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: const TextStyle(color: AppColors.inkSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
