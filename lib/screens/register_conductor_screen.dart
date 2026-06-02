// lib/screens/register_conductor_screen.dart
// ignore_for_file: unused_element

import 'package:flutter/material.dart';
import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/models/empresa.dart';
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/widgets/widgets.dart';
import 'package:intl/intl.dart';

class RegisterConductorScreen extends StatefulWidget {
  const RegisterConductorScreen({super.key, required String rol});

  @override
  State<RegisterConductorScreen> createState() =>
      _RegisterConductorScreenState();
}

class _RegisterConductorScreenState extends State<RegisterConductorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService();
  bool _isLoading = false;

  final _nombreCompletoController = TextEditingController();
  final _usuarioController = TextEditingController();
  final _emailController = TextEditingController();
  final _claveController = TextEditingController();
  final _cedulaController = TextEditingController();
  final _licenciaController = TextEditingController();
  final _vencimientoController = TextEditingController();

  int? _selectedEmpresaId;
  late Future<List<Empresa>> _empresasFuture;

  @override
  void initState() {
    super.initState();
    // Cargamos las empresas al iniciar
    _empresasFuture = _apiService.getEmpresas();
    _cedulaController.addListener(_autoFillLicencia);
  }

  @override
  void dispose() {
    // --- NUEVO: Se remueve el listener para evitar fugas de memoria ---
    _cedulaController.removeListener(_autoFillLicencia);

    // Se liberan todos los controladores
    _nombreCompletoController.dispose();
    _usuarioController.dispose();
    _emailController.dispose();
    _claveController.dispose();
    _cedulaController.dispose();
    _licenciaController.dispose();
    _vencimientoController.dispose();
    super.dispose();
  }

  void _autoFillLicencia() {
    _licenciaController.text = _cedulaController.text;
  }

  Future<void> _selectDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      // Creamos una fecha de "hoy" sin la hora para una comparación precisa
      final today = DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      );

      // Validamos que la fecha seleccionada no sea anterior a hoy
      if (picked.isBefore(today)) {
        if (mounted) {
          NotificationService.showError(
            context,
            message: 'La fecha de vencimiento no puede ser en el pasado.',
          );
        }
      } else {
        // Si la fecha es válida, la formateamos y la ponemos en el campo
        setState(() {
          _vencimientoController.text = DateFormat('yyyy-MM-dd').format(picked);
        });
      }
    }
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final payload = {
      'nombreCompleto': _nombreCompletoController.text,
      'usuario': _usuarioController.text,
      'email': _emailController.text,
      'clave': _claveController.text,
      'tipoUsuario': 'CONDUCTOR',
      'cedulaConductor': _cedulaController.text,
      'licenciaConductor': _licenciaController.text,
      'vencimientoLicencia': _vencimientoController.text,
      'empresaId': _selectedEmpresaId, // CAMBIO: Añadimos la empresa al payload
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
      appBar: AppBar(title: const Text('Registro de Conductor')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const LogoWidget(width: 150, height: 75),
              const SizedBox(height: 20),
              CustomTextField(
                icon: Icons.abc,
                controller: _nombreCompletoController,
                hintText: 'Nombre Completo',
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 15),
              CustomTextField(
                icon: Icons.abc,
                controller: _usuarioController,
                hintText: 'Nombre de Usuario',
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 15),
              CustomTextField(
                icon: Icons.abc,
                controller: _emailController,
                hintText: 'Email',
                keyboardType: TextInputType.emailAddress,
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 15),
              CustomTextField(
                icon: Icons.abc,
                controller: _claveController,
                hintText: 'Contraseña',
                isPassword: true,
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 15),
              // El campo Cédula ahora controla el campo Licencia
              CustomTextField(
                icon: Icons.abc,
                controller: _cedulaController,
                hintText: 'Cédula',
                keyboardType: TextInputType.number,
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 15),
              // Este campo se autollena
              CustomTextField(
                icon: Icons.abc,
                controller: _licenciaController,
                hintText: 'Nº de Licencia',
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 15),
              FutureBuilder<List<Empresa>>(
                future: _empresasFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LoadingIndicator();
                  }
                  if (snapshot.hasError || !snapshot.hasData) {
                    return const Text('No se pudieron cargar las empresas.');
                  }
                  final empresas = snapshot.data!;
                  return FormField<int>(
                    initialValue: _selectedEmpresaId,
                    validator: (value) => value == null
                        ? 'Por favor seleccione una empresa'
                        : null,
                    builder: (formFieldState) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CustomDropdown<int>(
                            value: _selectedEmpresaId,
                            hintText: '-- Seleccione su Empresa --',
                            items: empresas
                                .map(
                                  (empresa) => DropdownMenuItem(
                                    value: empresa.id,
                                    child: Text(empresa.nombre),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setState(() => _selectedEmpresaId = value);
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
              ), // El dropdown de empresa se mantiene igual
              const SizedBox(height: 15),
              // Este campo ahora tiene validación en tiempo real al seleccionar
              CustomTextField(
                icon: Icons.abc,
                controller: _vencimientoController,
                hintText: 'Vencimiento Licencia',
                readOnly: true,
                onTap: _selectDate,
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 25),
              _isLoading
                  ? const LoadingIndicator()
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
