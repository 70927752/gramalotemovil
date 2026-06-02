import 'package:flutter/material.dart';
import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/models/solicitud.dart';
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/widgets/widgets.dart';
// Asegúrate de tener importado TransportFormTab si está en otro archivo
// import 'package:logistica_transporte/screens/tabs/transport_form_tab.dart';

class RequestDetailsScreen extends StatefulWidget {
  final Set<String> selectedServices;
  final String token;
  final bool isOccasional;

  final Solicitud? solicitudAEditar;

  const RequestDetailsScreen({
    super.key,
    required this.selectedServices,
    required this.token,
    required this.isOccasional,
    this.solicitudAEditar,
  });

  @override
  State<RequestDetailsScreen> createState() => _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends State<RequestDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late List<Widget> _tabs;
  late List<Widget> _tabViews;

  final _transportFormKey = GlobalKey<TransportFormTabState>();
  final _lodgingFormKey = GlobalKey<LodgingFormTabState>();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabs = [];
    _tabViews = [];

    if (widget.selectedServices.contains('Transporte')) {
      _tabs.add(
        const Tab(icon: Icon(Icons.directions_car), text: 'Transporte'),
      );
      _tabViews.add(
        TransportFormTab(
          key: _transportFormKey,
          token: widget.token,
          isOccasional: widget.isOccasional,
          solicitudAEditar: widget.solicitudAEditar, // Pasamos el dato
        ),
      );
    }

    if (widget.selectedServices.contains('Alojamiento')) {
      _tabs.add(const Tab(icon: Icon(Icons.hotel), text: 'Alojamiento'));
      _tabViews.add(
        LodgingFormTab(
          key: _lodgingFormKey,
          token: widget.token,
          snacksEnabled: widget.selectedServices.contains('Snacks'),
          solicitudAEditar: widget.solicitudAEditar, // Pasamos el dato
        ),
      );
    }

    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  // --- FUNCIÓN AUXILIAR PARA ARMAR SOLICITUD DE TRANSPORTE ---
  SolicitudRequest _buildTransportRequest(Map<String, dynamic> data) {
    return SolicitudRequest(
      tipoSolicitud: 'TRANSPORTE',
      requiereTransporte: true,
      requiereAlojamiento: false,
      requiereSnacks: false,

      esTransporteFijo: !widget.isOccasional,

      // Mapeo de IDs (Geocercas)
      puntoRecogidaId: data['puntoRecogidaId'],
      puntoLlegadaId: data['puntoLlegadaId'],

      // NUEVO: Mapeo de Direcciones Manuales (Punto Ocasional)
      direccionRecogidaManual: data['direccionRecogidaManual'],
      direccionLlegadaManual: data['direccionLlegadaManual'],

      fechaViaje: (data['fechaViaje'] as DateTime?)
          ?.toIso8601String()
          .split('T')
          .first,
      horaViaje: data['horaViaje'] != null
          ? '${(data['horaViaje'] as DateTime).hour.toString().padLeft(2, '0')}:${(data['horaViaje'] as DateTime).minute.toString().padLeft(2, '0')}'
          : null,
      pasajerosIds: (data['pasajerosIds'] as List?)?.cast<int>() ?? [],
      observaciones: data['observaciones'],
      detalleSnacks: {},
    );
  }

  // --- FUNCIÓN AUXILIAR PARA ARMAR SOLICITUD DE HOSPEDAJE ---
  SolicitudRequest _buildLodgingRequest(Map<String, dynamic> data) {
    final lodgingDetails = data['lodgingDetails'];
    final snackDetails = data['snackDetails'];

    Map<String, int> mapaSnacks = {};
    if (snackDetails != null && snackDetails['snacks'] != null) {
      List<dynamic> lista = snackDetails['snacks'];
      for (var item in lista) {
        if (item['cantidad'] > 0) {
          mapaSnacks[item['snackId'].toString()] = item['cantidad'];
        }
      }
    }
    bool tieneSnacks = mapaSnacks.isNotEmpty;

    return SolicitudRequest(
      tipoSolicitud: 'HOSPEDAJE',
      requiereTransporte: false,
      requiereAlojamiento: true,
      requiereSnacks: tieneSnacks,

      fechaIngresoHotel: (lodgingDetails['fechaIngreso'] as DateTime)
          .toIso8601String()
          .split('T')
          .first,
      fechaSalidaHotel: (lodgingDetails['fechaSalida'] as DateTime)
          .toIso8601String()
          .split('T')
          .first,

      pasajerosIds: [],
      observaciones: data['observaciones'] ?? '',
      detalleSnacks: mapaSnacks,
    );
  }

