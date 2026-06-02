import 'package:flutter/material.dart';
import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/models/geocerca.dart';
import 'package:logistica_transporte/models/solicitud.dart';
import 'package:logistica_transporte/models/usuario.dart';
import 'package:logistica_transporte/screens/passenger_selection_screen.dart'; // Asegúrate de tener esta importación
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/widgets/widgets.dart';

class TransportFormTab extends StatefulWidget {
  final String token;
  final bool isOccasional;
  final Solicitud? solicitudAEditar;
  const TransportFormTab({
    super.key,
    required this.token,
    required this.isOccasional,
    this.solicitudAEditar,
  });

  @override
  TransportFormTabState createState() => TransportFormTabState();
}

class TransportFormTabState extends State<TransportFormTab>
    with AutomaticKeepAliveClientMixin<TransportFormTab> {
  final _idaFormKey = GlobalKey<FormState>();
  final _regresoFormKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();

  bool _isLoading = true;
  bool _isIdaSelected = false;
  bool _isRegresoSelected = false;
  bool _isIdaFormCompleted = false;
  bool _isRegresoFormCompleted = false;

  List<Geocerca> _geocercas = [];
  List<Usuario> _pasajeros = [];

  // --- VARIABLES VIAJE IDA ---
  int? _idaPuntoRecogidaId;
  int? _idaPuntoLlegadaId;
  DateTime _idaFecha = DateTime.now();
  List<Usuario> _idaPasajerosSeleccionados = [];
  final _idaObservacionesController = TextEditingController();

  // Manual Ida
  bool _isManualRecogidaIda = false;
  final _manualRecogidaIdaCtrl = TextEditingController();
  bool _isManualLlegadaIda = false;
  final _manualLlegadaIdaCtrl = TextEditingController();

  // --- VARIABLES VIAJE REGRESO ---
  int? _regresoPuntoRecogidaId;
  int? _regresoPuntoLlegadaId;
  DateTime _regresoFecha = DateTime.now();
  List<Usuario> _regresoPasajerosSeleccionados = [];
  final _regresoObservacionesController = TextEditingController();

  // Manual Regreso
  bool _isManualRecogidaRegreso = false;
  final _manualRecogidaRegresoCtrl = TextEditingController();
  bool _isManualLlegadaRegreso = false;
  final _manualLlegadaRegresoCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _idaObservacionesController.dispose();
    _regresoObservacionesController.dispose();
    _manualRecogidaIdaCtrl.dispose();
    _manualLlegadaIdaCtrl.dispose();
    _manualRecogidaRegresoCtrl.dispose();
    _manualLlegadaRegresoCtrl.dispose();
    super.dispose();
  }

  bool validateForm() {
    if (!_isIdaSelected && !_isRegresoSelected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Debes seleccionar al menos un trayecto (Ida o Regreso).',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return false;
    }

    if (_isIdaSelected && !_isIdaFormCompleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Por favor, confirma los datos del viaje de Ida (Botón Aceptar).',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return false;
    }

    if (_isRegresoSelected && !_isRegresoFormCompleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Por favor, confirma los datos del viaje de Regreso (Botón Aceptar).',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return false;
    }
    return true;
  }

  Map<String, dynamic>? getFormData() {
    Map<String, dynamic>? dataIda;
    if (_isIdaSelected) {
      dataIda = {
        'puntoRecogidaId': _isManualRecogidaIda ? null : _idaPuntoRecogidaId,
        'direccionRecogidaManual': _isManualRecogidaIda
            ? _manualRecogidaIdaCtrl.text
            : null,
        'puntoLlegadaId': _isManualLlegadaIda ? null : _idaPuntoLlegadaId,
        'direccionLlegadaManual': _isManualLlegadaIda
            ? _manualLlegadaIdaCtrl.text
            : null,
        'fechaViaje': _idaFecha,
        'horaViaje': _idaFecha,
        'pasajerosIds': _idaPasajerosSeleccionados.map((p) => p.id).toList(),
        'observaciones': _idaObservacionesController.text,
      };
    }

    Map<String, dynamic>? dataRegreso;
    if (_isRegresoSelected) {
      dataRegreso = {
        'puntoRecogidaId': _isManualRecogidaRegreso
            ? null
            : _regresoPuntoRecogidaId,
        'direccionRecogidaManual': _isManualRecogidaRegreso
            ? _manualRecogidaRegresoCtrl.text
            : null,
        'puntoLlegadaId': _isManualLlegadaRegreso
            ? null
            : _regresoPuntoLlegadaId,
        'direccionLlegadaManual': _isManualLlegadaRegreso
            ? _manualLlegadaRegresoCtrl.text
            : null,
        'fechaViaje': _regresoFecha,
        'horaViaje': _regresoFecha,
        'pasajerosIds': _regresoPasajerosSeleccionados
            .map((p) => p.id)
            .toList(),
        'observaciones': _regresoObservacionesController.text,
      };
    }

    if (dataIda == null && dataRegreso == null) return null;
    return {'ida': dataIda, 'regreso': dataRegreso};
  }

  Future<void> _cargarDatos() async {
    try {
      List<Geocerca> geocercas;
      if (widget.isOccasional) {
        geocercas = await _apiService.getGeocercasOcasionales(widget.token);
      } else {
        geocercas = await _apiService.getGeocercasFijas(widget.token);
      }
      final pasajeros = await _apiService.getPasajeros(widget.token);

      if (!mounted) return;

      setState(() {
        final seenGeocercas = <int>{};
        _geocercas = geocercas.where((g) => seenGeocercas.add(g.id!)).toList();

        final seenPasajeros = <int>{};
        _pasajeros = pasajeros.where((p) => seenPasajeros.add(p.id!)).toList();

        _isLoading = false;

        if (widget.solicitudAEditar != null) {
          _prellenarDatosEdicion();
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al cargar datos: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _prellenarDatosEdicion() {
    final s = widget.solicitudAEditar!;
    _isIdaSelected = true;
    _isIdaFormCompleted = false;

    if (s.direccionRecogidaManual != null &&
        s.direccionRecogidaManual!.isNotEmpty) {
      _isManualRecogidaIda = true;
      _manualRecogidaIdaCtrl.text = s.direccionRecogidaManual!;
    } else if (s.puntoRecogida != null) {
      int idOrigen = s.puntoRecogida!.id!;
      if (_geocercas.any((g) => g.id == idOrigen)) {
        _idaPuntoRecogidaId = idOrigen;
      }
    }

    if (s.direccionLlegadaManual != null &&
        s.direccionLlegadaManual!.isNotEmpty) {
      _isManualLlegadaIda = true;
      _manualLlegadaIdaCtrl.text = s.direccionLlegadaManual!;
    } else if (s.puntoLlegada != null) {
      int idDestino = s.puntoLlegada!.id!;
      if (_geocercas.any((g) => g.id == idDestino)) {
        _idaPuntoLlegadaId = idDestino;
      }
    }

    try {
      if (s.fechaViaje != null) {
        DateTime parsedDate = DateTime.parse(s.fechaViaje!);
        if (s.horaViaje != null) {
          final partesHora = s.horaViaje!.split(':');
          parsedDate = DateTime(
            parsedDate.year,
            parsedDate.month,
            parsedDate.day,
            int.parse(partesHora[0]),
            int.parse(partesHora[1]),
          );
        }
        _idaFecha = parsedDate;
      }
    } catch (e) {
      print("Error parseando fecha al editar: $e");
    }

    if (s.observaciones != null) {
      _idaObservacionesController.text = s.observaciones!;
    }
  }

  Future<void> _selectDateTime(BuildContext context, bool isIda) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: isIda ? _idaFecha : _regresoFecha,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(2101),
    );
    if (pickedDate != null && mounted) {
      final TimeOfDay? pickedTime = await showTimePicker(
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

  // --- MÉTODO PARA ABRIR LA SELECCIÓN MÚLTIPLE ---
  Future<void> _openPassengerSelectionScreen(bool isIda) async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => PassengerSelectionScreen(
          allPassengers: _pasajeros,
          initialSelection: isIda
              ? _idaPasajerosSeleccionados
              : _regresoPasajerosSeleccionados,
          initialGenericCount: 0,
          maxCapacity: 4,
          availableAreas: const [],
          isOccasional: true,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        if (isIda) {
          _idaPasajerosSeleccionados = result['registered'] as List<Usuario>;
        } else {
          _regresoPasajerosSeleccionados =
              result['registered'] as List<Usuario>;
        }
      });
    }
  }

  Widget _buildLocationInput({
    required String label,
    required bool isManual,
    required ValueChanged<bool?> onManualToggle,
    required TextEditingController manualController,
    required int? dropdownValue,
    required ValueChanged<int?> onDropdownChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
            Row(
              children: [
                const Text(
                  "Manual",
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                Checkbox(
                  value: isManual,
                  onChanged: onManualToggle,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ],
        ),
        if (isManual)
          CustomTextField(
            controller: manualController,
            hintText: 'Ingresa la dirección exacta...',
            icon: Icons.edit_location_alt,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Este campo es obligatorio en modo manual';
              }
              return null;
            },
          )
        else
          CustomDropdown<int>(
            hintText: 'Seleccione un punto...',
            value: dropdownValue,
            items: _geocercas
                .map(
                  (item) => DropdownMenuItem<int>(
                    value: item.id,
                    child: Text(
                      item.nombre ?? 'Sin nombre',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: onDropdownChanged,
          ),
        const SizedBox(height: 15),
      ],
    );
  }

  Widget _buildTripSummary({
    required String title,
    required int? recogidaId,
    required bool isManualRecogida,
    required TextEditingController manualRecogidaCtrl,

    required int? llegadaId,
    required bool isManualLlegada,
    required TextEditingController manualLlegadaCtrl,

    required DateTime fecha,
    required List<Usuario> pasajeros,
    required VoidCallback onEdit,
  }) {
    String getName(int? id, bool isManual, TextEditingController ctrl) {
      if (isManual) return ctrl.text.isNotEmpty ? ctrl.text : "(Manual)";
      if (id == null) return "No seleccionado";
      return _geocercas
              .firstWhere(
                (g) => g.id == id,
                orElse: () => Geocerca(id: 0, nombre: '?'),
              )
              .nombre ??
          '?';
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
                const SizedBox(height: 5),
                Text(
                  'De: ${getName(recogidaId, isManualRecogida, manualRecogidaCtrl)}',
                ),
                Text(
                  'A:   ${getName(llegadaId, isManualLlegada, manualLlegadaCtrl)}',
                ),
                Text(
                  'Fecha: ${fecha.day}/${fecha.month} ${fecha.hour}:${fecha.minute.toString().padLeft(2, '0')}',
                ),
                Text(
                  'Acompañantes: ${pasajeros.isNotEmpty ? pasajeros.map((p) => p.nombreCompleto).join(', ') : 'Ninguno'}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: Colors.blueGrey,
                  ),
                ),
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

    // Recogida Params
    required int? puntoRecogidaId,
    required bool isManualRecogida,
    required ValueChanged<bool?> onManualRecogidaToggle,
    required TextEditingController manualRecogidaCtrl,
    required ValueChanged<int?> onRecogidaChanged,

    // Llegada Params
    required int? puntoLlegadaId,
    required bool isManualLlegada,
    required ValueChanged<bool?> onManualLlegadaToggle,
    required TextEditingController manualLlegadaCtrl,
    required ValueChanged<int?> onLlegadaChanged,

    required DateTime fecha,
    required List<Usuario> pasajerosSeleccionados,
    required TextEditingController observacionesController,

    required VoidCallback onSelectPassengers,
    required VoidCallback onAccept,
  }) {
    return Form(
      key: isIda ? _idaFormKey : _regresoFormKey,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 15),

            // 1. RECOGIDA
            _buildLocationInput(
              label: "Punto de Recogida",
              isManual: isManualRecogida,
              onManualToggle: onManualRecogidaToggle,
              manualController: manualRecogidaCtrl,
              dropdownValue: puntoRecogidaId,
              onDropdownChanged: onRecogidaChanged,
            ),

            // 2. LLEGADA
            _buildLocationInput(
              label: "Punto de Llegada",
              isManual: isManualLlegada,
              onManualToggle: onManualLlegadaToggle,
              manualController: manualLlegadaCtrl,
              dropdownValue: puntoLlegadaId,
              onDropdownChanged: onLlegadaChanged,
            ),

            // 3. FECHA
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Fecha: ${fecha.day}/${fecha.month}/${fecha.year} ${fecha.hour}:${fecha.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => _selectDateTime(context, isIda),
                  child: const Text('Cambiar'),
                ),
              ],
            ),
            const SizedBox(height: 15),

            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.people),
              label: Text(
                'Acompañantes seleccionados: ${pasajerosSeleccionados.length}',
              ),
              onPressed: onSelectPassengers,
            ),
            const SizedBox(height: 5),
            const Text(
              "Nota: Si tu acompañante no aparece, pídele que se registre en la app.",
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey,
                fontStyle: FontStyle.italic,
              ),
            ),
            if (pasajerosSeleccionados.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6.0,
                runSpacing: -8.0,
                children: pasajerosSeleccionados
                    .map(
                      (p) => Chip(
                        label: Text(
                          p.nombreCompleto ?? '',
                          style: const TextStyle(fontSize: 11),
                        ),
                        backgroundColor: Colors.blue.shade50,
                        side: BorderSide.none,
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
            ],

            const SizedBox(height: 15),

            const Text(
              "Observaciones (opcional):",
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 5),
            CustomTextField(
              controller: observacionesController,
              hintText: 'Ej: Equipaje extra...',
              validator: (v) {
                return null;
              },
              keyboardType: TextInputType.multiline,
              icon: Icons.comment,
            ),
            const SizedBox(height: 20),

            CustomButton(
              text: 'Aceptar',
              onPressed: () {
                final currentFormKey = isIda ? _idaFormKey : _regresoFormKey;

                bool manualRecogidaOk = isManualRecogida
                    ? manualRecogidaCtrl.text.isNotEmpty
                    : puntoRecogidaId != null;
                bool manualLlegadaOk = isManualLlegada
                    ? manualLlegadaCtrl.text.isNotEmpty
                    : puntoLlegadaId != null;

                if (!manualRecogidaOk || !manualLlegadaOk) {
                  NotificationService.showError(
                    context,
                    message: 'Seleccione puntos de origen y destino válidos.',
                  );
                  return;
                }

                if (currentFormKey.currentState?.validate() ?? false) {
                  onAccept();
                } else {
                  NotificationService.showError(
                    context,
                    message: 'Por favor, complete los campos requeridos.',
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return _isLoading
        ? const LoadingIndicator()
        : SingleChildScrollView(
            padding: EdgeInsets.only(bottom: bottomPadding + 100),
            physics: const ClampingScrollPhysics(),
            child: Column(
              children: [
                // --- VIAJE IDA ---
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
                          isManualRecogida: _isManualRecogidaIda,
                          manualRecogidaCtrl: _manualRecogidaIdaCtrl,
                          llegadaId: _idaPuntoLlegadaId,
                          isManualLlegada: _isManualLlegadaIda,
                          manualLlegadaCtrl: _manualLlegadaIdaCtrl,
                          fecha: _idaFecha,
                          pasajeros: _idaPasajerosSeleccionados,
                          onEdit: () =>
                              setState(() => _isIdaFormCompleted = false),
                        )
                      : _buildTransportForm(
                          title: 'Datos del Viaje de Ida',
                          isIda: true,
                          puntoRecogidaId: _idaPuntoRecogidaId,
                          isManualRecogida: _isManualRecogidaIda,
                          manualRecogidaCtrl: _manualRecogidaIdaCtrl,
                          onManualRecogidaToggle: (val) => setState(() {
                            _isManualRecogidaIda = val ?? false;
                            if (val == true) _idaPuntoRecogidaId = null;
                          }),
                          onRecogidaChanged: (val) =>
                              setState(() => _idaPuntoRecogidaId = val),
                          puntoLlegadaId: _idaPuntoLlegadaId,
                          isManualLlegada: _isManualLlegadaIda,
                          manualLlegadaCtrl: _manualLlegadaIdaCtrl,
                          onManualLlegadaToggle: (val) => setState(() {
                            _isManualLlegadaIda = val ?? false;
                            if (val == true) _idaPuntoLlegadaId = null;
                          }),
                          onLlegadaChanged: (val) =>
                              setState(() => _idaPuntoLlegadaId = val),
                          fecha: _idaFecha,
                          pasajerosSeleccionados: _idaPasajerosSeleccionados,
                          observacionesController: _idaObservacionesController,
                          onSelectPassengers: () =>
                              _openPassengerSelectionScreen(true),
                          onAccept: () =>
                              setState(() => _isIdaFormCompleted = true),
                        ),

                // --- VIAJE REGRESO ---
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
                          isManualRecogida: _isManualRecogidaRegreso,
                          manualRecogidaCtrl: _manualRecogidaRegresoCtrl,
                          llegadaId: _regresoPuntoLlegadaId,
                          isManualLlegada: _isManualLlegadaRegreso,
                          manualLlegadaCtrl: _manualLlegadaRegresoCtrl,
                          fecha: _regresoFecha,
                          pasajeros: _regresoPasajerosSeleccionados,
                          onEdit: () =>
                              setState(() => _isRegresoFormCompleted = false),
                        )
                      : _buildTransportForm(
                          title: 'Datos del Viaje de Regreso',
                          isIda: false,
                          puntoRecogidaId: _regresoPuntoRecogidaId,
                          isManualRecogida: _isManualRecogidaRegreso,
                          manualRecogidaCtrl: _manualRecogidaRegresoCtrl,
                          onManualRecogidaToggle: (val) => setState(() {
                            _isManualRecogidaRegreso = val ?? false;
                            if (val == true) _regresoPuntoRecogidaId = null;
                          }),
                          onRecogidaChanged: (val) =>
                              setState(() => _regresoPuntoRecogidaId = val),
                          puntoLlegadaId: _regresoPuntoLlegadaId,
                          isManualLlegada: _isManualLlegadaRegreso,
                          manualLlegadaCtrl: _manualLlegadaRegresoCtrl,
                          onManualLlegadaToggle: (val) => setState(() {
                            _isManualLlegadaRegreso = val ?? false;
                            if (val == true) _regresoPuntoLlegadaId = null;
                          }),
                          onLlegadaChanged: (val) =>
                              setState(() => _regresoPuntoLlegadaId = val),
                          fecha: _regresoFecha,
                          pasajerosSeleccionados:
                              _regresoPasajerosSeleccionados,
                          observacionesController:
                              _regresoObservacionesController,
                          onSelectPassengers: () =>
                              _openPassengerSelectionScreen(false),
                          onAccept: () =>
                              setState(() => _isRegresoFormCompleted = true),
                        ),
              ],
            ),
          );
  }
}
