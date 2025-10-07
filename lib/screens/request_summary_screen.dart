import 'package:flutter/material.dart';
import 'package:gramalote_movil/models/solicitud.dart';

class RequestSummaryScreen extends StatelessWidget {
  final Solicitud solicitud;

  const RequestSummaryScreen({super.key, required this.solicitud});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Detalle de la Solicitud #${solicitud.id}')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'ID de Solicitud: ${solicitud.id}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const Divider(height: 20),
                Text('Tipo: ${solicitud.tipo}'),
                const SizedBox(height: 8),
                Text('Estado: ${solicitud.status}'),
                const SizedBox(height: 8),
                Text(
                  'Fecha de Creación: ${solicitud.fechaCreacion.split('T').first}',
                ),
                const SizedBox(height: 8),
                Text('Observaciones: ${solicitud.observaciones ?? 'Ninguna'}'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
