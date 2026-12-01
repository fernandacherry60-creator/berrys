import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../services/auth_service.dart';
import '../widgets/qualyx_brand.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _usuario = TextEditingController();
  final _password = TextEditingController();
  bool _ocultar = true;
  bool _cargando = false;
  String? _error;
  String? _rolSeleccionado;

  @override
  void dispose() {
    _usuario.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    final auth = context.read<AuthService>();
    var error = await auth.login(_usuario.text, _password.text);
    if (error == null) {
      final esAdmin = auth.usuario?.esAdmin ?? false;
      final rolCorrecto = _rolSeleccionado == 'admin' ? esAdmin : !esAdmin;
      if (!rolCorrecto) {
        await auth.logout();
        error = _rolSeleccionado == 'admin'
            ? 'Esta cuenta no tiene permisos de administradora.'
            : 'Esta cuenta no tiene permisos de trabajador.';
      }
    }
    if (!mounted) return;
    setState(() {
      _cargando = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: QualyxLogo(width: 300, height: 276)),
                  const SizedBox(height: 12),
                  if (_rolSeleccionado == null) ...[
                    Text('Selecciona tu tipo de acceso',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => setState(() {
                        _rolSeleccionado = 'admin';
                        _error = null;
                      }),
                      icon: const Icon(Icons.admin_panel_settings_outlined),
                      label: const Text('Ingresar como Administrador'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => setState(() {
                        _rolSeleccionado = 'usuario';
                        _error = null;
                      }),
                      icon: const Icon(Icons.badge_outlined),
                      label: const Text('Ingresar como Trabajador'),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Elige el acceso correspondiente a la cuenta que te proporcionaron.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ] else ...[
                    Text(
                      _rolSeleccionado == 'admin'
                          ? 'Acceso de Administrador'
                          : 'Acceso de Trabajador',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 22),
                    Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _usuario,
                            autofillHints: const [AutofillHints.email],
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Correo',
                              prefixIcon: Icon(Icons.mail_outline),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Escribe tu correo'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _password,
                            obscureText: _ocultar,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _entrar(),
                            decoration: InputDecoration(
                              labelText: 'Contraseña',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(_ocultar
                                    ? Icons.visibility
                                    : Icons.visibility_off),
                                onPressed: () =>
                                    setState(() => _ocultar = !_ocultar),
                                tooltip: _ocultar ? 'Mostrar' : 'Ocultar',
                              ),
                            ),
                            validator: (v) => (v == null || v.isEmpty)
                                ? 'Escribe tu contraseña'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          if (_error != null)
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.dangerBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  color: AppColors.danger,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _cargando ? null : _entrar,
                            child: _cargando
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Iniciar sesión'),
                          ),
                          if (_rolSeleccionado == 'usuario') ...[
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const RegisterScreen(),
                                ),
                              ),
                              child: const Text(
                                  'Crear cuenta con código de ingreso'),
                            ),
                          ],
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: () => setState(() {
                              _rolSeleccionado = null;
                              _error = null;
                              _usuario.clear();
                              _password.clear();
                            }),
                            child: const Text('Cambiar tipo de acceso'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  Text(
                    'Los muestreos se guardan en el equipo para trabajar sin internet.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
