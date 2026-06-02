import 'package:flutter/material.dart';
import 'package:logistica_transporte/models/estado_operaciones.dart';
import 'package:logistica_transporte/models/vehiculo_turno.dart';
import 'package:logistica_transporte/providers/websocket_provider.dart';
import 'package:logistica_transporte/screens/TripDetailsScreen.dart'; // Asegúrate de importar esto
import 'package:logistica_transporte/screens/screens.dart';
import 'package:logistica_transporte/widgets/loading_indicator.dart';
import 'package:logistica_transporte/widgets/logo_widget.dart';
import 'package:provider/provider.dart';

class DriverStatusWidget extends StatelessWidget {
  final String token;
  const DriverStatusWidget({super.key, required this.token});

  String _findMyTurno(EstadoOperaciones? data, String? driverName) {
    if (data == null || driverName == null) {
      return "Conectando...";
    }

    final todosLosVehiculos = [
      ...data.turnosCamionetas,
      ...data.camionetasEnServicio,
      ...data.turnosBuses,
      ...data.busesEnServicio,
    ];

    try {
      final miVehiculo = todosLosVehiculos.firstWhere(
        (v) =>
            v.conductorEmail?.trim().toLowerCase() ==
            driverName.trim().toLowerCase(),
      );

      // --- CORRECCIÓN #4: ELIMINAR EL NÚMERO GIGANTE ---
      // Si el turno es null o es el número máximo de Java (2147483647),
      // mostramos un mensaje de espera amigable.
      if (miVehiculo.turno != null) {
        if (miVehiculo.turno! > 2000000) {
          return "Calculando...";
        }
        return "Turno #${miVehiculo.turno}";
      } else {
        // Si no tiene turno numérico pero está en la lista
        return "En lista de espera";
      }
    } catch (e) {
      return "Fuera de turno";
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            const LogoWidget(width: 180, height: 90),
            const SizedBox(height: 40),
            Consumer<WebSocketProvider>(
              builder: (context, wsProvider, child) {
                // 1. Si no hay conexión, mostrar carga
                if (!wsProvider.isConnected || wsProvider.estado == null) {
                  return _buildTurnoCard(
                    "Conectando...",
                    textTheme,
                    colorScheme,
                  );
                }

                final estadoActual = wsProvider.estado!;
                final driverName = wsProvider.driverName;

                // 2. Buscar si tengo un viaje activo (ASIGNADO o EN_CAMINO)
                final todosEnServicio = [
                  ...estadoActual.camionetasEnServicio,
                  ...estadoActual.busesEnServicio,
                ];

                VehiculoTurno? viajeActivo;
                try {
                  viajeActivo = todosEnServicio.firstWhere(
                    (v) =>
                        (v.estado == 'ASIGNADO' || v.estado == 'EN_CAMINO') &&
                        v.conductorEmail?.trim().toLowerCase() ==
                            driverName?.trim().toLowerCase(),
                  );
                } catch (e) {
                  viajeActivo = null;
                }

                // --- CORRECCIÓN #1 y #2: LÓGICA DE ESTADO EXCLUYENTE ---

                // CASO A: El conductor YA tiene un viaje activo.
                if (viajeActivo != null) {
                  return Column(
                    children: [
                      // Mostramos SOLO la tarjeta de viaje activo
                      _buildActiveTripCard(context, viajeActivo),
                      const SizedBox(height: 20),
                      const Text(
                        "Tienes un servicio en curso.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                      // IMPORTANTE: NO mostramos el botón de "Crear Nuevo Servicio" aquí.
                    ],
                  );
                }
                // CASO B: El conductor NO tiene viaje, está en el turnero o libre.
                else {
                  final turnoStatus = _findMyTurno(estadoActual, driverName);
                  return Column(
                    children: [
                      _buildTurnoCard(turnoStatus, textTheme, colorScheme),
                      const SizedBox(height: 40),
                      // Solo aquí permitimos crear uno nuevo
                      _buildCreateServiceCard(context),
                    ],
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTurnoCard(
    String turnoStatus,
    TextTheme textTheme,
    ColorScheme colorScheme,
  ) {
    Color cardColor = colorScheme.surface;
    Color contentColor = colorScheme.primary;
    IconData icon = Icons.queue;
    String title = "Posición en el Turnero";
    String subtitle = "Esperando asignación...";

    switch (turnoStatus) {
      case "Turno #1":
        cardColor = Colors.green.shade50;
        contentColor = Colors.green.shade800;
        icon = Icons.looks_one_rounded; // O Icons.flag_circle
        subtitle = "¡Estás de primero! Prepárate.";
        break;
      case "Turno #2":
        cardColor = Colors.orange.shade50;
        contentColor = Colors.orange.shade800;
        icon = Icons.looks_two_rounded;
        subtitle = "Te estás acercando.";
        break;
      case "Turno #3":
        cardColor = Colors.red.shade50;
        contentColor = Colors.red.shade800;
        icon = Icons.looks_3_rounded;
        subtitle = "Estás en la fila de espera.";
        break;
      case "Calculando...":
        cardColor = Colors.blue.shade50;
        contentColor = Colors.blue.shade800;
        icon = Icons.hourglass_top_rounded;
        subtitle = "Sincronizando posición...";
        break;
      case "Fuera de turno":
        cardColor = colorScheme.secondaryContainer.withOpacity(0.2);
        contentColor = colorScheme.onSecondaryContainer;
        icon = Icons.power_settings_new;
        title = "Fuera de Turno";
        subtitle = "Crea un servicio para ingresar.";
        break;
      case "Conectando...":
        title = "Conectando...";
        subtitle = "Estableciendo conexión segura.";
        break;
      default:
        // Para cualquier otro turno (#4 en adelante)
        if (turnoStatus.startsWith("Turno #")) {
          cardColor = Colors.orange.shade50;
          contentColor = Colors.orange.shade800;
          // ✅ CORRECCIÓN: Ícono genérico para no confundir con el número 2
          icon = Icons.format_list_numbered_rounded;
          subtitle = "En fila de espera.";
        }
        break;
    }

    return Card(
      elevation: 4,
      color: cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: contentColor),
            const SizedBox(height: 16),
            Text(
              title,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            if (turnoStatus == "Conectando...")
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: LoadingIndicator(),
              )
            else
              Text(
                turnoStatus,
                style: textTheme.displaySmall?.copyWith(
                  color: contentColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 32,
                ),
              ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: textTheme.bodyMedium?.copyWith(
                color: contentColor.withOpacity(0.8),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTripCard(BuildContext context, VehiculoTurno viaje) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 6,
      color: Colors.green.shade100, // Color distintivo para viaje activo
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.green.shade800, width: 2),
      ),
      child: InkWell(
        onTap: () {
          if (viaje.viajeId != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    TripDetailsScreen(token: token, viajeId: viaje.viajeId!),
              ),
            );
          }
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          child: Column(
            children: [
              // Animación o icono llamativo
              Icon(
                Icons.navigation_rounded,
                color: Colors.green.shade800,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                'VIAJE EN CURSO',
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade900,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'ID #${viaje.viajeId ?? '...'}',
                style: textTheme.titleLarge?.copyWith(
                  color: Colors.green.shade800,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.shade800,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  "VOLVER AL MAPA",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCreateServiceCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 4,
      color: const Color(0xFF2E7D32), // Verde corporativo
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CreateMultiStopServiceScreen(token: token),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_circle_outline, size: 32, color: Colors.white),
              const SizedBox(width: 16),
              Text(
                'Crear Nuevo Servicio',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
