import 'package:flutter/material.dart';
import 'package:gramalote_movil/api/api_service.dart';
import 'package:gramalote_movil/services/notification_service.dart';

import 'package:gramalote_movil/widgets/widgets.dart';

class RequestDetailsScreen extends StatefulWidget {
  final Set<String> selectedServices;
  final String token;

  const RequestDetailsScreen({
    super.key,
    required this.selectedServices,
    required this.token,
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
        TransportFormTab(key: _transportFormKey, token: widget.token),
      );
    }

    // --- CORRECCIÓN APLICADA AQUÍ ---
    if (widget.selectedServices.contains('Alojamiento')) {
      _tabs.add(const Tab(icon: Icon(Icons.hotel), text: 'Alojamiento'));
      _tabViews.add(
        LodgingFormTab(
          // Se añade el parámetro aquí
          key: _lodgingFormKey,
          token: widget.token,
          snacksEnabled: widget.selectedServices.contains('Snacks'),
        ),
      );
    }

    // El TabController ya no tiene el código que causaba el segundo error.
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  Future<void> _handleConfirmarSolicitud() async {
    setState(() => _isLoading = true);

    // ignore: unused_local_variable
    final transportData = _transportFormKey.currentState?.getFormData();
    final lodgingData = _lodgingFormKey.currentState?.getFormData();

    try {
      // Lógica para enviar solicitud de IDA
      if (lodgingData != null && lodgingData['lodgingDetails'] != null) {
        final details = lodgingData['lodgingDetails'];
        final solicitudAlojamiento = SolicitudRequest(
          requiereTransporte: false,
          requiereAlojamiento: true,
          requiereSnacks:
              lodgingData['snackDetails'] != null, // Es true si hay snacks
          fechaIngresoHotel: (details['fechaIngreso'] as DateTime)
              .toIso8601String()
              .split('T')
              .first,
          fechaSalidaHotel: (details['fechaSalida'] as DateTime)
              .toIso8601String()
              .split('T')
              .first,
          pasajerosIds: [],
        );
        await ApiService().crearSolicitud(widget.token, solicitudAlojamiento);
      }

      // --- NUEVA LÓGICA PARA ENVIAR SOLICITUD DE SNACKS ---
      if (lodgingData != null && lodgingData['snackDetails'] != null) {
        final details = lodgingData['snackDetails'];
        final solicitudSnacks = SolicitudRequest(
          requiereTransporte: false,
          requiereAlojamiento: false, // Esta solicitud es solo de snacks
          requiereSnacks: true,
          snacksDetalle: (details['snacks'] as List).cast<Map<String, int>>(),
          pasajerosIds: [], // O asociar al usuario principal si es necesario
        );
        await ApiService().crearSolicitud(widget.token, solicitudSnacks);
      }
      setState(() => _isLoading = false);
      if (mounted) {
        // Simplemente llamas al método de éxito con el mensaje
        NotificationService.showSuccess(
          context,
          message: '¡Solicitud(es) creada(s) con éxito!',
        );
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        NotificationService.showError(context, message: e.toString());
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalles de la Solicitud'),
        bottom: TabBar(controller: _tabController, tabs: _tabs),
      ),
      body: _isLoading
          ? const LoadingIndicator()
          : TabBarView(controller: _tabController, children: _tabViews),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60.0, horizontal: 60),
        child: CustomButton(
          text: 'Confirmar Solicitud',
          onPressed: _handleConfirmarSolicitud,
        ),
      ),
    );
  }
}
