import 'package:flutter/material.dart';
import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/models/area.dart';
import 'package:logistica_transporte/models/geocerca.dart';
import 'package:logistica_transporte/models/usuario.dart';
import 'package:logistica_transporte/models/vehiculo_conductor_detalle.dart';
import 'package:logistica_transporte/screens/screens.dart'
    show TripDetailsScreen;
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/widgets/widgets.dart';
import 'package:intl/intl.dart';

// Clase auxiliar para manejar el estado de cada parada
class StopItem {
  int? id;
  String manualText;
  bool isManual;

  StopItem({this.id, this.manualText = '', this.isManual = false});
}

class CreateMultiStopServiceScreen extends StatefulWidget {
  final String token;
  const CreateMultiStopServiceScreen({super.key, required this.token});

  @override
  State<CreateMultiStopServiceScreen> createState() =>
      _CreateMultiStopServiceScreenState();
}

class _CreateMultiStopServiceScreenState
    extends State<CreateMultiStopServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService();
  bool _isLoading = true;

  // --- DATOS MAESTROS ---
  List<Geocerca> _geocercas = [];
  List<Usuario> _pasajeros = [];
  VehiculoConductorDetalle? _miVehiculo;
  List<Area> _areas = [];

  // --- ESTADO DEL SERVICIO ---
  int? _startPointId;
  int? _endPointId;
  String _startPointName = "Cargando...";
  DateTime _fecha = DateTime.now();
  final _observacionesController = TextEditingController();

  // --- LÓGICA DE PARADAS (HÍBRIDA) ---
  List<StopItem> _paradas = [StopItem()];

  // --- LÓGICA DE PASAJEROS ---
  List<Usuario> _pasajerosSeleccionados = [];
  int _cantidadPasajerosGenericos = 0;
  String _searchQuery = '';

  // --- NUEVO: MAPA DE CONTEO POR ÁREA (ID_Area -> Cantidad) ---
  final Map<int, int> _areaCounts = {};

  int get _totalSelected =>
      _pasajerosSeleccionados.length + _cantidadPasajerosGenericos;

  int get _maxCapacity => _miVehiculo?.capacidad ?? 0;

  // Helper para saber cuántos genéricos ya tienen área asignada
  int get _totalAreasAssigned {
    if (_areaCounts.isEmpty) return 0;
    return _areaCounts.values.reduce((a, b) => a + b);
  }

  @override
  void initState() {
    super.initState();
    _cargarDatosIniciales();
  }

  Future<void> _cargarDatosIniciales() async {
    setState(() => _isLoading = true);
    try {
      final responses = await Future.wait([
        _apiService.getGeocercas(widget.token),
        _apiService.getPasajeros(widget.token),
        _apiService.getMiVehiculo(widget.token),
        _apiService.getAreas(),
      ]);
      setState(() {
        _geocercas = responses[0] as List<Geocerca>;
        _pasajeros = responses[1] as List<Usuario>;
        _miVehiculo = responses[2] as VehiculoConductorDetalle;
        _areas = responses[3] as List<Area>;

        // Inicializar el mapa de conteo en 0
        for (var area in _areas) {
          _areaCounts[area.id] = 0;
        }

        // Búsqueda robusta de SITE / SIDE
        final sideGeocerca = _geocercas.firstWhere(
          (g) =>
              g.nombre?.trim().toLowerCase() == 'site' ||
              g.nombre?.trim().toLowerCase() == 'side',
          orElse: () => Geocerca(id: -1, nombre: 'No encontrado'),
        );

        if (sideGeocerca.id != -1) {
          _startPointId = sideGeocerca.id;
          _endPointId = sideGeocerca.id;
          _startPointName = sideGeocerca.nombre ?? "Site";
        } else {
          _startPointName = "No se encontró punto 'Site'";
        }
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        NotificationService.showError(
          context,
          message: "Error al cargar datos: ${e.toString()}",
        );
        setState(() => _isLoading = false);
      }
    }
  }

  // --- MÉTODOS DE PARADAS ---
  void _addStop() {
    setState(() {
      _paradas.add(StopItem());
    });
  }

  void _removeStop(int index) {
    setState(() {
      _paradas.removeAt(index);
    });
  }

  // --- MÉTODOS DE GESTIÓN DE ÁREAS (FLEXIBLE) ---
  void _incrementAreaCount(int areaId) {
    // Solo permitimos incrementar si no superamos la cantidad de genéricos declarados
    if (_totalAreasAssigned < _cantidadPasajerosGenericos) {
      setState(() {
        _areaCounts[areaId] = (_areaCounts[areaId] ?? 0) + 1;
      });
    } else {
      NotificationService.showError(
        context,
        message: 'Límite alcanzado. Aumenta los pasajeros genéricos primero.',
      );
    }
  }

  void _decrementAreaCount(int areaId) {
    if ((_areaCounts[areaId] ?? 0) > 0) {
      setState(() {
        _areaCounts[areaId] = (_areaCounts[areaId] ?? 0) - 1;
      });
    }
  }

  // Genera la lista explotada: {AreaA: 2, AreaB: 1} -> [IdA, IdA, IdB]
  List<int> _generateExplodedAreaIds() {
    List<int> explodedList = [];
    _areaCounts.forEach((areaId, count) {
      for (int i = 0; i < count; i++) {
        explodedList.add(areaId);
      }
    });
    return explodedList;
  }

  Map<String, List<Usuario>> _getFilteredAndGroupedPassengers() {
    final filtered = _pasajeros.where((p) {
      final name = p.nombreCompleto?.toLowerCase() ?? '';
      final query = _searchQuery.toLowerCase();
      return name.contains(query);
    }).toList();

    final grouped = <String, List<Usuario>>{};
    for (var passenger in filtered) {
      final area = passenger.areaNombre ?? 'Sin Área';
      if (grouped[area] == null) {
        grouped[area] = [];
      }
      grouped[area]!.add(passenger);
    }
    return grouped;
  }

  Future<void> _selectDateTime() async {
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

  Future<void> _handleCrearServicio() async {
    // 1. Validaciones
    if (_startPointId == null) {
      NotificationService.showError(
        context,
        message: 'Error: No se identificó el punto de partida (Site).',
      );
      return;
    }

    if (_pasajerosSeleccionados.isEmpty && _cantidadPasajerosGenericos == 0) {
      NotificationService.showError(
        context,
        message: 'Debe seleccionar al menos un pasajero.',
      );
      return;
    }

    // Validación Flexible: La suma de áreas asignadas debe ser igual a los genéricos
    if (_cantidadPasajerosGenericos > 0 &&
        _totalAreasAssigned != _cantidadPasajerosGenericos) {
      NotificationService.showError(
        context,
        message:
            'Faltan asignar áreas. Asignados: $_totalAreasAssigned / $_cantidadPasajerosGenericos',
      );
      return;
    }

    bool paradasValidas = true;
    for (var p in _paradas) {
      if (p.isManual) {
        if (p.manualText.trim().isEmpty) paradasValidas = false;
      } else {
        if (p.id == null) paradasValidas = false;
      }
    }

    if (!_formKey.currentState!.validate() || !paradasValidas) {
      NotificationService.showError(
        context,
        message: 'Complete todas las paradas.',
      );
      return;
    }

    setState(() => _isLoading = true);

    // 2. Construcción del Payload
    List<int?> rutaIds = [_startPointId!];
    List<String?> rutaManuales = [null];

    for (var p in _paradas) {
      if (p.isManual) {
        rutaIds.add(-1); // ID -1 para manual
        rutaManuales.add(p.manualText);
      } else {
        rutaIds.add(p.id!);
        rutaManuales.add(null);
      }
    }

    // Punto final (Site)
    rutaIds.add(_endPointId!);
    rutaManuales.add(null);

    // Generamos la lista de áreas repetidas según el conteo
    List<int> listaAreasFinal = _generateExplodedAreaIds();

    final payload = {
      'rutaGeocercaIds': rutaIds,
      'rutaDireccionesManuales': rutaManuales,
      'fechaHora': _fecha.toUtc().toIso8601String(),
      'observaciones': _observacionesController.text,
      'pasajeroIds': _pasajerosSeleccionados.map((p) => p.id).toList(),
      'cantidadPasajerosGenericos': _cantidadPasajerosGenericos,
      'areaIdsGenericos': listaAreasFinal, // Enviamos la lista explotada
    };

    try {
      print("Enviando Payload Conductor Flexible: $payload");

      final respuesta = await _apiService.crearServicioMultiPunto(
        widget.token,
        payload,
      );

      // Validación robusta de la respuesta
      if (respuesta != null && respuesta['viajeId'] != null) {
        final int viajeId = respuesta['viajeId'];
        if (mounted) {
          NotificationService.showSuccess(
            context,
            message: 'Servicio #$viajeId creado exitosamente.',
          );
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  TripDetailsScreen(token: widget.token, viajeId: viajeId),
            ),
          );
        }
      } else {
        throw Exception("El servidor no devolvió el ID del viaje.");
      }
    } catch (e) {
      if (mounted) {
        String errorMsg = e.toString().replaceAll("Exception:", "").trim();
        NotificationService.showError(
          context,
          message: "Fallo del servidor: $errorMsg",
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear Servicio')),
      body: _isLoading
          ? const LoadingIndicator()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // SECCIÓN 1: RUTA
                    Text(
                      "Definir Ruta",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.green[800],
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildFixedPoint("Inicio", _startPointName),

                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _paradas.length,
                      itemBuilder: (context, index) {
                        return _buildDynamicStopRow(index);
                      },
                    ),

                    TextButton.icon(
                      icon: const Icon(Icons.add_location_alt),
                      label: const Text('Añadir Parada'),
                      onPressed: _addStop,
                    ),

                    _buildFixedPoint("Fin", _startPointName),
                    const Divider(height: 30, thickness: 2),

                    // SECCIÓN 2: FECHA
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        "Fecha y Hora",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        DateFormat('dd/MM/yyyy HH:mm').format(_fecha),
                        style: const TextStyle(fontSize: 16),
                      ),
                      trailing: const Icon(
                        Icons.calendar_month,
                        color: Colors.blue,
                      ),
                      onTap: _selectDateTime,
                    ),
                    const Divider(height: 30, thickness: 2),

                    // SECCIÓN 3: PASAJEROS (CON CONTADORES DE ÁREAS)
                    _buildPassengerSection(),

                    const SizedBox(height: 20),
                    CustomTextField(
                      controller: _observacionesController,
                      hintText: 'Observaciones (opcional)',
                      icon: Icons.comment,
                      validator: (v) => null,
                    ),
                    const SizedBox(height: 30),
                    CustomButton(
                      text: 'Confirmar Servicio',
                      onPressed: _handleCrearServicio,
                      color: Colors.green,
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildFixedPoint(String label, String name) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          const Icon(Icons.flag_circle, color: Colors.grey),
          const SizedBox(width: 10),
          Text("$label: ", style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(name),
        ],
      ),
    );
  }

  Widget _buildDynamicStopRow(int index) {
    final stop = _paradas[index];
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Parada ${index + 1}",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              Row(
                children: [
                  const Text("Manual", style: TextStyle(fontSize: 12)),
                  Checkbox(
                    value: stop.isManual,
                    visualDensity: VisualDensity.compact,
                    onChanged: (val) {
                      setState(() {
                        stop.isManual = val ?? false;
                        if (val == true) stop.id = null;
                      });
                    },
                  ),
                  if (_paradas.length > 1)
                    IconButton(
                      icon: const Icon(
                        Icons.delete,
                        color: Colors.red,
                        size: 20,
                      ),
                      onPressed: () => _removeStop(index),
                    ),
                ],
              ),
            ],
          ),
          if (stop.isManual)
            TextFormField(
              initialValue: stop.manualText,
              decoration: const InputDecoration(
                hintText: 'Ingrese dirección exacta',
                prefixIcon: Icon(Icons.edit_location_alt),
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 0,
                ),
              ),
              onChanged: (val) => stop.manualText = val,
            )
          else
            CustomDropdown<int>(
              hintText: 'Seleccione un punto...',
              value: stop.id,
              items: _geocercas
                  .where(
                    (g) =>
                        g.nombre?.toLowerCase() != 'side' &&
                        g.nombre?.toLowerCase() != 'site',
                  )
                  .map(
                    (g) => DropdownMenuItem(
                      value: g.id,
                      child: Text(g.nombre ?? ''),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() => stop.id = val),
            ),
        ],
      ),
    );
  }

  Widget _buildPassengerSection() {
    final groupedPassengers = _getFilteredAndGroupedPassengers();
    final areaKeys = groupedPassengers.keys.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Pasajeros (${_totalSelected}/$_maxCapacity)",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _totalSelected > _maxCapacity
                    ? Colors.red
                    : Colors.green[800],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // 1. Contador General de Genéricos
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange.shade50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Pasajeros sin Registrar",
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.remove_circle,
                          color: Colors.red,
                        ),
                        onPressed: _cantidadPasajerosGenericos > 0
                            ? () {
                                setState(() {
                                  _cantidadPasajerosGenericos--;
                                  // Si bajamos la cantidad total, revisamos si debemos bajar algún área
                                  // (Lógica simple: dejamos que el usuario ajuste manualmente, o valida al final)
                                });
                              }
                            : null,
                      ),
                      Text(
                        "$_cantidadPasajerosGenericos",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle, color: Colors.green),
                        onPressed: _totalSelected < _maxCapacity
                            ? () =>
                                  setState(() => _cantidadPasajerosGenericos++)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),

              // --- NUEVA SECCIÓN: DISTRIBUCIÓN POR ÁREA CON CONTADORES ---
              if (_cantidadPasajerosGenericos > 0) ...[
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Distribuir por Áreas:",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "$_totalAreasAssigned / $_cantidadPasajerosGenericos",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color:
                            _totalAreasAssigned == _cantidadPasajerosGenericos
                            ? Colors.green
                            : Colors.red,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),

                // Lista de Áreas con Contadores
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _areas.length,
                  itemBuilder: (context, index) {
                    final area = _areas[index];
                    final count = _areaCounts[area.id] ?? 0;

                    // Solo mostramos si tiene conteo > 0 O si faltan asignar
                    // Para que no sea una lista gigante siempre, podemos mostrar solo las activas
                    // pero para seleccionar necesitamos verlas. Mostremos todas en una caja scrolleable pequeña.

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              area.nombreArea,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          Row(
                            children: [
                              InkWell(
                                onTap: count > 0
                                    ? () => _decrementAreaCount(area.id)
                                    : null,
                                child: Icon(
                                  Icons.remove_circle_outline,
                                  color: count > 0
                                      ? Colors.red
                                      : Colors.grey[300],
                                  size: 20,
                                ),
                              ),
                              SizedBox(
                                width: 25,
                                child: Center(
                                  child: Text(
                                    "$count",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap:
                                    _totalAreasAssigned <
                                        _cantidadPasajerosGenericos
                                    ? () => _incrementAreaCount(area.id)
                                    : null,
                                child: Icon(
                                  Icons.add_circle_outline,
                                  color:
                                      _totalAreasAssigned <
                                          _cantidadPasajerosGenericos
                                      ? Colors.green
                                      : Colors.grey[300],
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 15),

        // ... (Resto del código: Buscador y Lista de Pasajeros Registrados igual que antes) ...
        TextField(
          onChanged: (val) => setState(() => _searchQuery = val),
          decoration: InputDecoration(
            hintText: 'Buscar pasajero por nombre...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.grey.shade100,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 0,
            ),
          ),
        ),

        const SizedBox(height: 10),

        if (_pasajerosSeleccionados.isNotEmpty)
          Wrap(
            spacing: 6.0,
            children: _pasajerosSeleccionados
                .map(
                  (p) => Chip(
                    label: Text(
                      p.nombreCompleto ?? '',
                      style: const TextStyle(fontSize: 12),
                    ),
                    deleteIcon: const Icon(Icons.close, size: 16),
                    onDeleted: () => setState(
                      () => _pasajerosSeleccionados.removeWhere(
                        (sp) => sp.id == p.id,
                      ),
                    ),
                    backgroundColor: Colors.green.shade100,
                  ),
                )
                .toList(),
          ),

        const SizedBox(height: 10),

        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: areaKeys.length,
          itemBuilder: (context, index) {
            final area = areaKeys[index];
            final list = groupedPassengers[area]!;
            return ExpansionTile(
              title: Text(
                area,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              children: list.map((usuario) {
                final isSelected = _pasajerosSeleccionados.any(
                  (p) => p.id == usuario.id,
                );
                return CheckboxListTile(
                  dense: true,
                  title: Text(usuario.nombreCompleto ?? 'Sin Nombre'),
                  value: isSelected,
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        if (_totalSelected < _maxCapacity) {
                          _pasajerosSeleccionados.add(usuario);
                        } else {
                          NotificationService.showError(
                            context,
                            message: 'Capacidad máxima alcanzada',
                          );
                        }
                      } else {
                        _pasajerosSeleccionados.removeWhere(
                          (p) => p.id == usuario.id,
                        );
                      }
                    });
                  },
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
