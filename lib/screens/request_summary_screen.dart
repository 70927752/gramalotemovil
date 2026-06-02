import 'package:flutter/material.dart';
import 'package:logistica_transporte/models/solicitud.dart';
import 'package:intl/intl.dart';

class RequestSummaryScreen extends StatelessWidget {
  final Solicitud solicitud;

  const RequestSummaryScreen({super.key, required this.solicitud});

  // Helper para formatear fechas bonitas
  String _formatDate(String? dateStr) {
    if (dateStr == null) return 'N/A';
    try {
      // Intenta parsear y formatear a dd/MM/yyyy
      final date = DateTime.parse(dateStr);
      return DateFormat('dd/MM/yyyy').format(date);
    } catch (e) {
      return dateStr; // Si falla, devuelve el string original
    }
  }

  @override
  Widget build(BuildContext context) {
    // Normalizamos el tipo a mayúsculas para comparar fácil
    final tipo = solicitud.tipo.toUpperCase();

    return Scaffold(
      appBar: AppBar(title: Text('Solicitud #${solicitud.id}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // 1. Cabecera con Estado
            _buildHeaderStatus(),
            const SizedBox(height: 20),

            // 2. Tarjetas Dinámicas (Se apilan si la solicitud es mixta)
            if (tipo.contains('TRANSPORTE')) ...[
              _buildTransportCard(),
              const SizedBox(height: 15),
            ],

            if (tipo.contains('HOSPEDAJE') || tipo.contains('ALOJAMIENTO')) ...[
              _buildLodgingCard(),
              const SizedBox(height: 15),
            ],

            if (tipo.contains('SNACK') || tipo.contains('ALIMENTACION')) ...[
              _buildSnackCard(),
              const SizedBox(height: 15),
            ],

            // 3. Información Común (Observaciones, Fechas creación)
            _buildCommonDetails(),
          ],
        ),
      ),
    );
  }

  // --- WIDGETS DE TARJETAS ---

  Widget _buildTransportCard() {
    String origen =
        solicitud.direccionRecogidaManual ??
        solicitud.puntoRecogida?.nombre ??
        'N/A';
    String destino =
        solicitud.direccionLlegadaManual ??
        solicitud.puntoLlegada?.nombre ??
        'N/A';

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.directions_car, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  "Detalles de Transporte",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const Divider(),
            _buildRowIcon(Icons.trip_origin, "Origen", origen, Colors.green),
            const SizedBox(height: 10),
            _buildRowIcon(Icons.location_on, "Destino", destino, Colors.red),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: _buildInfoItem(
                    "Fecha Viaje",
                    _formatDate(solicitud.fechaViaje),
                  ),
                ),
                Expanded(
                  child: _buildInfoItem(
                    "Hora Salida",
                    solicitud.horaViaje ?? 'N/A',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildInfoItem("Total Pasajeros", "${solicitud.pasajeros ?? 1}"),

            // --- NUEVO: LISTA DE NOMBRES DE ACOMPAÑANTES ---
            if (solicitud.nombresPasajeros != null &&
                solicitud.nombresPasajeros!.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                "Acompañantes:",
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 4),
              Text(
                '• ${solicitud.nombresPasajeros!.join('\n• ')}',
                style: const TextStyle(
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                  color: Colors.black87,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLodgingCard() {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.hotel, color: Colors.indigo),
                SizedBox(width: 8),
                Text(
                  "Detalles de Alojamiento",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const Divider(),

            // --- NUEVOS DATOS DEL HOTEL ---
            if (solicitud.nombreHotel != null &&
                solicitud.nombreHotel!.isNotEmpty) ...[
              Row(
                children: [
                  const Icon(Icons.business, size: 18, color: Colors.blueGrey),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      solicitud.nombreHotel!,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.indigo,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],

            if (solicitud.ubicacionHotel != null &&
                solicitud.ubicacionHotel!.isNotEmpty) ...[
              _buildInfoItem("Ubicación", solicitud.ubicacionHotel!),
              const SizedBox(height: 8),
            ],

            if ((solicitud.numeroHabitacion != null &&
                    solicitud.numeroHabitacion!.isNotEmpty) ||
                (solicitud.codigoReserva != null &&
                    solicitud.codigoReserva!.isNotEmpty)) ...[
              Row(
                children: [
                  if (solicitud.numeroHabitacion != null &&
                      solicitud.numeroHabitacion!.isNotEmpty)
                    Expanded(
                      child: _buildInfoItem(
                        "Habitación",
                        solicitud.numeroHabitacion!,
                      ),
                    ),
                  if (solicitud.codigoReserva != null &&
                      solicitud.codigoReserva!.isNotEmpty)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Reserva/PNR",
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          Text(
                            solicitud.codigoReserva!,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(),
            ],

            // --- FECHAS (Las que ya tenías) ---
            Row(
              children: [
                Expanded(
                  child: _buildInfoItem(
                    "Fecha Ingreso",
                    _formatDate(solicitud.fechaIngresoHotel),
                  ),
                ),
                Expanded(
                  child: _buildInfoItem(
                    "Fecha Salida",
                    _formatDate(solicitud.fechaSalidaHotel),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildInfoItem(
              "Total Noches",
              "${solicitud.nochesAlojamiento ?? 0}",
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSnackCard() {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.fastfood, color: Colors.orange),
                SizedBox(width: 8),
                Text(
                  "Detalles de Alimentación",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const Divider(),

            // Lista de productos
            if (solicitud.detalleSnacks != null &&
                solicitud.detalleSnacks!.isNotEmpty)
              ...solicitud.detalleSnacks!.entries
                  .map(
                    (entry) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "• ${entry.key}",
                            style: const TextStyle(fontSize: 14),
                          ),
                          Text(
                            "x${entry.value}",
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList()
            else
              const Text(
                "No hay detalle de productos disponible.",
                style: TextStyle(
                  fontStyle: FontStyle.italic,
                  color: Colors.grey,
                ),
              ),

            const Divider(),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                "Total Items: ${solicitud.cantidadSnacks ?? 0}",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderStatus() {
    Color color = Colors.blue;
    if (solicitud.status.contains('PENDIENTE')) color = Colors.orange;
    if (solicitud.status.contains('ASIGNADA') ||
        solicitud.status.contains('APROBADA'))
      color = Colors.green;
    if (solicitud.status.contains('CANCELADA') ||
        solicitud.status.contains('RECHAZADA'))
      color = Colors.red;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            "Solicitud #${solicitud.id}",
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
          Text(
            solicitud.status,
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildCommonDetails() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.grey),
                SizedBox(width: 8),
                Text(
                  "Información General",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(),
            _buildInfoItem(
              "Fecha de Solicitud",
              _formatDate(solicitud.fechaCreacion),
            ),
            const SizedBox(height: 10),
            const Text(
              "Observaciones:",
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            Text(
              solicitud.observaciones ?? 'Ninguna',
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRowIcon(IconData icon, String label, String value, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
        ),
      ],
    );
  }
}
