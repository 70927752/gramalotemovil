import 'package:flutter/material.dart';

// 1. Añadimos <T> para hacer la clase genérica
class CustomDropdown<T> extends StatelessWidget {
  final String hintText;
  // 2. El valor ahora es de tipo T
  final T? value;
  // 3. La lista de items ahora es de tipo T
  final List<DropdownMenuItem<T>> items;
  // 4. La función onChanged ahora devuelve un valor de tipo T
  final void Function(T?) onChanged;

  const CustomDropdown({
    super.key,
    required this.hintText,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    // 5. Usamos T en el DropdownButtonFormField
    return DropdownButtonFormField<T>(
      value: value,
      items: items,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFDDDDDD)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFDDDDDD)),
        ),
      ),
      isExpanded: true, // Asegura que el texto largo no se corte
    );
  }
}
