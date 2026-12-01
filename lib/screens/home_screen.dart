import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../services/auth_service.dart';
import '../widgets/common.dart';
import '../widgets/qualyx_brand.dart';
import 'admin_screen.dart';
import 'dashboard_screen.dart';
import 'anden/anden_form_screen.dart';
import 'calculadora_screen.dart';
import 'historial_screen.dart';
import 'proceso/proceso_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final nombre = auth.usuario?.displayName ?? '';
    final esAdmin = auth.usuario?.esAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('QUALYX'),
        actions: [
          IconButton(
            tooltip: 'Resumen',
            icon: const Icon(Icons.insights_outlined),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const DashboardScreen())),
          ),
          IconButton(
            tooltip: 'Historial',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const HistorialScreen())),
          ),
          if (esAdmin)
            IconButton(
              tooltip: 'Administracion',
              icon: const Icon(Icons.admin_panel_settings_outlined),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AdminScreen())),
            ),
          IconButton(
            tooltip: 'Cerrar sesion',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final salir = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Cerrar sesion'),
                  content: const Text('Tus datos guardados no se pierden.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancelar')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Salir')),
                  ],
                ),
              );
              if (salir == true && context.mounted) {
                await context.read<AuthService>().logout();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const BannerConexion(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
              children: [
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: QualyxLogo(size: 104),
                  ),
                ),
                Text('Hola, $nombre',
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center),
                const SizedBox(height: 4),
                Text(
                  esAdmin ? 'PANEL DE ADMINISTRADOR' : 'PANEL DE TRABAJADOR',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    letterSpacing: 1.1, fontWeight: FontWeight.w800,
                    color: AppColors.primary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        const QualyxLogo(size: 42, showText: false),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Cultivo activo', style: TextStyle(
                                color: AppColors.inkSoft, fontSize: 12)),
                              Text('Frambuesa', style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                        const Chip(
                          avatar: Icon(Icons.check_circle, size: 16,
                              color: AppColors.ok),
                          label: Text('Disponible'),
                          visualDensity: VisualDensity.compact,
                          backgroundColor: AppColors.okBg,
                          side: BorderSide.none,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _ModuloCard(
                  icono: Icons.local_shipping_outlined,
                  titulo: 'Andenes',
                  descripcion:
                      'Muestreo en recepcion: score de condicion y apariencia, disposicion de la tarima.',
                  onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) =>
                      const AndenFormScreen(cultivo: 'Frambuesa'))),
                ),
                const SizedBox(height: 10),
                _ModuloCard(
                  icono: Icons.science_outlined,
                  titulo: 'Fruta proceso',
                  descripcion:
                      'Conteo de frutos por defecto, áreas de enfoque y potencial empacable.',
                  onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) =>
                      const ProcesoScreen(cultivo: 'Frambuesa'))),
                ),
                const SizedBox(height: 10),
                _ModuloCard(
                  icono: Icons.calculate_outlined,
                  titulo: 'Calculadora de defectos',
                  descripcion:
                      'Simula un muestreo: porcentajes, puntos y disposición al instante, sin guardar registros.',
                  onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const CalculadoraScreen())),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuloCard extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String descripcion;
  final VoidCallback onTap;

  const _ModuloCard({
    required this.icono,
    required this.titulo,
    required this.descripcion,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shadowColor: AppColors.primary.withOpacity(.13),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(.18),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icono, color: Colors.white, size: 25),
          ),
          title: Text(titulo,
              style: Theme.of(context).textTheme.titleMedium),
          subtitle: const Text('Toca para desplegar opciones'),
          trailing: const Icon(Icons.keyboard_arrow_down_rounded, size: 28),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(descripcion,
                  style: Theme.of(context).textTheme.bodySmall),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Abrir módulo'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
