import 'package:flutter/material.dart';
import 'package:gramalote_movil/screens/screens.dart';
import 'package:gramalote_movil/services/notification_service.dart';

import 'package:gramalote_movil/widgets/widgets.dart';

class CreateRequestScreen extends StatefulWidget {
  final String token;
  const CreateRequestScreen({super.key, required this.token});

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  final Set<String> _selectedServices = {};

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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Crear Nueva Solicitud (Paso 1)'),
        backgroundColor: Colors.white,
      ),
      // El contenido principal va en el 'body'
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          //crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Servicios Requeridos',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ServiceSelectionCard(
              icon: Icons.directions_car,
              title: 'Transporte',
              isSelected: _selectedServices.contains('Transporte'),
              onTap: () => _toggleService('Transporte'),
            ),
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
