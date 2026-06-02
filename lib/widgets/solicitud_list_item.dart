import 'package:flutter/material.dart';
import 'package:logistica_transporte/models/solicitud.dart';

class TipoColores {
  final Color principal;
  final Color fondo;
  TipoColores(this.principal, this.fondo);
}

class SolicitudListItem extends StatelessWidget {
  final Solicitud solicitud;
  final VoidCallback onTap;

  // NUEVOS CALLBACKS PARA ESCUCHAR LAS ACCIONES
  final VoidCallback? onEdit;
  final VoidCallback? onCancel;

  const SolicitudListItem({
    super.key,
    required this.solicitud,
    required this.onTap,
    this.onEdit,
    this.onCancel,
  });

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

  String _formatTipo(String tipo) {
    return tipo
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) => word[0].toUpperCase() + word.substring(1).toLowerCase())
        .join(' ');
  }

  String _formatStatus(String status) {
    return status.replaceAll('_', ' ').toLowerCase().capitalize();
  }

  Color _getColorForStatus(String status) {
    switch (status) {
      case 'PENDIENTE':
      case 'PENDIENTE_ASIGNACION':
        return Colors.orange;
      case 'APROBADO':
      case 'ASIGNADO': // Añadido para que coincida con tu backend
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

    // REGLA DE NEGOCIO: ¿Se puede editar/cancelar?
    final bool canEditOrCancel = solicitud.status.contains('PENDIENTE');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      color: colores.fondo,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 16.0),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: colores.principal,
                foregroundColor: Colors.white,
                child: Icon(_getIconForTipo(solicitud.tipo)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatTipo(solicitud.tipo),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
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
              const SizedBox(width: 8),

              // Columna derecha con el Estado y el botón de opciones (si aplica)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getColorForStatus(
                        solicitud.status,
                      ).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      _formatStatus(solicitud.status),
                      style: TextStyle(
                        color: _getColorForStatus(solicitud.status),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),

                  // EL BOTÓN DE LOS 3 PUNTITOS (Aparece solo si está pendiente)
                  if (canEditOrCancel) ...[
                    const SizedBox(width: 4),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.grey),
                      onSelected: (value) {
                        if (value == 'editar' && onEdit != null) {
                          onEdit!();
                        } else if (value == 'cancelar' && onCancel != null) {
                          onCancel!();
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'editar',
                          child: Row(
                            children: [
                              Icon(Icons.edit, color: Colors.blue, size: 20),
                              SizedBox(width: 8),
                              Text('Editar'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'cancelar',
                          child: Row(
                            children: [
                              Icon(Icons.cancel, color: Colors.red, size: 20),
                              SizedBox(width: 8),
                              Text('Cancelar'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

extension StringExtension on String {
  String capitalize() {
    return isEmpty ? this : "${this[0].toUpperCase()}${substring(1)}";
  }
}
