import 'dart:math';

import 'package:flutter/material.dart';
import 'package:gramalote_movil/api/api_service.dart';
import 'package:gramalote_movil/models/geocerca.dart';
import 'package:gramalote_movil/models/usuario.dart';
import 'package:gramalote_movil/services/notification_service.dart';
import 'package:gramalote_movil/widgets/widgets.dart';

class TransportDetailsScreen extends StatefulWidget {
  final String token;

  const TransportDetailsScreen({super.key, required this.token});

  @override
  State<TransportDetailsScreen> createState() => _TransportDetailsScreenState();
}

class _TransportDetailsScreenState extends State<TransportDetailsScreen> {
  final ApiService _apiService = ApiService();

  bool _isLoading = true;
  bool _isIdaSelected = false;
  bool _isRegresoSelected = false;
  bool _isIdaFormCompleted = false;
  bool _isRegresoFormCompleted = false;

  List<Geocerca> _geocercas = [];
  List<Usuario> _pasajeros = [];

  // Estados IDA
  int? _idaPuntoRecogidaId;
  int? _idaPuntoLlegadaId;
  DateTime _idaFecha = DateTime.now();
  int? _idaPasajeroId;
  final _idaObservacionesController = TextEditingController();

  // Estados REGRESO
  int? _regresoPuntoRecogidaId;
  int? _regresoPuntoLlegadaId;
  DateTime _regresoFecha = DateTime.now();
  int? _regresoPasajeroId;
  final _regresoObservacionesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _idaObservacionesController.dispose();
    _regresoObservacionesController.dispose();
    super.dispose();
  }

  Future<void> _handleConfirmarSolicitud() async {
    // --- Validaciones Previas ---
    if (_isIdaSelected && !_isIdaFormCompleted) {
      NotificationService.showError(context, message: e.toString());
      NotificationService.showSuccess(
        context,
        message: 'Por favor, presiona "Aceptar" en el formulario de Ida.',
      );

      return;
    }
    if (_isRegresoSelected && !_isRegresoFormCompleted) {
      NotificationService.showSuccess(
        context,
        message: 'Por favor, presiona "Aceptar" en el formulario de Regreso.',
      );

      return;
    }

    setState(() => _isLoading = true);

    try {
      // Enviar solicitud de IDA si corresponde
      if (_isIdaSelected && _isIdaFormCompleted) {
        final solicitudIda = SolicitudRequest(
          requiereTransporte: true,
          requiereAlojamiento: false, // Esta solicitud es solo de transporte
          requiereSnacks: false,
          puntoRecogidaId: _idaPuntoRecogidaId,
          puntoLlegadaId: _idaPuntoLlegadaId,
          fechaViaje: _idaFecha.toIso8601String().split('T').first,
          horaViaje:
              '${_idaFecha.hour.toString().padLeft(2, '0')}:${_idaFecha.minute.toString().padLeft(2, '0')}',
          pasajerosIds: _idaPasajeroId != null ? [_idaPasajeroId!] : [],
          observaciones: _idaObservacionesController.text,
        );
        await _apiService.crearSolicitud(widget.token, solicitudIda);
      }

      // Enviar solicitud de REGRESO si corresponde
      if (_isRegresoSelected && _isRegresoFormCompleted) {
        final solicitudRegreso = SolicitudRequest(
          requiereTransporte: true,
          requiereAlojamiento: false,
          requiereSnacks: false,
          puntoRecogidaId: _regresoPuntoRecogidaId,
          puntoLlegadaId: _regresoPuntoLlegadaId,
          fechaViaje: _regresoFecha.toIso8601String().split('T').first,
          horaViaje:
              '${_regresoFecha.hour.toString().padLeft(2, '0')}:${_regresoFecha.minute.toString().padLeft(2, '0')}',
          pasajerosIds: _regresoPasajeroId != null ? [_regresoPasajeroId!] : [],
          observaciones: _regresoObservacionesController.text,
        );
        await _apiService.crearSolicitud(widget.token, solicitudRegreso);
      }

      if (mounted) {
        NotificationService.showSuccess(
          context,
          message: '¡Solicitud(es) creada(s) con éxito!',
        );

        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    }
    // No es necesario un setState final aquí si la navegación es exitosa
  }

  Future<void> _cargarDatos() async {
    try {
      final geocercas = await _apiService.getGeocercas(widget.token);
      final pasajeros = await _apiService.getPasajeros(widget.token);
      setState(() {
        _geocercas = geocercas;
        _pasajeros = pasajeros;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar datos: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _selectDateTime(BuildContext context, bool isIda) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: isIda ? _idaFecha : _regresoFecha,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(2101),
    );
    if (pickedDate != null) {
      final TimeOfDay? pickedTime = await showTimePicker(
        // ignore: use_build_context_synchronously
        context: context,
        initialTime: TimeOfDay.fromDateTime(isIda ? _idaFecha : _regresoFecha),
      );
      if (pickedTime != null) {
        setState(() {
          final newDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
          if (isIda) {
            _idaFecha = newDateTime;
          } else {
            _regresoFecha = newDateTime;
          }
        });
      }
    }
  }

  Widget _buildTripSummary({
    required String title,
    required int? recogidaId,
    required int? llegadaId,
    required DateTime fecha,
    required VoidCallback onEdit,
  }) {
    String getGeocercaName(int? id) {
      if (id == null) return 'No definido';
      return _geocercas
              .firstWhere(
                (g) => g.id == id,
                orElse: () => Geocerca(id: 0, nombre: 'Error'),
              )
              .nombre ??
          'Usuario sin nombre';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '${getGeocercaName(recogidaId)} -> ${getGeocercaName(llegadaId)}',
                ),
                Text('Fecha: ${fecha.day}/${fecha.month}/${fecha.year}'),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.green),
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }

  Widget _buildTransportForm({
    required String title,
    required bool isIda,
    required int? puntoRecogidaId,
    required int? puntoLlegadaId,
    required DateTime fecha,
    required int? pasajeroId,
    required TextEditingController observacionesController,
    required ValueChanged<int?> onRecogidaChanged,
    required ValueChanged<int?> onLlegadaChanged,
    required ValueChanged<int?> onPasajeroChanged,
    required VoidCallback onAccept,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 15),
          CustomDropdown<int>(
            hintText: 'Seleccione un punto de recogida...',
            value: puntoRecogidaId,
            items: _geocercas
                .map(
                  (item) => DropdownMenuItem<int>(
                    value: item.id,
                    child: Text(item.nombre ?? 'Usuario sin nombre'),
                  ),
                )
                .toList(),
            onChanged: onRecogidaChanged,
          ),
          const SizedBox(height: 10),
          CustomDropdown<int>(
            hintText: 'Seleccione un punto de llegada...',
            value: puntoLlegadaId,
            items: _geocercas
                .map(
                  (item) => DropdownMenuItem<int>(
                    value: item.id,
                    child: Text(item.nombre ?? 'Usuario sin nombre'),
                  ),
                )
                .toList(),
            onChanged: onLlegadaChanged,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Fecha: ${fecha.day}/${fecha.month}/${fecha.year} ${fecha.hour}:${fecha.minute.toString().padLeft(2, '0')}',
                ),
              ),
              ElevatedButton(
                onPressed: () => _selectDateTime(context, isIda),
                child: const Text('Cambiar'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          CustomDropdown<int>(
            hintText: 'Pasajeros Adicionales (opcional)',
            value: pasajeroId,
            items: _pasajeros
                .map(
                  (item) => DropdownMenuItem<int>(
                    value: item.id,
                    child: Text(item.nombreCompleto ?? 'Usuario sin nombre'),
                  ),
                )
                .toList(),
            onChanged: onPasajeroChanged,
          ),
          const SizedBox(height: 10),
          CustomTextField(
            controller: observacionesController,
            hintText: 'Observaciones (opcional)',
          ),
          const SizedBox(height: 20),
          CustomButton(text: 'Aceptar', onPressed: onAccept),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalles del Transporte (Paso 2)')),
      body: _isLoading
          ? const LoadingIndicator()
          : SingleChildScrollView(
              child: Column(
                children: [
                  CheckboxListTile(
                    title: const Text('Viaje de Ida'),
                    value: _isIdaSelected,
                    onChanged: (bool? newValue) {
                      setState(() {
                        _isIdaSelected = newValue!;
                        if (!newValue) _isIdaFormCompleted = false;
                      });
                    },
                  ),
                  if (_isIdaSelected)
                    _isIdaFormCompleted
                        ? _buildTripSummary(
                            title: 'Resumen Viaje de Ida',
                            recogidaId: _idaPuntoRecogidaId,
                            llegadaId: _idaPuntoLlegadaId,
                            fecha: _idaFecha,
                            onEdit: () =>
                                setState(() => _isIdaFormCompleted = false),
                          )
                        : _buildTransportForm(
                            title: 'Datos del Viaje de Ida',
                            isIda: true,
                            puntoRecogidaId: _idaPuntoRecogidaId,
                            puntoLlegadaId: _idaPuntoLlegadaId,
                            fecha: _idaFecha,
                            pasajeroId: _idaPasajeroId,
                            observacionesController:
                                _idaObservacionesController,
                            onRecogidaChanged: (val) =>
                                setState(() => _idaPuntoRecogidaId = val),
                            onLlegadaChanged: (val) =>
                                setState(() => _idaPuntoLlegadaId = val),
                            onPasajeroChanged: (val) =>
                                setState(() => _idaPasajeroId = val),
                            onAccept: () =>
                                setState(() => _isIdaFormCompleted = true),
                          ),
                  CheckboxListTile(
                    title: const Text('Viaje de Regreso'),
                    value: _isRegresoSelected,
                    onChanged: (bool? newValue) {
                      setState(() {
                        _isRegresoSelected = newValue!;
                        if (!newValue) _isRegresoFormCompleted = false;
                      });
                    },
                  ),
                  if (_isRegresoSelected)
                    _isRegresoFormCompleted
                        ? _buildTripSummary(
                            title: 'Resumen Viaje de Regreso',
                            recogidaId: _regresoPuntoRecogidaId,
                            llegadaId: _regresoPuntoLlegadaId,
                            fecha: _regresoFecha,
                            onEdit: () =>
                                setState(() => _isRegresoFormCompleted = false),
                          )
                        : _buildTransportForm(
                            title: 'Datos del Viaje de Regreso',
                            isIda: false,
                            puntoRecogidaId: _regresoPuntoRecogidaId,
                            puntoLlegadaId: _regresoPuntoLlegadaId,
                            fecha: _regresoFecha,
                            pasajeroId: _regresoPasajeroId,
                            observacionesController:
                                _regresoObservacionesController,
                            onRecogidaChanged: (val) =>
                                setState(() => _regresoPuntoRecogidaId = val),
                            onLlegadaChanged: (val) =>
                                setState(() => _regresoPuntoLlegadaId = val),
                            onPasajeroChanged: (val) =>
                                setState(() => _regresoPasajeroId = val),
                            onAccept: () =>
                                setState(() => _isRegresoFormCompleted = true),
                          ),
                  if (_isIdaSelected || _isRegresoSelected)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 40.0,
                        vertical: 100,
                      ),
                      child: CustomButton(
                        text: 'Confirmar Solicitud',
                        onPressed: () {
                          _handleConfirmarSolicitud();
                        },
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