  Future<void> _handleConfirmarSolicitud() async {
    final bool reqTransporte = widget.selectedServices.contains('Transporte');
    final bool reqAlojamiento = widget.selectedServices.contains('Alojamiento');

    // --- 1. VALIDACIONES ---
    if (reqTransporte) {
      if (_transportFormKey.currentState == null ||
          !_transportFormKey.currentState!.validateForm()) {
        _tabController.animateTo(0);
        return;
      }
    }
    if (reqAlojamiento) {
      int index = reqTransporte ? 1 : 0;
      if (_lodgingFormKey.currentState == null ||
          !_lodgingFormKey.currentState!.validateForm()) {
        _tabController.animateTo(index);
        return;
      }
    }

    // Encendemos el circulito de carga
    setState(() => _isLoading = true);

    final dynamic tDataFull = reqTransporte
        ? _transportFormKey.currentState?.getFormData()
        : null;

    final lData = reqAlojamiento
        ? _lodgingFormKey.currentState?.getFormData()
        : null;

    try {
      // ======================================================
      // ENVÍO DE TRANSPORTE
      // ======================================================
      if (tDataFull != null) {
        if (tDataFull is Map &&
            (tDataFull.containsKey('ida') ||
                tDataFull.containsKey('regreso'))) {
          if (tDataFull['ida'] != null) {
            final reqIda = _buildTransportRequest(tDataFull['ida']);
            if (widget.solicitudAEditar != null) {
              await ApiService().editarSolicitud(
                widget.token,
                widget.solicitudAEditar!.id,
                reqIda,
              );
            } else {
              await ApiService().crearSolicitud(widget.token, reqIda);
            }
          }
          if (tDataFull['regreso'] != null && widget.solicitudAEditar == null) {
            await Future.delayed(const Duration(milliseconds: 300));
            await ApiService().crearSolicitud(
              widget.token,
              _buildTransportRequest(tDataFull['regreso']),
            );
          }
        } else {
          final req = _buildTransportRequest(tDataFull);
          if (widget.solicitudAEditar != null) {
            await ApiService().editarSolicitud(
              widget.token,
              widget.solicitudAEditar!.id,
              req,
            );
          } else {
            await ApiService().crearSolicitud(widget.token, req);
          }
        }
      }

      // ======================================================
      // ENVÍO DE ALOJAMIENTO
      // ======================================================
      if (lData != null) {
        if (tDataFull != null)
          await Future.delayed(const Duration(milliseconds: 300));

        final reqAloj = _buildLodgingRequest(lData);
        if (widget.solicitudAEditar != null) {
          await ApiService().editarSolicitud(
            widget.token,
            widget.solicitudAEditar!.id,
            reqAloj,
          );
        } else {
          await ApiService().crearSolicitud(widget.token, reqAloj);
        }
      }

      // ======================================================
      // ÉXITO: APAGAR CARGA Y NAVEGAR
      // ======================================================
      setState(() => _isLoading = false);
      if (mounted) {
        NotificationService.showSuccess(
          context,
          message: widget.solicitudAEditar != null
              ? '¡Solicitud actualizada exitosamente!'
              : '¡Solicitud(es) creada(s)!',
        );

        // Mejoramos la navegación: Si edita vuelve a la lista, si crea vuelve al inicio
        if (widget.solicitudAEditar != null) {
          Navigator.pop(context);
        } else {
          Navigator.popUntil(context, (route) => route.isFirst);
        }
      }
    } catch (e) {
      // SI HAY ERROR: APAGAR CARGA Y MOSTRAR ALERTA
      print("Error capturado: $e");
      setState(() => _isLoading = false);
      if (mounted) {
        NotificationService.showError(
          context,
          message: 'Ocurrió un error. Intenta de nuevo.',
        );
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color colorDorado = Theme.of(context).colorScheme.secondary;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalles de la Solicitud'),
        bottom: TabBar(
          controller: _tabController,
          tabs: _tabs,
          indicatorColor: colorDorado,
          labelColor: colorDorado,
          unselectedLabelColor: Colors.white.withOpacity(0.7),
        ),
      ),
      body: _isLoading
          ? const LoadingIndicator()
          : TabBarView(controller: _tabController, children: _tabViews),

      // Bottom Bar LIMPIA: Solo el botón, sin campos de texto extra
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20.0),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(blurRadius: 5, color: Colors.black12)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomButton(
              text: 'Confirmar Solicitud',
              onPressed: _handleConfirmarSolicitud,
            ),
            const SizedBox(height: 40), // Padding inferior seguro
          ],
        ),
      ),
    );
  }
}
