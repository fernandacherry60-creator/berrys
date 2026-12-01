import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Consulta y verificación del peso requerido por presentación.
class PesosClamshellScreen extends StatefulWidget {
  const PesosClamshellScreen({super.key});

  @override
  State<PesosClamshellScreen> createState() => _PesosClamshellScreenState();
}

class _PesosClamshellScreenState extends State<PesosClamshellScreen> {
  final _peso = TextEditingController();
  String _presentacion = kPresentaciones.first.nombre;

  Presentacion get _seleccionada =>
      presentacionPorNombre(_presentacion) ?? kPresentaciones.first;

  double? get _pesoCapturado => double.tryParse(_peso.text);

  @override
  void dispose() {
    _peso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _seleccionada;
    final peso = _pesoCapturado;
    final fuera = peso != null && peso > 0 &&
        (peso < p.pesoMinG || peso > p.pesoMaxG);
    final dentro = peso != null && peso >= p.pesoMinG && peso <= p.pesoMaxG;

    return Scaffold(
      appBar: AppBar(title: const Text('Pesos de Clamshells')),
      body: Column(
        children: [
          const BannerConexion(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const TituloSeccion('Presentación'),
                DropdownButtonFormField<String>(
                  value: _presentacion,
                  decoration: const InputDecoration(labelText: 'Clamshell'),
                  items: [
                    for (final item in kPresentaciones)
                      DropdownMenuItem(
                        value: item.nombre,
                        child: Text(item.nombre),
                      ),
                  ],
                  onChanged: (v) => setState(
                    () => _presentacion = v ?? _presentacion,
                  ),
                ),
                const SizedBox(height: 18),
                const TituloSeccion('Peso capturado'),
                TextFormField(
                  controller: _peso,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Peso en gramos',
                    suffixText: 'g',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Rango requerido',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _RangoPeso(
                                titulo: 'Mínimo',
                                valor: '${p.pesoMinG} g',
                              ),
                            ),
                            Expanded(
                              child: _RangoPeso(
                                titulo: 'Máximo',
                                valor: '${p.pesoMaxG} g',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Equivalente: ${p.pesoMinOz.toStringAsFixed(1)}–${p.pesoMaxOz.toStringAsFixed(1)} oz',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.inkSoft,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (dentro || fuera) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: dentro ? AppColors.okBg : AppColors.dangerBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          dentro ? Icons.check_circle : Icons.warning_amber,
                          color: dentro ? AppColors.ok : AppColors.danger,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            dentro
                                ? 'Peso dentro del rango requerido'
                                : 'Peso fuera del rango requerido',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: dentro ? AppColors.ok : AppColors.danger,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                const Text(
                  'Esta pantalla verifica el peso de referencia por presentación. '
                  'No modifica los cálculos ni los criterios del muestreo de Andenes.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () {
                    _peso.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Limpiar'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RangoPeso extends StatelessWidget {
  final String titulo;
  final String valor;

  const _RangoPeso({required this.titulo, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(titulo, style: const TextStyle(color: AppColors.inkSoft)),
        const SizedBox(height: 4),
        Text(
          valor,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}
