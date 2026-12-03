import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/scoring.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../../services/auth_service.dart';
import '../../services/sync_service.dart';
import '../../widgets/common.dart';
import 'anden_resumen_screen.dart';

/// Paso 2: conteo de defectos con calificacion Driscoll's EN VIVO.
/// v1.5: Condicion >5% = RECHAZO; Apariencia 15%-15.5% = REEMPAQUE y
/// 15.6% o mas = RECHAZO (regla de la clienta del 25/ago);
/// larva: 1 fruto = REEMPAQUE, 2+ = RECHAZO; total <60 pts = RECHAZO.
///
/// v1.5 (pedidos de la clienta del 25/ago):
/// - Canastos se autollena redondeando HACIA ARRIBA: 24 cajas = 1,
///   48 = 2, 62 = 3 (editable).
/// - El campo "Muestreados" pasa a ser "Embaladora" (nombre de quien
///   embalo) y aparece en el resumen y en la confirmacion final.
/// - Seccion "Muestreo general" (antes "Inocuidad y mediciones") con
///   los campos en dos filas para que las etiquetas salgan completas.
/// - Evaluador precargado con el usuario y editable.
/// - Dialogo de confirmacion con toda la informacion, sin recortes.
class AndenDefectsScreen extends StatefulWidget {
  final String cultivo;
  final String rancho;
  final String sector;
  final String variedad;
  final String presentacion;
  final String cuadrilla;
  final MuestreoAnden? registroExistente;

  const AndenDefectsScreen({
    super.key,
    required this.cultivo,
    required this.rancho,
    required this.sector,
    required this.variedad,
    required this.presentacion,
    required this.cuadrilla,
    this.registroExistente,
  });

  @override
  State<AndenDefectsScreen> createState() => _AndenDefectsScreenState();
}

