import 'package:flutter/material.dart';
import 'package:gramalote_movil/api/api_service.dart';
import 'package:gramalote_movil/models/solicitud.dart';
import 'package:gramalote_movil/screens/request_summary_screen.dart'; // <-- 1. Importar la nueva pantalla
import 'package:gramalote_movil/widgets/loading_indicator.dart';
import 'package:gramalote_movil/widgets/solicitud_list_item.dart'; // <-- 2. Importar el nuevo widget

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
    _solicitudesFuture = _apiService.getMisSolicitudes(widget.token);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis Solicitudes')),
      body: FutureBuilder<List<Solicitud>>(
        future: _solicitudesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingIndicator();
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No tienes solicitudes.'));
          }

          final solicitudes = snapshot.data!;

          return ListView.builder(
            itemCount: solicitudes.length,
            itemBuilder: (context, index) {
              final solicitud = solicitudes[index];
              // --- 3. REEMPLAZO DEL WIDGET ---
              // Se reemplaza el antiguo Card y ListTile por nuestro nuevo widget.
              return SolicitudListItem(
                solicitud: solicitud,
                onTap: () {
                  // --- 4. LÓGICA DE NAVEGACIÓN ---
                  // Al hacer tap, navegamos a la pantalla de resumen.
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          RequestSummaryScreen(solicitud: solicitud),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
