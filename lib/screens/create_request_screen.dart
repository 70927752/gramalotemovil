import 'package:flutter/material.dart';
import 'package:logistica_transporte/screens/screens.dart';
import 'package:logistica_transporte/services/notification_service.dart';

import 'package:logistica_transporte/widgets/widgets.dart';

class CreateRequestScreen extends StatefulWidget {
  final String token;
  final bool isOccasional;

  const CreateRequestScreen({
    super.key,
    required this.token,
    required this.isOccasional,
  });

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  final Set<String> _selectedServices = {};

  @override
  void initState() {
    super.initState();
    // Si es FIJO, pre-seleccionamos transporte porque es lo único que hay
    if (!widget.isOccasional) {
      _selectedServices.add('Transporte');
    }
  }

  void _toggleService(String serviceName) {
    setState(() {
      if (serviceName == 'Snacks' &&
          !_selectedServices.contains('Alojamiento')) {
        NotificationService.showSuccess(
          context,
          message: 'Los snacks solo pueden solicitarse con alojamiento.',
        );

        return;
      }

      if (_selectedServices.contains(serviceName)) {
        _selectedServices.remove(serviceName);
        if (serviceName == 'Alojamiento') {
          _selectedServices.remove('Snacks');
        }
      } else {
        _selectedServices.add(serviceName);
      }
    });
  }

  void _navigateToNextStep() {
    // Si se seleccionó Transporte O Alojamiento, navegamos.
    if (_selectedServices.contains('Transporte') ||
        _selectedServices.contains('Alojamiento')) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => RequestDetailsScreen(
            token: widget.token,
            selectedServices: _selectedServices,
            isOccasional: widget.isOccasional,
          ),
        ),
      );
    } else {
      // Si solo se seleccionó Snacks (lo cual no debería pasar por la lógica de _toggleService)
      // O si se seleccionan otros servicios en el futuro.
      NotificationService.showSuccess(
        context,
        message: 'Esta combinación de servicios aún no está implementada.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isNextButtonEnabled = _selectedServices.isNotEmpty;
    final bool isFijo = !widget.isOccasional;

    return Scaffold(
      appBar: AppBar(
        title: Text(isFijo ? 'Solicitud Viaje Fijo' : 'Solicitud Ocasional'),
        backgroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          children: [
            const Text(
              'Servicios Requeridos',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            // --- TRANSPORTE ---
            // En viaje fijo, el transporte es obligatorio y no se puede desmarcar
            // O simplemente lo mostramos como seleccionado y deshabilitado para edición
            ServiceSelectionCard(
              icon: Icons.directions_car,
              title: 'Transporte',
              isSelected: _selectedServices.contains('Transporte'),
              // Si es fijo, no dejamos que lo desmarque (onTap null o lógica interna)
              onTap: isFijo ? () {} : () => _toggleService('Transporte'),
            ),

            // --- ALOJAMIENTO Y SNACKS (Solo si es OCASIONAL) ---
            if (widget.isOccasional) ...[
              const SizedBox(height: 15),
              ServiceSelectionCard(
                icon: Icons.hotel,
                title: 'Alojamiento',
                isSelected: _selectedServices.contains('Alojamiento'),
                onTap: () => _toggleService('Alojamiento'),
              ),
              const SizedBox(height: 15),
              ServiceSelectionCard(
                icon: Icons.fastfood,
                title: 'Snacks',
                isSelected: _selectedServices.contains('Snacks'),
                onTap: () => _toggleService('Snacks'),
              ),
            ],

            if (isFijo)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: Text(
                  "Los viajes fijos son exclusivamente de transporte.",
                  style: TextStyle(
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 40),
        child: CustomButton(
          text: 'Siguiente',
          onPressed: isNextButtonEnabled ? _navigateToNextStep : () {},
          color: isNextButtonEnabled ? const Color(0xFF28a745) : Colors.grey,
        ),
      ),
    );
  }
}
