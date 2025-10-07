// ignore_for_file: public_member_api_docs, sort_constructors_first
// Archivo: widgets/driver_status_widget.dart

import 'package:flutter/material.dart';

import 'package:gramalote_movil/api/api_service.dart';
import 'package:gramalote_movil/models/viaje_conductor.dart';
import 'package:gramalote_movil/screens/screens.dart';
import 'package:gramalote_movil/widgets/loading_indicator.dart';

class DriverStatusWidget extends StatefulWidget {
  final String token;
  final String turnoStatus;
  const DriverStatusWidget({
    super.key,
    required this.token,
    required this.turnoStatus,
  });

  @override
  State<DriverStatusWidget> createState() => _DriverStatusWidgetState();
}

class _DriverStatusWidgetState extends State<DriverStatusWidget> {
  final ApiService _apiService = ApiService();
  late Future<List<ViajeConductor>> _viajesFuture;

  @override
  void initState() {
    super.initState();
    _viajesFuture = _apiService.getMisViajes(widget.token);
  }

  // Widget para la tarjeta de turno (cuando no hay viaje)
  Widget _buildTurnoCard() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.queue, size: 40, color: Colors.blue),
            const SizedBox(height: 16),
            const Text(
              'Posición en el Turnero',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            // Usamos la variable que nos llega desde la pantalla padre
            Text(
              widget.turnoStatus,
              style: const TextStyle(fontSize: 18, color: Colors.deepPurple),
            ),
          ],
        ),
      ),
    );
  }

  // Widget para la tarjeta de viaje activo
  Widget _buildActiveTripCard(ViajeConductor viaje) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                TripDetailsScreen(token: widget.token, viajeId: viaje.viajeId),
          ),
        ).then((_) {
          // Recargar los datos cuando se vuelve de la pantalla de detalles
          setState(() {
            _viajesFuture = _apiService.getMisViajes(widget.token);
          });
        });
      },
      child: Card(
        margin: const EdgeInsets.all(16),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Viaje Asignado #${viaje.viajeId}',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const Divider(height: 20),
              Text(
                'Vehículo: ${viaje.placaVehiculo}',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Estado: ${viaje.estado}',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 20),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Toca para ver detalles',
                    style: TextStyle(color: Colors.blue),
                  ),
                  Icon(Icons.touch_app, color: Colors.blue),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ViajeConductor>>(
      future: _viajesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingIndicator();
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final viajes = snapshot.data ?? [];

        // ignore: unused_local_variable
        for (var viaje in viajes) {}

        final viajeActivo = viajes.firstWhere(
          (v) => v.estado == 'ASIGNADO' || v.estado == 'EN_CAMINO',
          orElse: () =>
              ViajeConductor(viajeId: -1, estado: '', placaVehiculo: ''),
        );

        return Center(
          child: viajeActivo.viajeId == -1
              ? _buildTurnoCard() // Si no hay viaje activo, muestra el turno
              : _buildActiveTripCard(
                  viajeActivo,
                ), // Si hay viaje, muestra la tarjeta del viaje
        );
      },
    );
  }
}
