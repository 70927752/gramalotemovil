// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter/material.dart';

import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/models/area.dart';
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/widgets/widgets.dart';

class RegisterPasajeroScreen extends StatefulWidget {
  const RegisterPasajeroScreen({super.key, required String rol});

  @override
  State<RegisterPasajeroScreen> createState() => _RegisterPasajeroScreenState();
}

class _RegisterPasajeroScreenState extends State<RegisterPasajeroScreen> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService();

  final _nombreController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  int? _selectedAreaId;

  late Future<List<Area>> _areasFuture;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _areasFuture = _apiService.getAreas();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final payload = {
      'nombreCompleto': _nombreController.text,
      'email': _emailController.text,
      'clave': _passwordController.text,
      'tipoUsuario': 'USUARIO',
      'areaId': _selectedAreaId,
    };

    try {
      await _apiService.register(payload);
      if (mounted) {
        NotificationService.showSuccess(
          context,
          message: '¡Registro exitoso! Pendiente de aprobación.',
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        NotificationService.showError(context, message: e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registro de Pasajero')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // REFACTOR: Usando el LogoWidget
              const LogoWidget(width: 150, height: 75),
              const SizedBox(height: 20),
              // REFACTOR: Usando CustomTextField
              CustomTextField(
                icon: Icons.abc,
                controller: _nombreController,
                hintText: 'Nombre Completo',
                validator: (val) => val!.isEmpty ? 'Campo requerido' : null,
                keyboardType: TextInputType.name,
              ),
              const SizedBox(height: 15),
              CustomTextField(
                icon: Icons.abc,
                controller: _emailController,
                hintText: 'Email',
                keyboardType: TextInputType.emailAddress,
                validator: (val) => val!.isEmpty ? 'Campo requerido' : null,
              ),
              const SizedBox(height: 15),
              CustomTextField(
                icon: Icons.abc,
                controller: _passwordController,
                hintText: 'Contraseña (mín. 8 caracteres)',
                isPassword: true,
                validator: (val) =>
                    val!.length < 8 ? 'Mínimo 8 caracteres' : null,
                keyboardType: TextInputType.visiblePassword,
              ),
              const SizedBox(height: 15),
              FutureBuilder<List<Area>>(
                future: _areasFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    // REFACTOR: Usando el LoadingIndicator personalizado
                    return const LoadingIndicator();
                  }
                  if (snapshot.hasError || !snapshot.hasData) {
                    return const Text('No se pudieron cargar las áreas.');
                  }
                  final areas = snapshot.data!;
                  // REFACTOR: Usando el CustomDropdown dentro de un FormField para validación
                  return FormField<int>(
                    initialValue: _selectedAreaId,
                    validator: (value) =>
                        value == null ? 'Por favor seleccione un área' : null,
                    builder: (formFieldState) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CustomDropdown<int>(
                            value: _selectedAreaId,
                            hintText: '-- Seleccione su Área --',
                            items: areas
                                .map(
                                  (area) => DropdownMenuItem(
                                    value: area.id,
                                    child: Text(area.nombreArea),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setState(() => _selectedAreaId = value);
                              formFieldState.didChange(value);
                            },
                          ),
                          if (formFieldState.hasError)
                            Padding(
                              padding: const EdgeInsets.only(left: 12, top: 5),
                              child: Text(
                                formFieldState.errorText!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 25),
              _isLoading
                  // REFACTOR: Usando el LoadingIndicator personalizado
                  ? const LoadingIndicator()
                  // REFACTOR: Usando CustomButton
                  : CustomButton(
                      text: 'Crear Cuenta',
                      onPressed: _handleRegister,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
