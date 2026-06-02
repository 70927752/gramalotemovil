import 'package:flutter/material.dart';
import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/models/viaje_conductor.dart';
import 'package:logistica_transporte/screens/TripDetailsScreen.dart'; // Verifica que este import sea correcto en tu proyecto
import 'package:logistica_transporte/widgets/loading_indicator.dart';
import 'package:intl/intl.dart';

class TripHistoryScreen extends StatefulWidget {
  final String token;
  const TripHistoryScreen({super.key, required this.token});

  @override
  State<TripHistoryScreen> createState() => _TripHistoryScreenState();
}

class _TripHistoryScreenState extends State<TripHistoryScreen> {
  late Future<List<ViajeConductor>> _historyFuture;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() {
    setState(() {
      _historyFuture = _apiService.getMisViajes(widget.token);
    });
  }

  Future<void> _refreshHistory() async {
    _loadHistory();
    await _historyFuture;
  }

  // Helper para construir el texto de la ruta completa
  String _construirTextoRuta(ViajeConductor viaje) {
    if (viaje.paradas.isNotEmpty) {
      // Une todos los puntos con una flecha: "Origen -> Parada 1 -> Destino"
      return viaje.paradas.join(' -> ');
    }
    // Fallback por si la lista viene vacía
    return '${viaje.puntoInicioReal ?? 'Inicio'} -> ${viaje.puntoFinReal ?? 'Fin'}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return FutureBuilder<List<ViajeConductor>>(
      future: _historyFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingIndicator();
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Error: ${snapshot.error}'),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _refreshHistory,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return RefreshIndicator(
            onRefresh: _refreshHistory,
            child: Stack(
              children: [
                ListView(),
                const Center(child: Text('No tienes viajes en tu historial.')),
              ],
            ),
          );
        }

        final viajes = snapshot.data!;
        // Ordenar por ID descendente (el más reciente primero)
        viajes.sort((a, b) => b.viajeId.compareTo(a.viajeId));

        final viajesFinalizados = viajes
            .where((viaje) => viaje.estado == 'FINALIZADO')
            .toList();

        if (viajesFinalizados.isEmpty) {
          return RefreshIndicator(
            onRefresh: _refreshHistory,
            child: Stack(
              children: [
                ListView(),
                const Center(child: Text('No tienes viajes finalizados.')),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _refreshHistory,
          child: ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: viajesFinalizados.length,
            itemBuilder: (context, index) {
              final viaje = viajesFinalizados[index];

              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 8.0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TripDetailsScreen(
                          token: widget.token,
                          viajeId: viaje.viajeId,
                        ),
                      ),
                    ).then((_) => _refreshHistory());
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Columna Izquierda: Icono y ID
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              color: Colors.green.shade600,
                              size: 36,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '#${viaje.viajeId}',
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.outline,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),

                        // Columna Derecha: Información
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. Conductor y Pasajeros
                              Row(
                                children: [
                                  Flexible(
                                    child: _buildInfoChip(
                                      icon: Icons.person_rounded,
                                      text: viaje.nombreConductor ?? 'N/A',
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _buildInfoChip(
                                    icon: Icons.groups_rounded,
                                    text:
                                        '${viaje.cantidadPasajeros ?? '?'} Pasaj.',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),

                              // 2. RUTA COMPLETA (Aquí mostramos todos los sitios)
                              _buildInfoRow(
                                icon: Icons.route_rounded,
                                label: _construirTextoRuta(viaje),
                                maxLines:
                                    3, // Permite hasta 3 líneas para rutas largas
                              ),
                              const SizedBox(height: 4),

                              // 3. Horas
                              Row(
                                children: [
                                  _buildInfoRow(
                                    icon: Icons.schedule_rounded,
                                    label:
                                        'Salida: ${viaje.horaInicioReal != null ? DateFormat('HH:mm').format(viaje.horaInicioReal!) : 'N/A'}',
                                  ),
                                  const SizedBox(width: 12),
                                  _buildInfoRow(
                                    icon: Icons.schedule_rounded,
                                    label:
                                        'Llegada: ${viaje.horaFinReal != null ? DateFormat('HH:mm').format(viaje.horaFinReal!) : 'N/A'}',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),

                              // 4. Fecha
                              _buildInfoRow(
                                icon: Icons.calendar_today_rounded,
                                label:
                                    'Fecha: ${viaje.horaInicioReal != null ? DateFormat('dd/MM/yyyy').format(viaje.horaInicioReal!) : 'N/A'}',
                              ),
                              const SizedBox(height: 6),

                              // 5. SOLUCIÓN OVERFLOW: Usamos WRAP para Duración y Vehículo
                              Wrap(
                                spacing: 12.0, // Espacio horizontal
                                runSpacing:
                                    4.0, // Espacio vertical si baja de línea
                                children: [
                                  _buildInfoRow(
                                    icon: Icons.timer_rounded,
                                    label:
                                        'Duración: ${viaje.duracionFormateada}',
                                  ),
                                  _buildInfoRow(
                                    icon: Icons.directions_car_rounded,
                                    label: 'Vehículo: ${viaje.placaVehiculo}',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Icono Flecha
                        Icon(
                          Icons.chevron_right,
                          color: colorScheme.primary,
                          size: 28,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  // Widget auxiliar mejorado
  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    int maxLines = 1,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2.0),
          child: Icon(icon, size: 14, color: Colors.grey.shade600),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            overflow: TextOverflow.ellipsis,
            maxLines: maxLines, // Clave para ver toda la ruta
          ),
        ),
      ],
    );
  }

  Widget _buildInfoChip({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.grey.shade700),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade800,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}
