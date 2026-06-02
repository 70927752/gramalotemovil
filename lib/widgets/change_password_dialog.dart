import 'package:flutter/material.dart';
import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/services/notification_service.dart';

class ChangePasswordDialog extends StatefulWidget {
  final String token;

  const ChangePasswordDialog({super.key, required this.token});

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _claveActualCtrl = TextEditingController();
  final _nuevaClaveCtrl = TextEditingController();
  final _confirmarClaveCtrl = TextEditingController();

  bool _isLoading = false;
  bool _obscureActual = true;
  bool _obscureNueva = true;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_nuevaClaveCtrl.text != _confirmarClaveCtrl.text) {
      NotificationService.showError(
        context,
        message: 'Las contraseñas nuevas no coinciden.',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await ApiService().cambiarPassword(
        widget.token,
        _claveActualCtrl.text,
        _nuevaClaveCtrl.text,
      );

      if (mounted) {
        Navigator.pop(context, true); // Retorna true si fue exitoso
      }
    } catch (e) {
      if (mounted) {
        NotificationService.showError(
          context,
          message: e.toString().replaceAll('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.lock_reset, color: Colors.blueGrey),
          SizedBox(width: 8),
          Text('Cambiar Contraseña', style: TextStyle(fontSize: 18)),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Por seguridad, ingresa tu clave actual y la nueva que deseas usar.',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 15),
              // Clave Actual
              TextFormField(
                controller: _claveActualCtrl,
                obscureText: _obscureActual,
                decoration: InputDecoration(
                  labelText: 'Contraseña Actual',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureActual ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () =>
                        setState(() => _obscureActual = !_obscureActual),
                  ),
                ),
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 15),
              // Clave Nueva
              TextFormField(
                controller: _nuevaClaveCtrl,
                obscureText: _obscureNueva,
                decoration: InputDecoration(
                  labelText: 'Nueva Contraseña',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.vpn_key),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureNueva ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () =>
                        setState(() => _obscureNueva = !_obscureNueva),
                  ),
                ),
                validator: (v) => v!.length < 6 ? 'Mínimo 6 caracteres' : null,
              ),
              const SizedBox(height: 15),
              // Confirmar Clave
              TextFormField(
                controller: _confirmarClaveCtrl,
                obscureText: _obscureNueva, // Usa el mismo toggle de la nueva
                decoration: const InputDecoration(
                  labelText: 'Confirmar Nueva Contraseña',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.check_circle_outline),
                ),
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF28a745),
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text('Guardar', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
