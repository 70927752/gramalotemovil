import 'package:logistica_transporte/models/area.dart';

import 'package:flutter/material.dart';
import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/screens/screens.dart';
import 'package:intl/intl.dart';
import 'package:logistica_transporte/models/geocerca.dart';
import 'package:logistica_transporte/models/usuario.dart';
import 'package:logistica_transporte/models/vehiculo_conductor_detalle.dart';
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/widgets/widgets.dart';

class CreateServiceScreen extends StatefulWidget {
  final String token;
  const CreateServiceScreen({super.key, required this.token});

  @override
  State<CreateServiceScreen> createState() => _CreateServiceScreenState();
}

class _CreateServiceScreenState extends State<CreateServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService();
  bool _isLoading = true;
  bool _isSubmitting = false;
  // ignore: prefer_final_fields
  List<Area> _areas = []; // <<<--- DECLARAR AQUÍ
  List<Usuario> _pasajerosSeleccionados = [];
  int _cantidadPasajerosGenericos = 0;

  List<Geocerca> _geocercas = [];
  List<Usuario> _pasajeros = [];
  VehiculoConductorDetalle? _miVehiculo;

  int? _puntoRecogidaId;
  int? _puntoLlegadaId;
  DateTime _fecha = DateTime.now();
  final _observacionesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarDatosIniciales();
  }

  Future<void> _cargarDatosIniciales() async {
    // ... (esta función se mantiene exactamente igual)
    try {
      final responses = await Future.wait([
        _apiService.getGeocercasFijas(widget.token),
        _apiService.getPasajeros(widget.token),
        _apiService.getMiVehiculo(widget.token),
      ]);
      setState(() {
        _geocercas = responses[0] as List<Geocerca>;
        _pasajeros = responses[1] as List<Usuario>;
        _miVehiculo = responses[2] as VehiculoConductorDetalle;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        NotificationService.showError(
          context,
          message: "Error al cargar datos: $e",
        );
        Navigator.pop(context);
      }
    }
  }

  Future<void> _selectDateTime() async {
    // ... (esta función se mantiene exactamente igual)
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );
    if (pickedDate != null && mounted) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_fecha),
      );
      if (pickedTime != null) {
        setState(() {
          _fecha = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  Future<void> _openPassengerSelectionScreen() async {
    if (_areas.isEmpty && !_isLoading) {
      NotificationService.showError(
        context,
        message: "No se pudieron cargar las áreas. Intenta de nuevo.",
      );
      return;
    }
    final result = await Navigator.push<Map<String, dynamic>>(
      // Esperamos un Mapa
      context,
      MaterialPageRoute(
        builder: (context) => PassengerSelectionScreen(
          allPassengers: _pasajeros,
          initialSelection: _pasajerosSeleccionados,
          initialGenericCount: _cantidadPasajerosGenericos,
          maxCapacity: _miVehiculo?.capacidad ?? 0,
          availableAreas: _areas,
          isOccasional: false,
        ),
      ),
    );

    // Cuando volvamos, procesamos el resultado (que ahora incluirá 'areaIds')
    if (result != null) {
      setState(() {
        _pasajerosSeleccionados = result['registered'] as List<Usuario>;
        _cantidadPasajerosGenericos = result['generic'] as int;
        _selectedAreaIdsForGenerics = result['areaIds'] as List<int>;
      });
    }
  }

  // --- IMPORTANTE: Añade esta variable de estado a tu clase _CreateServiceScreenState ---
  // Necesitamos un lugar para guardar los IDs de área que devuelve PassengerSelectionScreen
  List<int> _selectedAreaIdsForGenerics = [];

  Future<void> _handleCrearServicio() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pasajerosSeleccionados.isEmpty) {
      NotificationService.showError(
        context,
        message: 'Debe seleccionar al menos un pasajero.',
      );
      return;
    }

    setState(() => _isSubmitting = true); // Activamos el estado de envío

    final payload = {
      'puntoRecogidaId': _puntoRecogidaId,
      'puntoLlegadaId': _puntoLlegadaId,
      'fechaHora': _fecha.toIso8601String(),
      'observaciones': _observacionesController.text,
      'pasajeroIds': _pasajerosSeleccionados.map((p) => p.id).toList(),
      'cantidadPasajerosGenericos': _cantidadPasajerosGenericos,
      'areaIdsGenericos': _selectedAreaIdsForGenerics,
    };

    try {
      // El endpoint correcto, según el video, es crearServicioMultiPunto
      final response = await _apiService.crearServicioMultiPunto(
        widget.token,
        payload,
      );
      final nuevoViajeId = response['viajeId'];

      if (mounted) {
        NotificationService.showSuccess(
          context,
          message: 'Servicio #${nuevoViajeId} creado. Redirigiendo...',
        );
        // Navegamos a la pantalla de detalles CON el ID del nuevo viaje
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) =>
                TripDetailsScreen(token: widget.token, viajeId: nuevoViajeId),
          ),
        );
      }
    } catch (e) {
      // --- MEJORA: Lógica para mostrar mensajes de error amigables ---
      String errorMessage =
          'Ocurrió un error inesperado. Por favor, intenta de nuevo.';
      final errorString = e.toString().toLowerCase();

      if (errorString.contains('connection closed') ||
          errorString.contains('connection reset')) {
        errorMessage =
            'Error de conexión. Por favor, verifica tu internet y vuelve a intentarlo.';
      } else if (errorString.contains('failed host lookup')) {
        errorMessage =
            'No se pudo conectar al servidor. Revisa tu conexión a internet.';
      }

      if (mounted) {
        NotificationService.showError(context, message: errorMessage);
      }
    } finally {
      if (mounted) {
        setState(
          () => _isSubmitting = false,
        ); // Desactivamos el estado de envío
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear Servicio de Transporte')),
      body: _isLoading
          ? const LoadingIndicator()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ... (Los dropdowns de Recogida y Llegada y el ListTile de Fecha se mantienen igual)
                    CustomDropdown<int>(
                      hintText: 'Punto de Recogida',
                      value: _puntoRecogidaId,
                      items: _geocercas
                          .map(
                            (g) => DropdownMenuItem(
                              value: g.id,
                              child: Text(g.nombre ?? ''),
                            ),
                          )
                          .toList(),
                      onChanged: (val) =>
                          setState(() => _puntoRecogidaId = val),
                    ),
                    const SizedBox(height: 15),
                    CustomDropdown<int>(
                      hintText: 'Punto de Llegada',
                      value: _puntoLlegadaId,
                      items: _geocercas
                          .map(
                            (g) => DropdownMenuItem(
                              value: g.id,
                              child: Text(g.nombre ?? ''),
                            ),
                          )
                          .toList(),
                      onChanged: (val) => setState(() => _puntoLlegadaId = val),
                    ),
                    const SizedBox(height: 15),
                    ListTile(
                      title: Text(
                        'Fecha y Hora: ${DateFormat('dd/MM/yyyy HH:mm').format(_fecha)}',
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: _selectDateTime,
                    ),
                    const SizedBox(height: 15),

                    // --- CAMBIO: El botón ahora llama a la nueva función ---
                    ElevatedButton.icon(
                      icon: const Icon(Icons.people),
                      label: Text(
                        'Seleccionar Pasajeros (${_pasajerosSeleccionados.length}/${_miVehiculo?.capacidad ?? '?'})',
                      ),
                      onPressed: _openPassengerSelectionScreen,
                    ),

                    const SizedBox(height: 15),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      // Se deshabilita si _isSubmitting es true
                      onPressed: _isSubmitting ? null : _handleCrearServicio,
                      child: _isSubmitting
                          // Muestra un indicador de carga si está enviando
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 3,
                              ),
                            )
                          : const Text(
                              'Confirmar Servicio',
                              style: TextStyle(fontSize: 16),
                            ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
