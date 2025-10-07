// Archivo: screens/trip_history_screen.dart

import 'package:flutter/material.dart';
import 'package:gramalote_movil/api/api_service.dart';
import 'package:gramalote_movil/models/viaje_conductor.dart';
import 'package:gramalote_movil/screens/TripDetailsScreen.dart';

import 'package:gramalote_movil/widgets/loading_indicator.dart';

class TripHistoryScreen extends StatefulWidget {
  final String token;
  const TripHistoryScreen({super.key, required this.token});

  @override
  State<TripHistoryScreen> createState() => _TripHistoryScreenState();
}

class _TripHistoryScreenState extends State<TripHistoryScreen> {
  late Future<List<ViajeConductor>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _historyFuture = ApiService().getMisViajes(widget.token);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ViajeConductor>>(
      future: _historyFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingIndicator();
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No tienes viajes en tu historial.'));
        }

        final viajesFinalizados = snapshot.data!
            .where((viaje) => viaje.estado == 'FINALIZADO')
            .toList();

        if (viajesFinalizados.isEmpty) {
          return const Center(child: Text('No tienes viajes finalizados.'));
        }

        return ListView.builder(
          itemCount: viajesFinalizados.length,
          itemBuilder: (context, index) {
            final viaje = viajesFinalizados[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: ListTile(
                leading: const Icon(Icons.check_circle, color: Colors.green),
                title: Text('Viaje #${viaje.viajeId}'),
                subtitle: Text('Vehículo: ${viaje.placaVehiculo}'),
                trailing: const Icon(
                  Icons.chevron_right,
                ), // Icono para indicar que es clickeable
                onTap: () {
                  // --- LÓGICA DE NAVEGACIÓN AÑADIDA ---
                  // Al tocar, navegamos a la pantalla de detalles pasándole el ID del viaje.
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => TripDetailsScreen(
                        token: widget.token,
                        viajeId: viaje.viajeId,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
