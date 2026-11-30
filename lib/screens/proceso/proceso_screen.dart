import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/scoring.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../../services/auth_service.dart';
import '../../services/sync_service.dart';
import '../../widgets/common.dart';
import 'proceso_resumen_screen.dart';

/// Muestreo de fruta proceso.
///
/// v1.5 (WhatsApp de la clienta del 25/ago):
/// - Las areas de enfoque van AL FINAL de la pantalla y sin barras ni
///   semaforo: "es solo para identificar las areas", no una metrica
///   evaluada. El % se muestra como referencia, en texto plano.
/// - Potencial empacable = suma de Verde + Quebrada + Mal formada +
///   Extra chico (ya no es 100 - total de defectos).
///
/// v1.4 (Excel calculadora_Calidad.xlsx de la clienta, hoja PROCESO, y
/// WhatsApp del 12/ago):
/// - Datos del muestreo: fecha (automatica) y rancho (lista compartida).
/// - Porcentaje de proceso: cajas y taras convertidas a kilos
///   (caja = 2.23 kg, tara = 2.6 kg); % = kg taras / kg totales, con
///   semaforo verde hasta 8% y rojo arriba de 8%.
/// - Catalogo definitivo de 25 defectos en 4 areas de enfoque,
///   agrupados por area en la captura (columna izquierda de su hoja).
/// - Al guardar se muestra primero la pantalla resumen que filtra solo
///   los defectos encontrados (tabla derecha de su hoja).
///
/// Compatibilidad: en la base (local y Supabase) se sigue guardando el
/// % por defecto en defectos_json, igual que en v1.2/v1.3. Cajas,
/// taras, rancho y pct_proceso van en columnas nuevas (null/vacio en
/// registros viejos).
class ProcesoScreen extends StatefulWidget {
  final String cultivo;
  const ProcesoScreen({super.key, required this.cultivo});

  @override
  State<ProcesoScreen> createState() => _ProcesoScreenState();
}

class _ProcesoScreenState extends State<ProcesoScreen> {
  final _repo = MuestreoRepo();
  final _catalogo = CatalogoRepo();
  final Map<String, int> _conteos = {};
  final _frutos = TextEditingController(text: '100');
  final _cajas = TextEditingController();
  final _taras = TextEditingController();
  final _cuadrilla = TextEditingController();
  final _pesoGramos = TextEditingController();
  final _larvas = TextEditingController(text: '0');
  final _empacableManual = TextEditingController();
  String _presentacion = '6 oz';
  List<String> _ranchos = [];
  String? _rancho;
  bool _guardando = false;
  final DateTime _fecha = DateTime.now();

  @override
  void initState() {
    super.initState();
    _cargarRanchos();
  }

  Future<void> _cargarRanchos() async {
    final ranchos = await _catalogo.ranchos();
    if (!mounted) return;
    setState(() => _ranchos = ranchos);
  }

  int get _totalFrutos => int.tryParse(_frutos.text) ?? 0;
  int get _totalConteos => _conteos.values.fold<int>(0, (a, b) => a + b);
  int get _nCajas => int.tryParse(_cajas.text) ?? 0;
  int get _nTaras => int.tryParse(_taras.text) ?? 0;

  ResultadoPctProceso get _pctProceso =>
      calcularPctProceso(cajas: _nCajas, taras: _nTaras);

  /// % por defecto (0..100) calculado del conteo sobre la muestra.
  Map<String, double> get _pct {
    final total = _totalFrutos;
    if (total <= 0) return const {};
    return {
      for (final e in _conteos.entries)
        if (e.value > 0) e.key: e.value / total * 100,
    };
  }

  ResultadoProceso get _r => calcularProceso(_pct);

