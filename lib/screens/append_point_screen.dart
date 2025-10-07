import 'package:flutter/material.dart';
import 'package:gramalote_movil/api/api_service.dart';
import 'package:gramalote_movil/models/geocerca.dart';
import 'package:gramalote_movil/services/notification_service.dart';
import 'package:gramalote_movil/widgets/loading_indicator.dart';
import 'package:gramalote_movil/widgets/widgets.dart';

class AppendPointScreen extends StatefulWidget {
  final String token;
  final int viajeId;

  const AppendPointScreen({
    super.key,
    required this.token,
    required this.viajeId,
  });

  @override
  State<AppendPointScreen> createState() => _AppendPointScreenState();
}

class _AppendPointScreenState extends State<AppendPointScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<Geocerca>> _geocercasFuture;
  int? _selectedGeocercaId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Reutilizamos la función que ya obtiene todas las geocercas
    _geocercasFuture = _apiService.getGeocercas(widget.token);
  }

  Future<void> _handleConfirm() async {
    if (_selectedGeocercaId == null) {
      NotificationService.showError(
        context,
        message: 'Debes seleccionar un nuevo punto de llegada.',
      );
      return;
    }
    setState(() => _isSaving = true);
    try {
      await _apiService.reabrirYAnexarPunto(
        widget.token,
        widget.viajeId,
        _selectedGeocercaId!,
      );
      if (mounted) {
        NotificationService.showSuccess(
          context,
          message: 'Viaje actualizado correctamente.',
        );
        // Devolvemos 'true' para indicar que la operación fue exitosa
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        NotificationService.showError(context, message: e.toString());
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Anexar Nuevo Punto')),
      body: FutureBuilder<List<Geocerca>>(
        future: _geocercasFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingIndicator();
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text('No se encontraron puntos para añadir.'),
            );
          }

          final geocercas = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 50),
                LogoWidget(),
                SizedBox(height: 100),
                DropdownButtonFormField<int>(
                  value: _selectedGeocercaId,
                  hint: const Text('Seleccione el nuevo destino...'),
                  items: geocercas.map((geocerca) {
                    return DropdownMenuItem<int>(
                      value: geocerca.id,
                      child: Text(geocerca.nombre ?? 'Sin nombre'),
                    );
                  }).toList(),
                  onChanged: (int? newValue) {
                    setState(() {
                      _selectedGeocercaId = newValue;
                    });
                  },
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Nuevo Punto de Llegada',
                  ),
                ),
                const SizedBox(height: 80),
                _isSaving
                    ? const LoadingIndicator()
                    : ElevatedButton(
                        onPressed: _handleConfirm,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                        ),
                        child: const Text('Confirmar y Reiniciar Viaje'),
                      ),
              ],
            ),
          );
        },
      ),
    );
  }
}