class _AndenDefectsScreenState extends State<AndenDefectsScreen> {
  final _repo = MuestreoRepo();
  final _picker = ImagePicker();
  final Map<String, int> _conteos = {};
  final List<String> _fotos = [];
  final _cajas = TextEditingController();
  final _canastos = TextEditingController();
  final _frutaMuestra = TextEditingController();
  final _embaladora = TextEditingController();
  final _brix = TextEditingController();
  final _peso = TextEditingController();
  final _larva = TextEditingController(text: '0');
  final _evaluador = TextEditingController();
  bool _guardando = false;
  bool _muestreoCerrado = false;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthService>();
    final existente = widget.registroExistente;
    _evaluador.text = existente?.evaluador ?? auth.usuario?.displayName ?? '';
    if (existente != null) {
      _conteos.addAll(existente.defectos);
      _fotos.addAll(existente.fotos);
      _cajas.text = '${existente.cajasRecibidas}';
      _canastos.text = '${existente.canastos}';
      _frutaMuestra.text = '${existente.frutaMuestra}';
      _embaladora.text = existente.embaladora;
      _brix.text = existente.gradosBrix?.toString() ?? '';
      _peso.text = existente.peso?.toString() ?? '';
      _larva.text = '${existente.frutosLarva}';
    }
  }

  int get _totalFrutos => int.tryParse(_frutaMuestra.text) ?? 0;
  int get _frutosLarva => int.tryParse(_larva.text) ?? 0;
  double? get _pesoCapturado => double.tryParse(_peso.text);
  Presentacion? get _presentacion => presentacionPorNombre(widget.presentacion);

  /// Regla de la clienta (25/ago): 1 canasto muestreado por cada 24
  /// cajas recibidas O FRACCION, es decir redondeando hacia arriba
  /// (24 = 1, 48 = 2, 62 = 3). El campo queda editable por si el
  /// inspector necesita corregirlo a mano.
  void _autoCanastos() {
    final cajas = int.tryParse(_cajas.text) ?? 0;
    if (cajas <= 0) {
      _canastos.text = '';
      return;
    }
    _canastos.text = '${canastosPorCajas(cajas)}';
  }

  Future<void> _agregarFoto(ImageSource origen) async {
    final foto = await _picker.pickImage(
        source: origen, maxWidth: 1600, imageQuality: 80);
    if (foto == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final fotosDir = Directory(p.join(dir.path, 'fotos'));
    if (!fotosDir.existsSync()) fotosDir.createSync(recursive: true);
    final destino = p.join(dir.path, 'fotos',
        'ev_${DateTime.now().millisecondsSinceEpoch}${p.extension(foto.path)}');
    await File(foto.path).copy(destino);
    if (!mounted) return;
    setState(() => _fotos.add(destino));
  }

  void _menuFoto() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Tomar foto'),
            onTap: () { Navigator.pop(ctx); _agregarFoto(ImageSource.camera); },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Elegir de la galería'),
            onTap: () { Navigator.pop(ctx); _agregarFoto(ImageSource.gallery); },
          ),
        ]),
      ),
    );
  }

  /// Verificacion del peso del clamshell contra el rango de su
  /// presentacion. Estar por debajo del minimo o por encima del maximo
  /// genera REEMPAQUE por peso. Un RECHAZO provocado por otros defectos
  /// siempre conserva prioridad.
  bool get _pesoFueraDeRango {
    final pres = _presentacion;
    final peso = _pesoCapturado;
    return pres != null &&
        peso != null &&
        peso > 0 &&
        (peso < pres.pesoMinG || peso > pres.pesoMaxG);
  }

  ResultadoScore get _resultado {
    final r = calcularScoreAnden(
      conteos: _conteos,
      totalFrutos: _totalFrutos,
      frutosLarva: _frutosLarva,
    );
    if (!_pesoFueraDeRango || r.disposicion == 'RECHAZO') return r;

    final pres = _presentacion!;
    final peso = _pesoCapturado!;
    final limite = peso < pres.pesoMinG
        ? 'mínimo ${pres.pesoMinG} g'
        : 'máximo ${pres.pesoMaxG} g';
    return ResultadoScore(
      detalle: r.detalle,
      pctCondicion: r.pctCondicion,
      pctApariencia: r.pctApariencia,
      puntosCondicion: r.puntosCondicion,
      puntosApariencia: r.puntosApariencia,
      puntosTotal: r.puntosTotal,
      disposicion: 'REEMPAQUE',
      motivo:
          'Peso fuera del rango: ${peso.toStringAsFixed(1)} g ($limite)',
    );
  }

  @override
  void dispose() {
    _cajas.dispose();
    _canastos.dispose();
    _frutaMuestra.dispose();
    _embaladora.dispose();
    _brix.dispose();
    _peso.dispose();
    _larva.dispose();
    _evaluador.dispose();
    super.dispose();
  }

  void _aviso(String mensaje) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<void> _guardar() async {
    if (_totalFrutos <= 0) {
      _aviso('Indica los frutos totales inspeccionados');
      return;
    }
    final defectuosos = _conteos.values.fold<int>(0, (a, b) => a + b);
    if (defectuosos > _totalFrutos) {
      _aviso('Los frutos con defecto superan el total inspeccionado');
      return;
    }
    final r = _resultado;

    final revisado = await Navigator.push<AndenResumenResultado>(
      context,
      MaterialPageRoute(
        builder: (_) => AndenResumenScreen(
          cultivo: widget.cultivo,
          rancho: widget.rancho,
          sector: widget.sector,
          variedad: widget.variedad,
          presentacion: widget.presentacion,
          cuadrilla: widget.cuadrilla,
          embaladora: _embaladora.text.trim(),
          totalFrutos: _totalFrutos,
          frutosLarva: _frutosLarva,
          resultado: r,
          gradosBrix: double.tryParse(_brix.text),
          peso: double.tryParse(_peso.text),
          fotos: List.of(_fotos),
          evaluador: _evaluador.text.trim(),
          muestreoCerrado: _muestreoCerrado,
        ),
      ),
    );
    if (revisado == null || !mounted) return;

    _larva.text = '${revisado.frutosLarva}';
    _brix.text = revisado.gradosBrix?.toString() ?? '';
    _peso.text = revisado.peso?.toString() ?? '';
    _evaluador.text = revisado.evaluador;
    _muestreoCerrado = revisado.muestreoCerrado;
    _fotos
      ..clear()
      ..addAll(revisado.fotos);
    final rFinal = _resultado;

    setState(() => _guardando = true);
    final auth = context.read<AuthService>();
    final sync = context.read<SyncService>();
    final ahora = DateTime.now();
    final existente = widget.registroExistente;
    final registro = MuestreoAnden(
      id: existente?.id,
      uuid: existente?.uuid ??
          '${auth.usuario!.id}-${ahora.microsecondsSinceEpoch}',
      userId: existente?.userId ?? auth.usuario!.id,
      cultivo: widget.cultivo,
      rancho: widget.rancho,
      sector: widget.sector,
      variedad: widget.variedad,
      presentacion: widget.presentacion,
      cuadrilla: widget.cuadrilla,
      cajasRecibidas: int.tryParse(_cajas.text) ?? 0,
      canastos: int.tryParse(_canastos.text) ?? 0,
      frutaMuestra: _totalFrutos,
      licencia: existente?.licencia ??
          '', // Solo conserva datos históricos; ya no se captura ni se muestra.
      gradosBrix: revisado.gradosBrix,
      peso: revisado.peso,
      frutosLarva: revisado.frutosLarva,
      evaluador: revisado.evaluador,
      embaladora: _embaladora.text.trim(),
      defectos: Map.of(_conteos)..removeWhere((_, v) => v == 0),
      fotos: List.of(_fotos),
      pctCondicion: rFinal.pctCondicion,
      pctApariencia: rFinal.pctApariencia,
      puntosCondicion: rFinal.puntosCondicion,
      puntosApariencia: rFinal.puntosApariencia,
      puntosTotal: rFinal.puntosTotal,
      disposicion: rFinal.disposicion,
      motivo: rFinal.motivo,
      fecha: existente?.fecha ?? ahora,
      syncStatus: 'pendiente',
      capturadoPor: existente?.capturadoPor,
      puestoCaptura: existente?.puestoCaptura,
    );
    if (existente == null) {
      await _repo.guardarAnden(registro);
    } else {
      await _repo.actualizarAnden(registro);
    }
    await sync.refrescarPendientes();
    if (sync.conectado) await sync.sincronizar();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(widget.registroExistente == null
            ? (sync.conectado
                ? 'Muestreo guardado y enviado'
                : 'Muestreo guardado en el equipo (sin conexión)')
            : (sync.conectado
                ? 'Cambios guardados y enviados'
                : 'Cambios guardados en el equipo (sin conexión)'))));
    if (widget.registroExistente == null) {
      Navigator.popUntil(context, (route) => route.isFirst);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _resultado;
    final condicion =
        r.detalle.where((d) => d.defecto.categoria == 'condicion').toList();
    final apariencia =
        r.detalle.where((d) => d.defecto.categoria == 'apariencia').toList();

    return Scaffold(
      appBar: AppBar(
          title: Text(widget.registroExistente == null
              ? 'Muestreo - ${widget.cultivo}'
              : 'Editar Andén - ${widget.cultivo}')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              children: [
                const TituloSeccion('Muestra'),
                // Dos campos por fila: las etiquetas se leen completas
                // en cualquier telefono (pedido de la clienta).
                Row(
                  children: [
                    Expanded(
                        child: _Num(
                            c: _cajas,
                            label: 'Cajas recibidas',
                            onChanged: () => setState(_autoCanastos))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: _Num(
                            c: _canastos,
                            label: 'Canastos',
                            helper:
                                '1 por cada $kCajasPorCanasto cajas o fracción')),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                        child: _Num(
                            c: _frutaMuestra,
                            label: 'Frutos totales',
                            onChanged: () => setState(() {}))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: TextFormField(
                      controller: _embaladora,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                          labelText: 'Embaladora',
                          helperText: 'Nombre de quien embaló'),
                    )),
                  ],
                ),
                _Categoria(
                  titulo: 'Condición (rechazo si suma > 5%)',
                  resultados: condicion,
                  conteos: _conteos,
                  onChanged: (n, v) => setState(() => _conteos[n] = v),
                  dosColumnas: true,
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: _ResumenCategoria(
                    etiqueta: 'Suma condición',
                    pct: r.pctCondicion,
                    limite: kUmbralCondicion,
                    puntos: '${r.puntosCondicion} pts',
                  ),
                ),
                _Categoria(
                  titulo: 'Apariencia (reempaque 15% a 15.5%, '
                      'rechazo desde 15.6%)',
                  resultados: apariencia,
                  conteos: _conteos,
                  onChanged: (n, v) => setState(() => _conteos[n] = v),
                  dosColumnas: true,
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: _ResumenCategoria(
                    etiqueta: 'Suma apariencia',
                    pct: r.pctApariencia,
                    limite: kUmbralAparReempaque,
                    puntos: '${r.puntosApariencia} pts',
                    // Ambar dentro de la banda de reempaque, rojo desde
                    // 15.6%: el inspector ve el estado real, no solo
                    // "pasa / no pasa".
                    nivel: switch (veredictoApariencia(r.pctApariencia)) {
                      'RECHAZO' => 'danger',
                      'REEMPAQUE' => 'warn',
                      _ => 'ok',
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Muestreo en general',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(child: _Num(c: _larva, label: 'Frutos con larva')),
                          const SizedBox(width: 10),
                          Expanded(child: TextFormField(
                            controller: _brix,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Grados Brix'),
                          )),
                        ]),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _peso,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Peso (g)'),
                        ),
                        const SizedBox(height: 14),
                        const Text('Evidencia', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        if (_fotos.isNotEmpty)
                          SizedBox(
                            height: 92,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _fotos.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 8),
                              itemBuilder: (_, i) => Stack(children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.file(File(_fotos[i]), width: 92, height: 92, fit: BoxFit.cover),
                                ),
                                Positioned(
                                  top: 2, right: 2,
                                  child: InkWell(
                                    onTap: () => setState(() {
                                      File(_fotos[i]).delete().ignore();
                                      _fotos.removeAt(i);
                                    }),
                                    child: Container(
                                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                      padding: const EdgeInsets.all(4),
                                      child: const Icon(Icons.close, size: 16, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        OutlinedButton.icon(
                          onPressed: _menuFoto,
                          icon: const Icon(Icons.add_a_photo_outlined),
                          label: const Text('Agregar foto'),
                        ),
                        const SizedBox(height: 12),
                        const Text('Cierre de muestreo', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Muestreo cerrado'),
                          value: _muestreoCerrado,
                          onChanged: (v) => setState(() => _muestreoCerrado = v),
                        ),
                        const Text('Evaluador', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _evaluador,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(labelText: 'Nombre del evaluador'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: AppColors.card,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        ChipSemaforo(
                            texto: etiquetaDisposicion(r.disposicion),
                            nivel: nivelDisposicion(r.disposicion),
                            tamano: 15),
                        const SizedBox(width: 10),
                        Text('${r.puntosTotal}/$kPuntosTotales',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      r.motivo.isNotEmpty
                          ? r.motivo
                          : 'Cond ${(r.pctCondicion * 100).toStringAsFixed(1)}% - Apar ${(r.pctApariencia * 100).toStringAsFixed(1)}%',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSoft),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 140,
                child: ElevatedButton(
                  onPressed: _guardando ? null : _guardar,
                  child: _guardando
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: Colors.white))
                      : const Text('Guardar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumenCategoria extends StatelessWidget {
  final String etiqueta;
  final double pct;
  final double limite;
  final String puntos;

  /// 'ok' | 'warn' | 'danger'. Si no se indica, se deduce del limite.
  final String? nivel;
  const _ResumenCategoria({
    required this.etiqueta,
    required this.pct,
    required this.limite,
    required this.puntos,
    this.nivel,
  });

  @override
  Widget build(BuildContext context) {
    final n = nivel ?? (pct > limite ? 'danger' : 'ok');
    final (color, fondo) = switch (n) {
      'ok' => (AppColors.ok, AppColors.okBg),
      'warn' => (AppColors.warn, AppColors.warnBg),
      _ => (AppColors.danger, AppColors.dangerBg),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$etiqueta: ${(pct * 100).toStringAsFixed(1)}% / ${(limite * 100).toStringAsFixed(0)}%',
              style: TextStyle(fontWeight: FontWeight.w800, color: color),
            ),
          ),
          Text(puntos,
              style: TextStyle(fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}

class _Num extends StatelessWidget {
  final TextEditingController c;
  final String label;
  final String? helper;
  final VoidCallback? onChanged;
  const _Num(
      {required this.c, required this.label, this.helper, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: c,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label, helperText: helper),
      onChanged: (_) => onChanged?.call(),
    );
  }
}

class _Categoria extends StatelessWidget {
  final String titulo;
  final List<ResultadoDefecto> resultados;
  final Map<String, int> conteos;
  final void Function(String nombre, int valor) onChanged;
  final bool dosColumnas;

  const _Categoria({
    required this.titulo,
    required this.resultados,
    required this.conteos,
    required this.onChanged,
    this.dosColumnas = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TituloSeccion(titulo),
        if (dosColumnas)
          LayoutBuilder(
            builder: (context, constraints) {
              final ancho = (constraints.maxWidth - 8) / 2;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in resultados)
                    SizedBox(
                      width: ancho,
                      child: _ContadorDefectoCompacto(
                        resultado: r,
                        valor: conteos[r.defecto.nombre] ?? 0,
                        onChanged: (v) => onChanged(r.defecto.nombre, v),
                      ),
                    ),
                ],
              );
            },
          )
        else
          for (final r in resultados)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ContadorDefecto(
                    label: r.defecto.tolerancia != null
                        ? '${r.defecto.etiqueta} (${(r.defecto.tolerancia! * 100).toStringAsFixed(1)}%)'
                        : r.defecto.etiqueta,
                    valor: conteos[r.defecto.nombre] ?? 0,
                    onChanged: (v) => onChanged(r.defecto.nombre, v),
                  ),
                  if ((conteos[r.defecto.nombre] ?? 0) > 0)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, top: 3),
                      child: Text(
                        '${(r.pct * 100).toStringAsFixed(1)}%'
                        '${r.defecto.puntosMax > 0 ? ' - ${r.puntos} pts' : ''}',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.inkSoft),
                      ),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

class _ContadorDefectoCompacto extends StatelessWidget {
  final ResultadoDefecto resultado;
  final int valor;
  final ValueChanged<int> onChanged;

  const _ContadorDefectoCompacto({
    required this.resultado,
    required this.valor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final defecto = resultado.defecto;
    final porcentaje = (resultado.pct * 100).toStringAsFixed(1);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: valor > 0 ? AppColors.warnBg : AppColors.card,
        border: Border.all(
          color: valor > 0 ? AppColors.warn : AppColors.line,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            defecto.etiqueta,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: valor > 0 ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            defecto.tolerancia != null
                ? 'Límite ${(defecto.tolerancia! * 100).toStringAsFixed(1)}% · Resultado $porcentaje%'
                : 'Resultado $porcentaje%',
            maxLines: 2,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.inkSoft,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _ControlCompacto(
                icono: Icons.remove,
                habilitado: valor > 0,
                onTap: valor > 0 ? () => onChanged(valor - 1) : null,
              ),
              Text(
                '$valor',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              _ControlCompacto(
                icono: Icons.add,
                habilitado: true,
                onTap: () => onChanged(valor + 1),
              ),
            ],
          ),
          if (defecto.puntosMax > 0 && valor > 0)
            Text(
              '${resultado.puntos} pts',
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.inkSoft,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }
}

class _ControlCompacto extends StatelessWidget {
  final IconData icono;
  final bool habilitado;
  final VoidCallback? onTap;

  const _ControlCompacto({
    required this.icono,
    required this.habilitado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: habilitado ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icono,
          size: 18,
          color: habilitado ? AppColors.ink : AppColors.inkSoft,
        ),
      ),
    );
  }
}
