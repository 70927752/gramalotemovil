// ignore_for_file: unused_local_variable

import 'package:flutter/material.dart';
import 'package:logistica_transporte/models/area.dart';
import 'package:logistica_transporte/models/usuario.dart';
import 'package:logistica_transporte/screens/passenger_selection_screen.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/models/geocerca.dart';
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/widgets/widgets.dart';

class FixedTripScreen extends StatefulWidget {
  final String token;
  const FixedTripScreen({super.key, required this.token});

  @override
  State<FixedTripScreen> createState() => _FixedTripScreenState();
}

class _FixedTripScreenState extends State<FixedTripScreen> {
  final _apiService = ApiService();
  bool _isLoading = true;
  // ignore: unused_field, prefer_final_fields
  bool _localeReady = false;

  // Datos del Backend
  List<Geocerca> _geocercas = [];

  late List<Map<String, dynamic>> _puntosRuta;

  DateTime _fechaSoloDia = DateTime.now();

  List<Area> _areas = [];
  List<Usuario> _pasajeros = [];
  List<Usuario> _pasajerosSeleccionados = [];
  int _cantidadPasajerosGenericos = 0;

  // ignore: prefer_final_fields
  Map<String, int> _pasajerosPorAreaMap = {};
  final _observacionesController = TextEditingController();

  @override
  void initState() {
    super.initState();

    _puntosRuta = [
      {
        'id': null,
        'time': TimeOfDay.now(),
        'isManual': false,
        'manualText': '',
      }, // Origen
      {
        'id': null,
        'time': TimeOfDay.now(),
        'isManual': false,
        'manualText': '',
      }, // Destino
    ];

    initializeDateFormatting('es', null).then((_) {
      if (mounted) {
        setState(() {
          _localeReady = true;
        });
        _cargarDatosIniciales();
      }
    });
  }

