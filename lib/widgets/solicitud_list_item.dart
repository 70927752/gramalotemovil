import 'package:flutter/material.dart';
import 'package:gramalote_movil/models/solicitud.dart';

// Clase simple para manejar el par de colores
class TipoColores {
  final Color principal;
  final Color fondo;
  TipoColores(this.principal, this.fondo);
}

class SolicitudListItem extends StatelessWidget {
  final Solicitud solicitud;
  final VoidCallback onTap;

  const SolicitudListItem({
    super.key,
    required this.solicitud,
    required this.onTap,
  });

  // --- NUEVOS HELPERS VISUALES ---

  // 1. Asigna un par de colores según el tipo de solicitud
  TipoColores _getColorsForTipo(String tipo) {
    if (tipo.contains('ALOJAMIENTO')) {
      return TipoColores(Colors.purple, Colors.purple.shade50);
    }
    if (tipo.contains('TRANSPORTE')) {
      return TipoColores(Colors.blue, Colors.blue.shade50);
    }
    if (tipo.contains('SNACKS')) {
      return TipoColores(Colors.green, Colors.green.shade50);
    }
    return TipoColores(Colors.grey, Colors.grey.shade100);
  }

  // 2. Formatea el texto del TIPO para que sea legible
  String _formatTipo(String tipo) {
    return tipo
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) => word[0].toUpperCase() + word.substring(1).toLowerCase())
        .join(' ');
  }

  // 3. Formatea el texto del ESTADO para que sea legible
  String _formatStatus(String status) {
    return status.replaceAll('_', ' ').toLowerCase().capitalize();
  }

  // 4. Mantiene la lógica de colores para el estado
  Color _getColorForStatus(String status) {
    switch (status) {
      case 'PENDIENTE':
      case 'PENDIENTE_ASIGNACION': // Añadimos el nuevo estado
        return Colors.orange;
      case 'APROBADO':
        return Colors.green;
      case 'EN_CURSO':
        return Colors.blue;
      case 'CANCELADO':
      case 'RECHAZADO':
        return Colors.red;
      case 'FINALIZADO':
        return Colors.grey.shade600;
      default:
        return Colors.black;
    }
  }

  IconData _getIconForTipo(String tipo) {
    if (tipo.contains('ALOJAMIENTO')) return Icons.hotel;
    if (tipo.contains('TRANSPORTE')) return Icons.directions_car;
    if (tipo.contains('SNACKS')) return Icons.fastfood;
    return Icons.receipt_long;
  }

  @override
  Widget build(BuildContext context) {
    final colores = _getColorsForTipo(solicitud.tipo);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      // Usamos el color de fondo claro para toda la tarjeta
      color: colores.fondo,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 16.0),
          child: Row(
            children: [
              // Icono con el color principal del tipo
              CircleAvatar(
                backgroundColor: colores.principal,
                foregroundColor: Colors.white,
                child: Icon(_getIconForTipo(solicitud.tipo)),
              ),
              const SizedBox(width: 16),
              // Contenido central
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatTipo(solicitud.tipo), // Usamos el texto formateado
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Creado: ${solicitud.fechaCreacion.split('T').first}',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // Badge de estado rediseñado
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _getColorForStatus(solicitud.status).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _formatStatus(solicitud.status), // Usamos el texto formateado
                  style: TextStyle(
                    color: _getColorForStatus(solicitud.status),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Pequeña extensión para capitalizar strings
extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}
