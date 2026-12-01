import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../services/auth_service.dart';
import '../widgets/qualyx_brand.dart';
import 'login_screen.dart';
import 'home_screen.dart';

class AppEntryScreen extends StatefulWidget {
  const AppEntryScreen({super.key});

  @override
  State<AppEntryScreen> createState() => _AppEntryScreenState();
}

class _AppEntryScreenState extends State<AppEntryScreen> {
  bool _splash = true;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) setState(() => _splash = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_splash) {
      return const Scaffold(
        body: Center(child: QualyxLogo(size: 164)),
      );
    }
    return Consumer<AuthService>(
      builder: (_, auth, __) {
        if (auth.autenticado) return const HomeScreen();
        return const CropSelectionScreen();
      },
    );
  }
}

class CropSelectionScreen extends StatelessWidget {
  const CropSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const QualyxLogo(size: 138),
                const SizedBox(height: 26),
                Text('Selecciona el cultivo',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800)),
                const SizedBox(height: 18),
                _CropButton(label: 'Frambuesa', enabled: true,
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text(
                      'Selecciona tu tipo de acceso: administradora o trabajador.')))),
                const SizedBox(height: 10),
                const _CropButton(label: 'Zarzamora'),
                const SizedBox(height: 10),
                const _CropButton(label: 'Fresa'),
                const SizedBox(height: 10),
                const _CropButton(label: 'Arándano'),
                const SizedBox(height: 14),
                const Text('Por el momento, solo Frambuesa está habilitada.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.inkSoft, fontSize: 12)),
                const SizedBox(height: 26),
                Text('Iniciar sesión', style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const LoginScreen(expectedRole: 'admin'))),
                    icon: const Icon(Icons.admin_panel_settings_outlined),
                    label: const Text('Ingresar como administradora'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const LoginScreen(expectedRole: 'usuario'))),
                    icon: const Icon(Icons.badge_outlined),
                    label: const Text('Ingresar como trabajador'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CropButton extends StatelessWidget {
  final String label;
  final bool enabled;
  final VoidCallback? onTap;
  const _CropButton({required this.label, this.enabled = false, this.onTap});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: enabled ? onTap : null,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
        backgroundColor: enabled ? const Color(0xFFFFE7F0) : Colors.white,
        side: BorderSide(
          color: enabled ? AppColors.primary : AppColors.line,
          width: enabled ? 1.7 : 1,
        ),
      ),
      icon: Icon(
        Icons.circle,
        size: 12,
        color: enabled ? AppColors.primary : AppColors.inkSoft,
      ),
      label: Text(label),
    ),
  );
}