  Future<void> _cargarDatosIniciales() async {
    try {
      final responses = await Future.wait([
        _apiService.getGeocercas(widget.token),
        _apiService.getPasajeros(widget.token),
        _apiService
            .getAreas(), // Asegúrate de tener este endpoint en tu ApiService
      ]);
      setState(() {
        _geocercas = responses[0] as List<Geocerca>;
        _pasajeros = responses[1] as List<Usuario>;
        _areas = responses[2] as List<Area>;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        NotificationService.showError(
          context,
          message: "Error cargando datos: $e",
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _openPassengerSelectionScreen() async {
    if (_areas.isEmpty && !_isLoading) {
      NotificationService.showError(
        context,
        message: "No se pudieron cargar las áreas.",
      );
      return;
    }

    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => PassengerSelectionScreen(
          allPassengers: _pasajeros,
          initialSelection: _pasajerosSeleccionados,
          initialGenericCount: _cantidadPasajerosGenericos,
          maxCapacity: 40, // Límite razonable para un viaje fijo
          availableAreas: _areas,
          isOccasional: false,
        ),
      ),
    );

    if (result != null) {
      setState(() {
        _pasajerosSeleccionados = result['registered'] as List<Usuario>;
        _cantidadPasajerosGenericos = result['generic'] as int;

        List<int> areaIds = result['areaIds'] as List<int>;
        _pasajerosPorAreaMap.clear();

        // --- SOLUCIÓN: INYECTAR EL TOTAL DIRECTAMENTE ---
        // Si el usuario usó el contador manual y hay un área asignada,
        // le pasamos el TOTAL de genéricos al mapa, en lugar de sumar +1.
        if (areaIds.isNotEmpty && _cantidadPasajerosGenericos > 0) {
          String idString = areaIds.first.toString();
          _pasajerosPorAreaMap[idString] = _cantidadPasajerosGenericos;
        }
      });
    }
  }

  // --- GESTIÓN DE PUNTOS Y HORAS ---
  void _addStop() {
    setState(() {
      _puntosRuta.add({
        'id': null,
        'time': TimeOfDay.now(),
        'isManual': false,
        'manualText': '',
      });
    });
  }

  void _removeStop(int index) {
    if (_puntosRuta.length <= 2) {
      NotificationService.showError(
        context,
        message: "Mínimo debe haber Origen y Destino",
      );
      return;
    }
    setState(() {
      _puntosRuta.removeAt(index);
    });
  }

  Future<void> _selectTimeForPoint(int index) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _puntosRuta[index]['time'] ?? TimeOfDay.now(),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _puntosRuta[index]['time'] = picked;
      });
    }
  }

  String _formatTime(TimeOfDay? time) {
    if (time == null) return "--:--";
    return "${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}";
  }

  String _getNombreUbicacion(Map<String, dynamic> punto) {
    if (punto['isManual'] == true) {
      return punto['manualText'].toString().isNotEmpty
          ? punto['manualText']
          : "Punto Manual";
    }
    final int? id = punto['id'];
    if (id == null) return "Sin seleccionar";

    final geo = _geocercas.firstWhere(
      (g) => g.id == id,
      orElse: () => Geocerca(id: 0, nombre: "?"),
    );
    return geo.nombre ?? "?";
  }

  // --- ENVIAR SOLICITUD ---
  Future<void> _handleCrearSolicitud() async {
    // 1. Validaciones Híbridas
    for (int i = 0; i < _puntosRuta.length; i++) {
      bool isManual = _puntosRuta[i]['isManual'];

      if (isManual) {
        if (_puntosRuta[i]['manualText'].toString().trim().isEmpty) {
          NotificationService.showError(
            context,
            message: 'Escriba la dirección en el punto ${i + 1}.',
          );
          return;
        }
      } else {
        if (_puntosRuta[i]['id'] == null) {
          NotificationService.showError(
            context,
            message: 'Seleccione ubicación en el punto ${i + 1}.',
          );
          return;
        }
      }

      if (_puntosRuta[i]['time'] == null) {
        NotificationService.showError(
          context,
          message: 'Falta seleccionar hora en el punto ${i + 1}.',
        );
        return;
      }
    }

    // Validar puntos consecutivos repetidos (Solo si son geocercas)
    for (int i = 0; i < _puntosRuta.length - 1; i++) {
      if (!_puntosRuta[i]['isManual'] && !_puntosRuta[i + 1]['isManual']) {
        if (_puntosRuta[i]['id'] == _puntosRuta[i + 1]['id']) {
          NotificationService.showError(
            context,
            message: 'No puedes poner el mismo punto dos veces seguidas.',
          );
          return;
        }
      }
    }

    setState(() => _isLoading = true);

    try {
      // 2. Preparar Datos para el Backend
      final TimeOfDay horaInicio = _puntosRuta.first['time'];

      // --- LOGICA ORIGEN ---
      int? origenId;
      String? origenManual;
      if (_puntosRuta.first['isManual']) {
        origenManual = _puntosRuta.first['manualText'];
        origenId = null;
      } else {
        origenId = _puntosRuta.first['id'];
        origenManual = null;
      }

      // --- LOGICA DESTINO ---
      int? destinoId;
      String? destinoManual;
      if (_puntosRuta.last['isManual']) {
        destinoManual = _puntosRuta.last['manualText'];
        destinoId = null;
      } else {
        destinoId = _puntosRuta.last['id'];
        destinoManual = null;
      }

      // Construir itinerario detallado para observaciones
      List<String> itinerarioTexto = _puntosRuta.map((punto) {
        String nombre = _getNombreUbicacion(punto);
        String hora = _formatTime(punto['time']);
        return "$nombre ($hora)";
      }).toList();

      String detalleRutaTexto =
          "ITINERARIO FIJO: ${itinerarioTexto.join(' -> ')}";
      // 1. Quítale la trampa de concatenar "Pasajeros: $_cantidadPasajeros"
      String observacionesFinales =
          "$detalleRutaTexto.\nNota: ${_observacionesController.text}";

      final solicitudObj = SolicitudRequest(
        requiereTransporte: true,
        requiereAlojamiento: false,
        requiereSnacks: false,
        esTransporteFijo: true,

        // 2. ¡AQUÍ ENVIAMOS LOS DATOS REALES!
        pasajerosIds: _pasajerosSeleccionados.map((p) => p.id).toList(),
        pasajerosPorArea:
            _pasajerosPorAreaMap, // <--- El mapa con las áreas y cantidades

        puntoRecogidaId: origenId,
        direccionRecogidaManual: origenManual,
        puntoLlegadaId: destinoId,
        direccionLlegadaManual: destinoManual,
        fechaViaje: DateFormat('yyyy-MM-dd').format(_fechaSoloDia),
        horaViaje:
            "${horaInicio.hour.toString().padLeft(2, '0')}:${horaInicio.minute.toString().padLeft(2, '0')}:00",
        observaciones: observacionesFinales,
      );

      await _apiService.crearSolicitud(widget.token, solicitudObj);

      if (mounted) {
        NotificationService.showSuccess(
          context,
          message: 'Solicitud de ruta enviada',
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        NotificationService.showError(context, message: "Error al enviar: $e");
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _selectDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _fechaSoloDia,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (pickedDate != null) {
      setState(() {
        _fechaSoloDia = pickedDate;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Solicitar Ruta Programada')),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- SELECCIÓN DE FECHA ---
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ListTile(
                        title: const Text(
                          "Fecha del Recorrido",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          DateFormat(
                            'EEEE, d MMMM yyyy',
                            'es',
                          ).format(_fechaSoloDia),
                        ),
                        leading: const Icon(
                          Icons.calendar_month,
                          color: Colors.blue,
                          size: 30,
                        ),
                        onTap: _selectDate,
                      ),
                    ),

                    const SizedBox(height: 20),
                    const Text(
                      "Puntos y Horarios",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blueGrey,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // --- LISTA DE PUNTOS CON HORA ---
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _puntosRuta.length,
                      separatorBuilder: (ctx, index) => Container(
                        padding: const EdgeInsets.only(left: 30),
                        alignment: Alignment.centerLeft,
                        child: const Icon(
                          Icons.arrow_downward,
                          color: Colors.grey,
                          size: 20,
                        ),
                      ),
                      itemBuilder: (context, index) {
                        return _buildStopPoint(index);
                      },
                    ),

                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add_location_alt),
                      label: const Text('Agregar otro punto al recorrido'),
                      onPressed: _addStop,
                    ),

                    const Divider(height: 30, thickness: 1),

                    // --- SELECCIÓN DE PASAJEROS ---
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.people),
                      label: Text(
                        'Seleccionar Pasajeros (Total: ${_pasajerosSeleccionados.length + _cantidadPasajerosGenericos + 1})', // +1 por el solicitante
                        style: const TextStyle(fontSize: 16),
                      ),
                      onPressed: _openPassengerSelectionScreen,
                    ),

                    const SizedBox(height: 20),

                    // --- OBSERVACIONES ---
                    TextField(
                      controller: _observacionesController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Información del Servicio',
                        hintText: 'Ej: Material delicado, cajas...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        prefixIcon: const Icon(Icons.comment),
                      ),
                    ),

                    const SizedBox(height: 30),
                    CustomButton(
                      text: 'Confirmar Ruta',
                      onPressed: _handleCrearSolicitud,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildStopPoint(int index) {
    String label = "Parada Intermedia";
    IconData icon = Icons.place;
    Color color = Colors.grey;

    if (index == 0) {
      label = "Inicio / Recogida";
      icon = Icons.trip_origin;
      color = Colors.green;
    } else if (index == _puntosRuta.length - 1) {
      label = "Fin / Destino";
      icon = Icons.flag;
      color = Colors.red;
    }

    final pointData = _puntosRuta[index];
    final bool isManual = pointData['isManual'];

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            // Cabecera con Checkbox
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(icon, color: color, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[700],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    const Text(
                      "Manual",
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    Checkbox(
                      value: isManual,
                      visualDensity: VisualDensity.compact,
                      onChanged: (val) {
                        setState(() {
                          _puntosRuta[index]['isManual'] = val ?? false;
                          // Limpiamos el ID si pasa a manual
                          if (val == true) _puntosRuta[index]['id'] = null;
                        });
                      },
                    ),
                    // Botón eliminar (solo si no es Start/End o si hay más de 2)
                    if (_puntosRuta.length > 2)
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(
                          Icons.close,
                          color: Colors.red,
                          size: 20,
                        ),
                        onPressed: () => _removeStop(index),
                      ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 5),

            Row(
              children: [
                // 1. INPUT (Dropdown o Text)
                Expanded(
                  flex: 5,
                  child: isManual
                      ? TextFormField(
                          initialValue: _puntosRuta[index]['manualText'],
                          decoration: const InputDecoration(
                            hintText: 'Escriba dirección...',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 8,
                            ),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (val) =>
                              _puntosRuta[index]['manualText'] = val,
                        )
                      : DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            isExpanded: true,
                            hint: const Text("Seleccionar..."),
                            value: _puntosRuta[index]['id'],
                            items: _geocercas.map((g) {
                              return DropdownMenuItem(
                                value: g.id,
                                child: Text(
                                  g.nombre ?? '?',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() => _puntosRuta[index]['id'] = val);
                            },
                          ),
                        ),
                ),

                const SizedBox(width: 10),

                // 2. SEPARADOR
                Container(height: 30, width: 1, color: Colors.grey[300]),

                const SizedBox(width: 10),

                // 3. HORA
                Expanded(
                  flex: 3,
                  child: InkWell(
                    onTap: () => _selectTimeForPoint(index),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.access_time,
                          size: 16,
                          color: Colors.blue,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatTime(_puntosRuta[index]['time']),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
