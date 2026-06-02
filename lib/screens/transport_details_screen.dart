import 'package:flutter/material.dart';
import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/models/geocerca.dart';
import 'package:logistica_transporte/models/usuario.dart';
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/widgets/widgets.dart';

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

  // --- VARIABLES VIAJE IDA ---
  int? _idaPuntoRecogidaId;
  int? _idaPuntoLlegadaId;
  DateTime _idaFecha = DateTime.now();
  int? _idaPasajeroId;
  final TextEditingController _observacionesIdaCtrl = TextEditingController();

  // Manual Ida
  bool _isManualRecogidaIda = false;
  final _manualRecogidaIdaCtrl = TextEditingController();
  bool _isManualLlegadaIda = false;
  final _manualLlegadaIdaCtrl = TextEditingController();

  // --- VARIABLES VIAJE REGRESO ---
  int? _regresoPuntoRecogidaId;
  int? _regresoPuntoLlegadaId;
  DateTime _regresoFecha = DateTime.now();
  int? _regresoPasajeroId;
  final TextEditingController _observacionesRegresoCtrl =
      TextEditingController();

  // Manual Regreso
  bool _isManualRecogidaRegreso = false;
  final _manualRecogidaRegresoCtrl = TextEditingController();
  bool _isManualLlegadaRegreso = false;
  final _manualLlegadaRegresoCtrl = TextEditingController();

  // Datos Generales
  List<Geocerca> _geocercas = [];
  List<Usuario> _pasajeros = [];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _manualRecogidaIdaCtrl.dispose();
    _manualLlegadaIdaCtrl.dispose();
    _manualRecogidaRegresoCtrl.dispose();
    _manualLlegadaRegresoCtrl.dispose();
    _observacionesIdaCtrl.dispose();
    _observacionesRegresoCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleConfirmarSolicitud() async {
    // Validaciones visuales
    if (_isIdaSelected && !_isIdaFormCompleted) {
      NotificationService.showError(
        context,
        message: 'Confirma el formulario de IDA (botón Aceptar).',
      );
      return;
    }
    if (_isRegresoSelected && !_isRegresoFormCompleted) {
      NotificationService.showError(
        context,
        message: 'Confirma el formulario de REGRESO (botón Aceptar).',
      );
      return;
    }
    if (!_isIdaSelected && !_isRegresoSelected) {
      NotificationService.showError(
        context,
        message: 'Debes seleccionar al menos un trayecto.',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // --- A. ENVIAR SOLICITUD IDA ---
      if (_isIdaSelected) {
        int? idRecogida;
        String? textoRecogida;
        if (_isManualRecogidaIda) {
          if (_manualRecogidaIdaCtrl.text.isEmpty)
            throw Exception("Escribe la dirección de recogida en IDA");
          textoRecogida = _manualRecogidaIdaCtrl.text;
        } else {
          if (_idaPuntoRecogidaId == null)
            throw Exception("Selecciona punto recogida IDA");
          idRecogida = _idaPuntoRecogidaId;
        }

        int? idLlegada;
        String? textoLlegada;
        if (_isManualLlegadaIda) {
          if (_manualLlegadaIdaCtrl.text.isEmpty)
            throw Exception("Escribe la dirección de llegada en IDA");
          textoLlegada = _manualLlegadaIdaCtrl.text;
        } else {
          if (_idaPuntoLlegadaId == null)
            throw Exception("Selecciona punto llegada IDA");
          idLlegada = _idaPuntoLlegadaId;
        }

        final solicitudIda = SolicitudRequest(
          tipoSolicitud: 'TRANSPORTE',
          requiereTransporte: true,
          requiereAlojamiento: false,
          requiereSnacks: false,
          puntoRecogidaId: idRecogida,
          direccionRecogidaManual: textoRecogida,
          puntoLlegadaId: idLlegada,
          direccionLlegadaManual: textoLlegada,
          fechaViaje: _idaFecha.toIso8601String().split('T').first,
          horaViaje:
              '${_idaFecha.hour.toString().padLeft(2, '0')}:${_idaFecha.minute.toString().padLeft(2, '0')}',
          pasajerosIds: _idaPasajeroId != null ? [_idaPasajeroId!] : [],
          observaciones: _observacionesIdaCtrl.text,
          detalleSnacks: {},
        );

        await _apiService.crearSolicitud(widget.token, solicitudIda);
      }

      // --- B. ENVIAR SOLICITUD REGRESO ---
      if (_isRegresoSelected) {
        int? idRecogida;
        String? textoRecogida;
        if (_isManualRecogidaRegreso) {
          if (_manualRecogidaRegresoCtrl.text.isEmpty)
            throw Exception("Escribe la dirección de recogida en REGRESO");
          textoRecogida = _manualRecogidaRegresoCtrl.text;
        } else {
          if (_regresoPuntoRecogidaId == null)
            throw Exception("Selecciona punto recogida REGRESO");
          idRecogida = _regresoPuntoRecogidaId;
        }

        int? idLlegada;
        String? textoLlegada;
        if (_isManualLlegadaRegreso) {
          if (_manualLlegadaRegresoCtrl.text.isEmpty)
            throw Exception("Escribe la dirección de llegada en REGRESO");
          textoLlegada = _manualLlegadaRegresoCtrl.text;
        } else {
          if (_regresoPuntoLlegadaId == null)
            throw Exception("Selecciona punto llegada REGRESO");
          idLlegada = _regresoPuntoLlegadaId;
        }

        final solicitudRegreso = SolicitudRequest(
          tipoSolicitud: 'TRANSPORTE',
          requiereTransporte: true,
          requiereAlojamiento: false,
          requiereSnacks: false,
          puntoRecogidaId: idRecogida,
          direccionRecogidaManual: textoRecogida,
          puntoLlegadaId: idLlegada,
          direccionLlegadaManual: textoLlegada,
          fechaViaje: _regresoFecha.toIso8601String().split('T').first,
          horaViaje:
              '${_regresoFecha.hour.toString().padLeft(2, '0')}:${_regresoFecha.minute.toString().padLeft(2, '0')}',
          pasajerosIds: _regresoPasajeroId != null ? [_regresoPasajeroId!] : [],
          observaciones: _observacionesRegresoCtrl.text,
          detalleSnacks: {},
        );

        await _apiService.crearSolicitud(widget.token, solicitudRegreso);
      }

      setState(() => _isLoading = false);
      if (mounted) {
        NotificationService.showSuccess(
          context,
          message: '¡Solicitud(es) creada(s) con éxito!',
        );
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        String errorMsg = e.toString().replaceAll("Exception:", "").trim();
        NotificationService.showError(context, message: errorMsg);
      }
    }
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al cargar datos: $e')));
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

  Widget _buildTransportForm({
    required String title,
    required bool isIda,
    required DateTime fecha,
    required int? pasajeroId,
    required ValueChanged<int?> onPasajeroChanged,
    required VoidCallback onAccept,

    required TextEditingController observacionesCtrl,

    required bool isManualRecogida,
    required ValueChanged<bool?> onToggleManualRecogida,
    required TextEditingController manualRecogidaCtrl,
    required int? recogidaId,
    required ValueChanged<int?> onRecogidaChanged,

    required bool isManualLlegada,
    required ValueChanged<bool?> onToggleManualLlegada,
    required TextEditingController manualLlegadaCtrl,
    required int? llegadaId,
    required ValueChanged<int?> onLlegadaChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 15),

          _buildLocationInput(
            label: "Punto de Recogida:",
            isManual: isManualRecogida,
            onManualToggle: onToggleManualRecogida,
            manualController: manualRecogidaCtrl,
            dropdownValue: recogidaId,
            onDropdownChanged: onRecogidaChanged,
          ),

          _buildLocationInput(
            label: "Punto de Llegada:",
            isManual: isManualLlegada,
            onManualToggle: onToggleManualLlegada,
            manualController: manualLlegadaCtrl,
            dropdownValue: llegadaId,
            onDropdownChanged: onLlegadaChanged,
          ),

          const Text(
            "Fecha y Hora:",
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '${fecha.day}/${fecha.month}/${fecha.year} - ${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
              ElevatedButton(
                onPressed: () => _selectDateTime(context, isIda),
                child: const Text('Cambiar'),
              ),
            ],
          ),

          const SizedBox(height: 15),
          CustomDropdown<int>(
            hintText: 'Pasajeros Adicionales (opcional)',
            value: pasajeroId,
            items: _pasajeros
                .map(
                  (item) => DropdownMenuItem<int>(
                    value: item.id,
                    child: Text(item.nombreCompleto ?? 'Sin nombre'),
                  ),
                )
                .toList(),
            onChanged: onPasajeroChanged,
          ),

          const SizedBox(height: 15),
          const Text(
            "Observaciones (opcional):",
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 5),
          CustomTextField(
            controller: observacionesCtrl,
            hintText: 'Ej: Llevaré maletas grandes...',
            icon: Icons.comment,
            keyboardType: TextInputType.multiline,
            //maxLines: 3,
          ),

          const SizedBox(height: 25),
          CustomButton(text: 'Aceptar', onPressed: onAccept),
        ],
      ),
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
    required VoidCallback onEdit,
  }) {
    String getName(int? id, bool isManual, TextEditingController ctrl) {
      if (isManual) return ctrl.text.isNotEmpty ? ctrl.text : "(Manual vacío)";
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
                const SizedBox(height: 4),
                Text(
                  'De: ${getName(recogidaId, isManualRecogida, manualRecogidaCtrl)}',
                ),
                Text(
                  'A:   ${getName(llegadaId, isManualLlegada, manualLlegadaCtrl)}',
                ),
                Text(
                  'Fecha: ${fecha.day}/${fecha.month} - ${fecha.hour}:${fecha.minute.toString().padLeft(2, '0')}',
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

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Detalles de la Solicitud')),
        resizeToAvoidBottomInset: true,
        body: _isLoading
            ? const LoadingIndicator()
            : SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  children: [
                    // --- IDA ---
                    CheckboxListTile(
                      title: const Text('Viaje de Ida'),
                      value: _isIdaSelected,
                      onChanged: (val) => setState(() {
                        _isIdaSelected = val!;
                        if (!val) _isIdaFormCompleted = false;
                      }),
                    ),
                    if (_isIdaSelected)
                      _isIdaFormCompleted
                          ? _buildTripSummary(
                              title: "Resumen Ida",
                              recogidaId: _idaPuntoRecogidaId,
                              isManualRecogida: _isManualRecogidaIda,
                              manualRecogidaCtrl: _manualRecogidaIdaCtrl,
                              llegadaId: _idaPuntoLlegadaId,
                              isManualLlegada: _isManualLlegadaIda,
                              manualLlegadaCtrl: _manualLlegadaIdaCtrl,
                              fecha: _idaFecha,
                              onEdit: () =>
                                  setState(() => _isIdaFormCompleted = false),
                            )
                          : _buildTransportForm(
                              title: 'Datos del Viaje de Ida',
                              isIda: true,
                              fecha: _idaFecha,
                              pasajeroId: _idaPasajeroId,
                              onPasajeroChanged: (val) =>
                                  setState(() => _idaPasajeroId = val),
                              onAccept: () =>
                                  setState(() => _isIdaFormCompleted = true),

                              observacionesCtrl: _observacionesIdaCtrl,

                              isManualRecogida: _isManualRecogidaIda,
                              onToggleManualRecogida: (val) => setState(() {
                                _isManualRecogidaIda = val ?? false;
                                if (val == true) _idaPuntoRecogidaId = null;
                              }),
                              manualRecogidaCtrl: _manualRecogidaIdaCtrl,
                              recogidaId: _idaPuntoRecogidaId,
                              onRecogidaChanged: (val) =>
                                  setState(() => _idaPuntoRecogidaId = val),

                              isManualLlegada: _isManualLlegadaIda,
                              onToggleManualLlegada: (val) => setState(() {
                                _isManualLlegadaIda = val ?? false;
                                if (val == true) _idaPuntoLlegadaId = null;
                              }),
                              manualLlegadaCtrl: _manualLlegadaIdaCtrl,
                              llegadaId: _idaPuntoLlegadaId,
                              onLlegadaChanged: (val) =>
                                  setState(() => _idaPuntoLlegadaId = val),
                            ),

                    // --- REGRESO ---
                    CheckboxListTile(
                      title: const Text('Viaje de Regreso'),
                      value: _isRegresoSelected,
                      onChanged: (val) => setState(() {
                        _isRegresoSelected = val!;
                        if (!val) _isRegresoFormCompleted = false;
                      }),
                    ),
                    if (_isRegresoSelected)
                      _isRegresoFormCompleted
                          ? _buildTripSummary(
                              title: "Resumen Regreso",
                              recogidaId: _regresoPuntoRecogidaId,
                              isManualRecogida: _isManualRecogidaRegreso,
                              manualRecogidaCtrl: _manualRecogidaRegresoCtrl,
                              llegadaId: _regresoPuntoLlegadaId,
                              isManualLlegada: _isManualLlegadaRegreso,
                              manualLlegadaCtrl: _manualLlegadaRegresoCtrl,
                              fecha: _regresoFecha,
                              onEdit: () => setState(
                                () => _isRegresoFormCompleted = false,
                              ),
                            )
                          : _buildTransportForm(
                              title: 'Datos del Viaje de Regreso',
                              isIda: false,
                              fecha: _regresoFecha,
                              pasajeroId: _regresoPasajeroId,
                              onPasajeroChanged: (val) =>
                                  setState(() => _regresoPasajeroId = val),
                              onAccept: () => setState(
                                () => _isRegresoFormCompleted = true,
                              ),

                              observacionesCtrl: _observacionesRegresoCtrl,

                              isManualRecogida: _isManualRecogidaRegreso,
                              onToggleManualRecogida: (val) => setState(() {
                                _isManualRecogidaRegreso = val ?? false;
                                if (val == true) _regresoPuntoRecogidaId = null;
                              }),
                              manualRecogidaCtrl: _manualRecogidaRegresoCtrl,
                              recogidaId: _regresoPuntoRecogidaId,
                              onRecogidaChanged: (val) =>
                                  setState(() => _regresoPuntoRecogidaId = val),

                              isManualLlegada: _isManualLlegadaRegreso,
                              onToggleManualLlegada: (val) => setState(() {
                                _isManualLlegadaRegreso = val ?? false;
                                if (val == true) _regresoPuntoLlegadaId = null;
                              }),
                              manualLlegadaCtrl: _manualLlegadaRegresoCtrl,
                              llegadaId: _regresoPuntoLlegadaId,
                              onLlegadaChanged: (val) =>
                                  setState(() => _regresoPuntoLlegadaId = val),
                            ),

                    // === AQUÍ ESTABA EL ERROR: HEMOS QUITADO EL CAMPO "OBSERVACIONES GENERALES" ===
                    if (_isIdaSelected || _isRegresoSelected)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40.0,
                          vertical: 30,
                        ),
                        child: CustomButton(
                          text: 'Confirmar Solicitud',
                          onPressed: _handleConfirmarSolicitud,
                        ),
                      ),

                    // Espaciador para el teclado
                    SizedBox(
                      height: MediaQuery.of(context).viewInsets.bottom + 200,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
