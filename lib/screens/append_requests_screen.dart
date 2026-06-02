import 'package:flutter/material.dart';
import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/models/solicitud.dart';
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/widgets/loading_indicator.dart';

class AppendRequestsScreen extends StatefulWidget {
  final String token;
  final int viajeId;

  const AppendRequestsScreen({
    super.key,
    required this.token,
    required this.viajeId,
  });

  @override
  State<AppendRequestsScreen> createState() => _AppendRequestsScreenState();
}

class _AppendRequestsScreenState extends State<AppendRequestsScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<Solicitud>> _requestsFuture;
  final Set<int> _selectedRequestIds = {};
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _requestsFuture = _apiService.getPendingRequests(widget.token);
  }

  Future<void> _handleConfirm() async {
    if (_selectedRequestIds.isEmpty) {
      NotificationService.showError(
        context,
        message: 'Debes seleccionar al menos una solicitud.',
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _apiService.reiniciarYAnexarViaje(
        widget.token,
        widget.viajeId,
        _selectedRequestIds.toList(),
      );
      if (mounted) {
        NotificationService.showSuccess(
          context,
          message: 'Viaje actualizado correctamente.',
        );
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
      appBar: AppBar(title: const Text('Anexar Nuevas Paradas')),
      body: FutureBuilder<List<Solicitud>>(
        future: _requestsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingIndicator();
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text('No hay solicitudes pendientes para añadir.'),
            );
          }

          final solicitudes = snapshot.data!;
          return Column(
            children: [
              ListView.builder(
                itemCount: solicitudes.length,
                itemBuilder: (context, index) {
                  final solicitud = solicitudes[index];
                  final isSelected = _selectedRequestIds.contains(solicitud.id);
                  return CheckboxListTile(
                    title: Text('Solicitud #${solicitud.id}'),
                    subtitle: Text(
                      'Solicitante: ${solicitud.nombreUsuarioSolicitante}',
                    ),
                    value: isSelected,
                    onChanged: (bool? value) {
                      setState(() {
                        if (value == true) {
                          _selectedRequestIds.add(solicitud.id);
                        } else {
                          _selectedRequestIds.remove(solicitud.id);
                        }
                      });
                    },
                  );
                },
              ),

              Padding(
                padding: const EdgeInsets.all(16.0),
                child: _isSaving
                    ? const LoadingIndicator()
                    : ElevatedButton(
                        onPressed: _handleConfirm,
                        child: const Text('Confirmar Anexión'),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
