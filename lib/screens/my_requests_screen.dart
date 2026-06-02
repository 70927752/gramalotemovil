import 'package:flutter/material.dart';
import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/models/solicitud.dart';
import 'package:logistica_transporte/screens/request_details_screen.dart';
import 'package:logistica_transporte/screens/request_summary_screen.dart';
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/widgets/loading_indicator.dart';
import 'package:logistica_transporte/widgets/solicitud_list_item.dart';

class MyRequestsScreen extends StatefulWidget {
  final String token;
  const MyRequestsScreen({super.key, required this.token});

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<Solicitud>> _solicitudesFuture;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  void _loadRequests() {
    setState(() {
      _solicitudesFuture = _apiService.getMisSolicitudes(widget.token);
    });
  }

  Future<void> _refreshRequests() async {
    _loadRequests();
    await _solicitudesFuture;
  }

  // Función que llama al API
  Future<void> _ejecutarCancelacion(int id, String servicio) async {
    try {
      // Enviamos el servicio al ApiService
      await _apiService.cancelarSolicitud(widget.token, id, servicio: servicio);
      if (mounted) {
        NotificationService.showSuccess(
          context,
          message: 'Solicitud cancelada exitosamente.',
        );
        _refreshRequests(); // Recargamos las pestañas
      }
    } catch (e) {
      if (mounted) {
        NotificationService.showError(
          context,
          message: 'Error al cancelar: $e',
        );
      }
    }
  }

  // Función que muestra el cuadro de confirmación
  void _mostrarDialogoCancelar(int id, String filtro) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Cancelar Solicitud',
          style: TextStyle(color: Colors.red),
        ),
        content: const Text(
          '¿Estás seguro de que deseas cancelar esta solicitud? Esta acción no se puede deshacer.',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'No, mantener',
              style: TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context); // Cierra el modal
              _ejecutarCancelacion(
                id,
                filtro,
              ); // <-- Pasamos el filtro (ej. "SNACKS")
            },
            child: const Text(
              'Sí, Cancelar',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // Helper para construir la lista filtrada
  Widget _buildSolicitudesList(List<Solicitud> solicitudes, String filtro) {
    // 1. Filtrar la lista según el tab seleccionado
    final listaFiltrada = solicitudes.where((s) {
      final tipo = s.tipo.toUpperCase();
      switch (filtro) {
        case 'TRANSPORTE':
          return tipo.contains('TRANSPORTE');
        case 'HOSPEDAJE':
          return tipo.contains('ALOJAMIENTO') || tipo.contains('HOSPEDAJE');
        case 'SNACKS':
          return tipo.contains('SNACK') || tipo.contains('ALIMENTACION');
        default:
          return false;
      }
    }).toList();

    // 2. Si la lista filtrada está vacía
    if (listaFiltrada.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refreshRequests,
        child: Stack(
          children: [
            ListView(),
            Center(
              child: Text(
                'No tienes solicitudes de ${_formatTipoNombre(filtro)}.',
                style: const TextStyle(color: Colors.grey),
              ),
            ),
          ],
        ),
      );
    }

    // 3. Dibujar la lista
    return RefreshIndicator(
      onRefresh: _refreshRequests,
      child: ListView.builder(
        itemCount: listaFiltrada.length,
        itemBuilder: (context, index) {
          final solicitud = listaFiltrada[index];
          return SolicitudListItem(
            solicitud: solicitud,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      RequestSummaryScreen(solicitud: solicitud),
                ),
              ).then((_) => _refreshRequests());
            },
            // AQUI CONECTAMOS LOS BOTONES:
            onCancel: () => _mostrarDialogoCancelar(solicitud.id, filtro),
            onEdit: () {
              // 1. Determinar qué pestañas abrir según el tipo de solicitud
              Set<String> servicios = {};
              final tipo = solicitud.tipo.toUpperCase();

              if (tipo.contains('TRANSPORTE')) servicios.add('Transporte');
              if (tipo.contains('ALOJAMIENTO') || tipo.contains('HOSPEDAJE')) {
                servicios.add('Alojamiento');
              }
              if (tipo.contains('SNACK')) servicios.add('Snacks');

              // 2. Determinar si es un viaje ocasional leyendo la propiedad real de la solicitud
              bool esOcasional = !solicitud.esTransporteFijo;

              // 3. Navegar a la pantalla de detalles enviando la solicitud
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => RequestDetailsScreen(
                    token: widget.token,
                    selectedServices: servicios,
                    isOccasional: esOcasional,
                    solicitudAEditar: solicitud, // ¡Aquí pasamos la magia!
                  ),
                ),
              ).then((_) => _refreshRequests());
            },
          );
        },
      ),
    );
  }

  String _formatTipoNombre(String tipo) {
    if (tipo == 'HOSPEDAJE') return 'Hospedaje';
    if (tipo == 'SNACKS') return 'Snacks';
    return 'Transporte';
  }

  @override
  Widget build(BuildContext context) {
    // 1. Envolvemos el Scaffold en un DefaultTabController
    return DefaultTabController(
      length: 3, // 3 pestañas
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mis Solicitudes'),
          bottom: const TabBar(
            indicatorColor: Colors.white, // La línea debajo de la pestaña
            labelColor: Colors.white, // Color del texto/ícono seleccionado
            unselectedLabelColor: Colors
                .white60, // Color de los NO seleccionados (blanco con transparencia)
            tabs: [
              Tab(icon: Icon(Icons.directions_car), text: 'Transporte'),
              Tab(icon: Icon(Icons.hotel), text: 'Hospedaje'),
              Tab(icon: Icon(Icons.fastfood), text: 'Snacks'),
            ],
          ),
        ),
        body: FutureBuilder<List<Solicitud>>(
          future: _solicitudesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingIndicator();
            } else if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Error al cargar: ${snapshot.error}'),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _refreshRequests,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              );
            } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return RefreshIndicator(
                onRefresh: _refreshRequests,
                child: Stack(
                  children: [
                    ListView(),
                    const Center(child: Text('No tienes solicitudes.')),
                  ],
                ),
              );
            }

            final solicitudes = snapshot.data!;
            solicitudes.sort((a, b) => b.id.compareTo(a.id));

            // 2. El Body es un TabBarView que recibe el filtro para cada pestaña
            return TabBarView(
              children: [
                _buildSolicitudesList(solicitudes, 'TRANSPORTE'),
                _buildSolicitudesList(solicitudes, 'HOSPEDAJE'),
                _buildSolicitudesList(solicitudes, 'SNACKS'),
              ],
            );
          },
        ),
      ),
    );
  }
}
