import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/scoring.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/repositories.dart';
import '../widgets/common.dart';
import 'anden/anden_defects_screen.dart';
import 'proceso/proceso_screen.dart';

/// Listado administrativo para corregir registros existentes de Andenes
/// y Fruta proceso. La edición conserva el UUID y el usuario capturista.
class AdminRegistrosScreen extends StatefulWidget {
  const AdminRegistrosScreen({super.key});

  @override
  State<AdminRegistrosScreen> createState() => _AdminRegistrosScreenState();
}

class _AdminRegistrosScreenState extends State<AdminRegistrosScreen>
    with SingleTickerProviderStateMixin {
  final _repo = MuestreoRepo();
  late final TabController _tabs = TabController(length: 2, vsync: this);
  List<MuestreoAnden> _anden = [];
  List<MuestreoProceso> _proceso = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final anden = await _repo.listarAnden();
    final proceso = await _repo.listarProceso();
    if (!mounted) return;
    setState(() {
      _anden = anden;
      _proceso = proceso;
      _cargando = false;
    });
  }

  Future<void> _editarAnden(MuestreoAnden m) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => AndenDefectsScreen(
          cultivo: m.cultivo,
          rancho: m.rancho,
          sector: m.sector,
          variedad: m.variedad,
          presentacion: m.presentacion,
          cuadrilla: m.cuadrilla,
          registroExistente: m,
        ),
      ),
    );
    if (mounted) await _cargar();
  }

  Future<void> _editarProceso(MuestreoProceso m) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ProcesoScreen(
          cultivo: m.cultivo,
          registroExistente: m,
        ),
      ),
    );
    if (mounted) await _cargar();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy HH:mm');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar registros'),
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Andenes'),
            Tab(text: 'Fruta proceso'),
          ],
        ),
      ),
      body: Column(
        children: [
          const BannerConexion(),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _cargar,
                    child: TabBarView(
                      controller: _tabs,
                      children: [
                        _anden.isEmpty
                            ? const _SinRegistrosAdmin()
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: _anden.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final m = _anden[i];
                                  return Card(
                                    child: ListTile(
                                      leading: const Icon(
                                        Icons.local_shipping_outlined,
                                        color: AppColors.primary,
                                      ),
                                      title: Text(
                                        '${m.rancho} · Sector ${m.sector}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
                                      subtitle: Text(
                                        '${m.variedad} · ${m.presentacion}\n'
                                        '${m.capturadoPor ?? m.evaluador} · ${fmt.format(m.fecha)}',
                                      ),
                                      isThreeLine: true,
                                      trailing: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          ChipSemaforo(
                                            texto: etiquetaDisposicion(
                                                m.disposicion),
                                            nivel: nivelDisposicion(
                                                m.disposicion),
                                          ),
                                          const Icon(Icons.edit_outlined,
                                              size: 18),
                                        ],
                                      ),
                                      onTap: () => _editarAnden(m),
                                    ),
                                  );
                                },
                              ),
                        _proceso.isEmpty
                            ? const _SinRegistrosAdmin()
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: _proceso.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final m = _proceso[i];
                                  return Card(
                                    child: ListTile(
                                      leading: const Icon(
                                        Icons.science_outlined,
                                        color: AppColors.primary,
                                      ),
                                      title: Text(
                                        m.rancho.isEmpty
                                            ? m.cultivo
                                            : '${m.cultivo} · ${m.rancho}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
                                      subtitle: Text(
                                        '${m.cuadrilla} · ${fmt.format(m.fecha)}',
                                      ),
                                      trailing: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            '${m.potencialEmpacable.toStringAsFixed(1)}%',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w800),
                                          ),
                                          const Icon(Icons.edit_outlined,
                                              size: 18),
                                        ],
                                      ),
                                      onTap: () => _editarProceso(m),
                                    ),
                                  );
                                },
                              ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SinRegistrosAdmin extends StatelessWidget {
  const _SinRegistrosAdmin();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        SizedBox(height: 120),
        Icon(Icons.inbox_outlined, size: 52, color: AppColors.inkSoft),
        SizedBox(height: 12),
        Center(child: Text('No hay registros para editar.')),
      ],
    );
  }
}