  void _aviso(String mensaje) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<void> _guardar() async {
    if (_rancho == null || _rancho!.isEmpty) {
      _aviso('Selecciona el rancho');
      return;
    }
    if (_totalFrutos <= 0) {
      _aviso('Indica los frutos totales de la muestra');
      return;
    }
    if (_totalConteos > _totalFrutos) {
      _aviso('Los frutos con defecto superan el total de la muestra');
      return;
    }
    final empacable = double.tryParse(_empacableManual.text.replaceAll(',', '.'));
    if (empacable == null || empacable < 0 || empacable > 100) {
      _aviso('Captura el porcentaje empacable entre 0 y 100 en el formato de muestreo');
      return;
    }
    final r = _r;
    final pctP = _pctProceso;

    // v1.4: pantalla resumen (solo defectos encontrados) antes de
    // guardar, como la tabla derecha de la hoja de la clienta.
    final confirmado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProcesoResumenScreen(
          cultivo: widget.cultivo,
          rancho: _rancho!,
          fecha: _fecha,
          cajas: _nCajas > 0 ? _nCajas : null,
          taras: _nTaras > 0 ? _nTaras : null,
          pctProceso: pctP,
          presentacion: _presentacion,
          cuadrilla: _cuadrilla.text.trim(),
          muestreados: '',
          peso: double.tryParse(_pesoGramos.text.replaceAll(',', '.')),
          frutosLarva: int.tryParse(_larvas.text) ?? 0,
          pctEmpacableManual: empacable,
          frutosMuestra: _totalFrutos,
          conteos: Map.of(_conteos)..removeWhere((_, v) => v == 0),
          pct: _pct,
          resultado: r,
        ),
      ),
    );
    if (confirmado != true || !mounted) return;

    setState(() => _guardando = true);
    final auth = context.read<AuthService>();
    final sync = context.read<SyncService>();
    final ahora = DateTime.now();
    await _repo.guardarProceso(MuestreoProceso(
      uuid: '${auth.usuario!.id}-${ahora.microsecondsSinceEpoch}',
      userId: auth.usuario!.id,
      cultivo: widget.cultivo,
      frutosMuestra: _totalFrutos,
      rancho: _rancho!,
      cajas: _nCajas > 0 ? _nCajas : null,
      taras: _nTaras > 0 ? _nTaras : null,
      pctProceso: pctP.pct,
      presentacion: _presentacion,
      cuadrilla: _cuadrilla.text.trim(),
      muestreados: _muestreados.text.trim(),
      peso: double.tryParse(_pesoGramos.text.replaceAll(',', '.')),
      frutosLarva: int.tryParse(_larvas.text) ?? 0,
      pctEmpacableManual: empacable,
      defectos: _pct,
      porArea: r.porArea,
      totalDefectos: r.totalDefectos,
      potencialEmpacable: r.potencialEmpacable,
      fecha: ahora,
    ));
    await sync.refrescarPendientes();
    if (sync.conectado) await sync.sincronizar();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(sync.conectado
            ? 'Muestreo guardado y enviado'
            : 'Muestreo guardado en el equipo (sin conexión)')));
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _frutos.dispose();
    _cajas.dispose();
    _taras.dispose();
    _cuadrilla.dispose();
    _pesoGramos.dispose();
    _larvas.dispose();
    _empacableManual.dispose();
    super.dispose();
  }


  int _paso = 0;

  Widget _indicadorPaso(String titulo, int numero) {
    final activo = _paso == numero;
    return Expanded(
      child: Column(
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: activo ? AppColors.primary : AppColors.line,
            child: Text('${numero + 1}', style: TextStyle(
              color: activo ? Colors.white : AppColors.inkSoft,
              fontWeight: FontWeight.w700,
            )),
          ),
          const SizedBox(height: 5),
          Text(titulo, textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, fontWeight: activo ? FontWeight.w800 : FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _datosPage() {
    final r = _r;
    final pct = _pct;
    return ListView(
      key: const PageStorageKey('captura-datos'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      children: [
        const TituloSeccion('Captura de datos'),
        Row(children: [
          Expanded(child: InputDecorator(
            decoration: const InputDecoration(labelText: 'Fecha'),
            child: Text(DateFormat('dd/MM/yyyy').format(_fecha)),
          )),
          const SizedBox(width: 10),
          Expanded(child: DropdownButtonFormField<String>(
            value: _rancho,
            decoration: const InputDecoration(labelText: 'Rancho'),
            items: [for (final v in _ranchos) DropdownMenuItem(value: v, child: Text(v))],
            onChanged: (v) => setState(() => _rancho = v),
          )),
        ]),
        const SizedBox(height: 12),
        TextFormField(
          controller: _frutos,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: 'Frutos inspeccionados'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        for (final area in kAreasActivas) ...[
          TituloSeccion('Defectos - ${kEtiquetaArea[area] ?? area}'),
          for (final d in kDefectosProceso)
            if (d.area == area)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ContadorDefecto(
                      label: d.etiqueta,
                      valor: _conteos[d.nombre] ?? 0,
                      onChanged: (v) => setState(() => _conteos[d.nombre] = v),
                    ),
                    if ((_conteos[d.nombre] ?? 0) > 0)
                      Padding(
                        padding: const EdgeInsets.only(left: 4, top: 3),
                        child: Text(
                          _totalFrutos > 0
                            ? '${(pct[d.nombre] ?? 0).toStringAsFixed(1)}% de la muestra'
                            : 'Indica los frutos totales para calcular el %',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
                        ),
                      ),
                  ],
                ),
              ),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(children: [
              const Text('Áreas de enfoque: referencia del origen de cada defecto.'),
              for (final area in kAreasActivas)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    Expanded(child: Text(kEtiquetaArea[area] ?? area)),
                    Text('${(r.porArea[area] ?? 0).toStringAsFixed(1)} %'),
                  ]),
                ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _formatoPage() {
    return ListView(
      key: const PageStorageKey('formato-muestreo'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      children: [
        const TituloSeccion('Formato de muestreo'),
        DropdownButtonFormField<String>(
          value: _presentacion,
          decoration: const InputDecoration(labelText: 'Presentación'),
          items: const ['6 oz', '6z'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: (v) => setState(() => _presentacion = v ?? '6 oz'),
        ),
        const SizedBox(height: 12),
        TextFormField(controller: _cuadrilla, decoration: const InputDecoration(labelText: 'Cuadrilla embaladora')),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextFormField(
            controller: _pesoGramos,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
            decoration: const InputDecoration(labelText: 'Peso en gramos'),
          )),
          const SizedBox(width: 10),
          Expanded(child: TextFormField(
            controller: _larvas,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Frutos con larvas'),
          )),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextFormField(
            controller: _cajas,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Cajas'),
            onChanged: (_) => setState(() {}),
          )),
          const SizedBox(width: 10),
          Expanded(child: TextFormField(
            controller: _taras,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Taras'),
            onChanged: (_) => setState(() {}),
          )),
        ]),
        const SizedBox(height: 12),
        TextFormField(
          controller: _empacableManual,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          decoration: const InputDecoration(
            labelText: 'Porcentaje empacable (%)',
            helperText: 'Captura manual obligatoria, de 0 a 100',
          ),
        ),
        const SizedBox(height: 12),
        Text('Porcentaje de proceso: ${_pctProceso.pct?.toStringAsFixed(1) ?? '-'}%',
          style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Fruta proceso - ${widget.cultivo}')),
      body: Column(children: [
        const BannerConexion(),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
          child: Row(children: [
            _indicadorPaso('Captura de datos', 0),
            _indicadorPaso('Formato', 1),
            _indicadorPaso('Resultado', 2),
          ]),
        ),
        Expanded(child: _paso == 0 ? _datosPage() : _formatoPage()),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: Row(children: [
            if (_paso > 0)
              Expanded(child: OutlinedButton(
                onPressed: _guardando ? null : () => setState(() => _paso = 0),
                child: const Text('Regresar'),
              )),
            if (_paso > 0) const SizedBox(width: 10),
            Expanded(child: ElevatedButton(
              onPressed: _guardando ? null : () {
                if (_paso == 0) {
                  if (_rancho == null || _rancho!.isEmpty) {
                    _aviso('Selecciona el rancho');
                    return;
                  }
                  if (_totalFrutos <= 0 || _totalConteos > _totalFrutos) {
                    _aviso('Revisa el total de frutos inspeccionados y los defectos capturados');
                    return;
                  }
                  setState(() => _paso = 1);
                } else {
                  _guardar();
                }
              },
              child: Text(_paso == 0 ? 'Continuar al formato' : 'Ver resultado'),
            )),
          ]),
        ),
      ]),
    );
  }
}
