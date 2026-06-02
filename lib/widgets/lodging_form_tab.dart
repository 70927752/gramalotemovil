// ignore_for_file: public_member_api_docs, sort_constructors_first, unused_field, prefer_final_fields
import 'package:flutter/material.dart';

import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/models/snack.dart';
import 'package:logistica_transporte/models/solicitud.dart';
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/widgets/widgets.dart';

class LodgingFormTab extends StatefulWidget {
  final String token;
  final bool snacksEnabled;
  final Solicitud? solicitudAEditar;

  // ignore: use_super_parameters
  const LodgingFormTab({
    Key? key,
    required this.token,
    required this.snacksEnabled,
    this.solicitudAEditar,
  }) : super(key: key);

  @override
  LodgingFormTabState createState() => LodgingFormTabState();
}

class LodgingFormTabState extends State<LodgingFormTab>
    with AutomaticKeepAliveClientMixin<LodgingFormTab> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  late Future<List<Snack>> _snacksFuture;

  DateTime _fechaIngreso = DateTime.now();
  DateTime _fechaSalida = DateTime.now().add(const Duration(days: 1));
  //bool _requiereSnacks = false;
  bool _isFormCompleted = false;
  final TextEditingController _observacionesController =
      TextEditingController();

  Map<int, int> _selectedSnacks = {}; // Key: snackId, Value: cantidad
  int _noches = 1;

  @override
  void initState() {
    super.initState();
    _snacksFuture = _apiService.getSnacks(widget.token);
    _calcularNoches();
  }

  @override
  void dispose() {
    // Limpiamos el controlador al salir
    _observacionesController.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  void _calcularNoches() {
    setState(() {
      final difference = _fechaSalida.difference(_fechaIngreso).inDays;
      _noches = difference > 0 ? difference : 1;
      // Como se acordó, reseteamos los snacks si cambian las fechas
      _selectedSnacks.clear();
    });
  }

  bool validateForm() {
    return _isFormCompleted;
  }

  int get _totalSnacksSeleccionados {
    if (_selectedSnacks.isEmpty) return 0;
    return _selectedSnacks.values.reduce((a, b) => a + b);
  }

  void _modificarCantidadSnack(int snackId, int cambio) {
    setState(() {
      final cantidadActual = _selectedSnacks[snackId] ?? 0;

      // Lógica para AÑADIR
      if (cambio > 0) {
        if (_totalSnacksSeleccionados < _noches * 2) {
          _selectedSnacks[snackId] = cantidadActual + 1;
        } else {
          // Opcional: Mostrar un mensaje de que se alcanzó el límite
          NotificationService.showSuccess(
            context,
            message: 'Límite de snacks alcanzado (${_noches * 2})',
          );
        }
      }
      if (cambio < 0 && cantidadActual > 0) {
        _selectedSnacks[snackId] = cantidadActual - 1;
        if (_selectedSnacks[snackId] == 0) {
          _selectedSnacks.remove(snackId);
        }
      }
    });
  }

  // Función pública para que el padre la llame
  Map<String, dynamic> getFormData() {
    final snacksParaEnviar = _selectedSnacks.entries
        .map((entry) => {'snackId': entry.key, 'cantidad': entry.value})
        .toList();

    // Estructura que espera RequestDetailsScreen
    return {
      'lodgingDetails': {
        'fechaIngreso': _fechaIngreso,
        'fechaSalida': _fechaSalida,
      },
      // Solo incluimos snackDetails si hay snacks seleccionados Y estaban habilitados
      'snackDetails': widget.snacksEnabled && snacksParaEnviar.isNotEmpty
          ? {'snacks': snacksParaEnviar}
          : null,

      // --- CORRECCIÓN: Las observaciones DEBEN ir en la raíz para que las lea request_details_screen ---
      'observaciones': _observacionesController.text,
    };
  }

  Future<void> _selectDate(BuildContext context, bool isIngreso) async {
    final DateTime initialDate = isIngreso ? _fechaIngreso : _fechaSalida;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != initialDate) {
      setState(() {
        if (isIngreso) {
          _fechaIngreso = picked;
          if (_fechaSalida.isBefore(_fechaIngreso)) {
            _fechaSalida = _fechaIngreso.add(const Duration(days: 1));
          }
        } else {
          if (picked.isAfter(_fechaIngreso)) {
            _fechaSalida = picked;
          } else {
            NotificationService.showSuccess(
              context,
              message:
                  'La fecha de salida no puede ser anterior o igual a la de ingreso.',
            );
          }
        }
        _calcularNoches();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;
    if (_isFormCompleted) {
      return _buildSummaryView();
    }
    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: _buildFormView(),
    );
  }

  Widget _buildFormView() {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- SECCIÓN DE FECHAS
            const Text(
              'Fechas de Alojamiento',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Ingreso: ${_fechaIngreso.day}/${_fechaIngreso.month}/${_fechaIngreso.year}',
                ),
                ElevatedButton(
                  onPressed: () => _selectDate(context, true),
                  child: const Text('Cambiar'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Salida: ${_fechaSalida.day}/${_fechaSalida.month}/${_fechaSalida.year}',
                ),
                ElevatedButton(
                  onPressed: () => _selectDate(context, false),
                  child: const Text('Cambiar'),
                ),
              ],
            ),
            const Divider(height: 40),

            // --- SECCIÓN CONDICIONAL DE SNACKS (corregida) ---
            // Esta condición ahora solo envuelve los widgets de Snacks.
            if (widget.snacksEnabled) ...[
              Text(
                'Snacks (Límite: ${_noches * 2})',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              FutureBuilder<List<Snack>>(
                future: _snacksFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LoadingIndicator();
                  }
                  if (snapshot.hasError) {
                    return Text('Error al cargar snacks: ${snapshot.error}');
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Text('No hay snacks disponibles.');
                  }
                  final snacks = snapshot.data!;
                  return _buildSnackList(snacks);
                },
              ),
              const Divider(height: 40),
            ],

            const Text(
              "Observaciones (opcional):",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            CustomTextField(
              controller: _observacionesController,
              hintText: 'Ej: Alergias, habitación en primer piso...',
              icon: Icons.comment,
              keyboardType: TextInputType.multiline,
              //maxLines: 3,
            ),

            // --- BOTÓN "ACEPTAR"
            // Se mueve fuera de la condición "if" para que siempre esté visible.
            const SizedBox(height: 30),
            CustomButton(
              text: 'Aceptar',
              color: Colors.blue, // Puedes usar el color primario del tema
              onPressed: () {
                // --- PASO 1: Validar los campos del formulario ---
                final bool fieldsAreValid =
                    _formKey.currentState?.validate() ?? false;

                // --- PASO 2: Validar las fechas ---
                final bool datesAreValid = _fechaSalida.isAfter(_fechaIngreso);
                if (!datesAreValid) {
                  NotificationService.showError(
                    context,
                    message:
                        'La fecha de salida debe ser posterior a la de ingreso.',
                  );
                }

                // --- PASO 3: Decidir ---
                if (fieldsAreValid && datesAreValid) {
                  // Si todo es válido, activa la bandera y muestra el resumen
                  setState(() => _isFormCompleted = true);
                } else if (!fieldsAreValid) {
                  // Opcional: notificar si faltan campos (aunque el validador ya lo hace)
                  NotificationService.showError(
                    context,
                    message: 'Por favor, complete los campos requeridos.',
                  );
                }
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSnackList(List<Snack> snacks) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: snacks.length,
      itemBuilder: (context, index) {
        final snack = snacks[index];
        final cantidad = _selectedSnacks[snack.id] ?? 0;

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(snack.descripcion)),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: cantidad > 0
                      ? () => _modificarCantidadSnack(snack.id, -1)
                      : null,
                ),
                Text(cantidad.toString(), style: const TextStyle(fontSize: 16)),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: (_totalSnacksSeleccionados < _noches * 2)
                      ? () => _modificarCantidadSnack(snack.id, 1)
                      : null,
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildSummaryView() {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Resumen Alojamiento',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Ingreso: ${_fechaIngreso.day}/${_fechaIngreso.month}/${_fechaIngreso.year}',
                ),
                Text(
                  'Salida: ${_fechaSalida.day}/${_fechaSalida.month}/${_fechaSalida.year}',
                ),
                // ignore: unnecessary_brace_in_string_interps
                Text('Snacks Seleccionados: ${_totalSnacksSeleccionados}'),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.blue),
            onPressed: () => setState(() => _isFormCompleted = false),
          ),
        ],
      ),
    );
  }
}
