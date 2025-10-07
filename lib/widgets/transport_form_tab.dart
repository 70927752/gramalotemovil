import 'package:flutter/material.dart';
import 'package:gramalote_movil/api/api_service.dart';
import 'package:gramalote_movil/models/geocerca.dart';
import 'package:gramalote_movil/models/usuario.dart';
import 'package:gramalote_movil/widgets/widgets.dart';

class TransportFormTab extends StatefulWidget {
  final String token;
  const TransportFormTab({super.key, required this.token});

  @override
  TransportFormTabState createState() => TransportFormTabState();
}

class TransportFormTabState extends State<TransportFormTab> {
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

  Map<String, dynamic> getFormData() {
    return {
      'isIdaSelected': _isIdaSelected,
      'isRegresoSelected': _isRegresoSelected,
      'idaDetails': _isIdaSelected && _isIdaFormCompleted
          ? {
              'puntoRecogidaId': _idaPuntoRecogidaId,
              'puntoLlegadaId': _idaPuntoLlegadaId,
              'fecha': _idaFecha,
              'pasajeroId': _idaPasajeroId,
              'observaciones': _idaObservacionesController.text,
            }
          : null,
      'regresoDetails': _isRegresoSelected && _isRegresoFormCompleted
          ? {
              'puntoRecogidaId': _regresoPuntoRecogidaId,
              'puntoLlegadaId': _regresoPuntoLlegadaId,
              'fecha': _regresoFecha,
              'pasajeroId': _regresoPasajeroId,
              'observaciones': _regresoObservacionesController.text,
            }
          : null,
    };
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
          'Sin Nombre';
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
                    child: Text(item.nombre ?? ''),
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
                    child: Text(item.nombre ?? ''),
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
                    child: Text(item.nombreCompleto ?? ''),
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
    return _isLoading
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
                          observacionesController: _idaObservacionesController,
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
              ],
            ),
          );
  }
}
