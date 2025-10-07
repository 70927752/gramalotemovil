import 'package:flutter/material.dart';

import 'package:gramalote_movil/screens/screens.dart';
import 'package:gramalote_movil/widgets/custom_button.dart';
import 'package:gramalote_movil/widgets/widgets.dart';

class PassengerHomeScreen extends StatelessWidget {
  final String token;
  const PassengerHomeScreen({super.key, required this.token});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inicio Pasajero')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LogoWidget(),
              SizedBox(height: 80),
              CustomButton(
                text: 'Crear Nueva Solicitud',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CreateRequestScreen(token: token),
                    ),
                  );
                },
              ),
              const SizedBox(height: 40),
              CustomButton(
                text: 'Ver Mis Solicitudes',
                color: const Color(0xFF20c997),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MyRequestsScreen(token: token),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
