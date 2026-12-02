import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/repositories.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import 'anden_defects_screen.dart';

/// Paso 1 del muestreo de anden: identificacion de la tarima.
/// Estructura oficial del cliente: Rancho (catalogo), Sector (manual),
/// Variedad y Presentacion (catalogo), Cuadrilla (manual).
/// v1.3: la Licencia se captura al final de la pantalla de defectos
/// (pedido de la clienta).
class AndenFormScreen extends StatefulWidget {
  final String cultivo;
  const AndenFormScreen({super.key, required this.cultivo});

  @override
  State<AndenFormScreen> createState() => _AndenFormScreenState();
}

class _AndenFormScreenState extends State<AndenFormScreen> {
  final _repo = CatalogoRepo();
  final _form = GlobalKey<FormState>();

  List<String> _ranchos = [];
  List<String> _variedades = [];

  String? _rancho;
  String? _variedad;
  String? _presentacion;
  final _sector = TextEditingController();
  final _cuadrilla = TextEditingController();
  int _userId = 0;
  bool _hayDatosPrevios = false;

  String _key(String campo) => 'anden_last_${widget.cultivo}_${_userId}_$campo';

  @override
  void initState() {
    super.initState();
    _userId = context.read<AuthService>().usuario?.id ?? 0;
    _cargar();
  }

  Future<void> _cargar() async {
    final ranchos = await _repo.ranchos();
    final variedades = await _repo.variedades(widget.cultivo);
    final prefs = await SharedPreferences.getInstance();
    final ranchoPrevio = prefs.getString(_key('rancho'));
    final sectorPrevio = prefs.getString(_key('sector'));
    final variedadPrevia = prefs.getString(_key('variedad'));
    final presentacionPrevia = prefs.getString(_key('presentacion'));
    final cuadrillaPrevia = prefs.getString(_key('cuadrilla'));
    if (!mounted) return;
    setState(() {
      _ranchos = ranchos;
      _variedades = variedades;
      if (ranchoPrevio != null && ranchos.contains(ranchoPrevio)) {
        _rancho = ranchoPrevio;
      }
      if (variedadPrevia != null && variedades.contains(variedadPrevia)) {
        _variedad = variedadPrevia;
      }
      if (presentacionPrevia != null &&
          kPresentaciones.any((p) => p.nombre == presentacionPrevia)) {
        _presentacion = presentacionPrevia;
      }
      _sector.text = sectorPrevio ?? '';
      _cuadrilla.text = cuadrillaPrevia ?? '';
      _hayDatosPrevios = ranchoPrevio != null ||
          sectorPrevio != null ||
          variedadPrevia != null ||
          presentacionPrevia != null ||
          cuadrillaPrevia != null;
    });
  }

  Future<void> _continuar() async {
    if (!_form.currentState!.validate()) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key('rancho'), _rancho!);
    await prefs.setString(_key('sector'), _sector.text.trim());
    await prefs.setString(_key('variedad'), _variedad!);
    await prefs.setString(_key('presentacion'), _presentacion!);
    await prefs.setString(_key('cuadrilla'), _cuadrilla.text.trim());
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AndenDefectsScreen(
          cultivo: widget.cultivo,
          rancho: _rancho!,
          sector: _sector.text.trim(),
          variedad: _variedad!,
          presentacion: _presentacion!,
          cuadrilla: _cuadrilla.text.trim(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _sector.dispose();
    _cuadrilla.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.cultivo[widget.cultivo] ?? AppColors.primary;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('Andenes'),
            const SizedBox(width: 10),
            ChipSemaforo(texto: widget.cultivo, nivel: 'ok', tamano: 13),
          ],
        ),
      ),
      body: Column(
        children: [
          const BannerConexion(),
          Expanded(
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  const TituloSeccion('Origen de la fruta'),
                  if (_hayDatosPrevios)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.okBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Se cargaron los datos del último Andén. Puedes reutilizarlos o modificarlos antes de continuar.',
                        style: TextStyle(color: AppColors.ok, fontWeight: FontWeight.w600),
                      ),
                    ),
                  DropdownButtonFormField<String>(
                    value: _rancho,
                    decoration: const InputDecoration(labelText: 'Rancho'),
                    items: [
                      for (final r in _ranchos)
                        DropdownMenuItem(value: r, child: Text(r))
                    ],
                    onChanged: (v) => setState(() => _rancho = v),
                    validator: (v) => v == null ? 'Selecciona el rancho' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _sector,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                        labelText: 'Sector',
                        helperText: 'Se escribe manualmente'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Escribe el sector'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: _variedad,
                    decoration: const InputDecoration(labelText: 'Variedad'),
                    items: [
                      for (final v in _variedades)
                        DropdownMenuItem(value: v, child: Text(v))
                    ],
                    onChanged: (v) => setState(() => _variedad = v),
                    validator: (v) =>
                        v == null ? 'Selecciona la variedad' : null,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: _presentacion,
                    decoration:
                        const InputDecoration(labelText: 'Presentación'),
                    items: [
                      for (final p in kPresentaciones)
                        DropdownMenuItem(
                            value: p.nombre, child: Text(p.nombre))
                    ],
                    onChanged: (v) => setState(() => _presentacion = v),
                    validator: (v) =>
                        v == null ? 'Selecciona la presentacion' : null,
                  ),
                  const TituloSeccion('Recepción'),
                  TextFormField(
                    controller: _cuadrilla,
                    textCapitalization: TextCapitalization.words,
                    decoration:
                        const InputDecoration(labelText: 'Cuadrilla'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Escribe la cuadrilla'
                        : null,
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 10, 20, 14),
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            minimumSize: const Size.fromHeight(56),
          ),
          onPressed: _continuar,
          icon: const Icon(Icons.arrow_forward),
          label: const Text('Continuar al muestreo'),
        ),
      ),
    );
  }
}
