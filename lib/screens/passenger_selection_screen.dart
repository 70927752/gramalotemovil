// ignore_for_file: prefer_final_fields

import 'package:flutter/material.dart';
import 'package:logistica_transporte/models/area.dart';
import 'package:logistica_transporte/models/usuario.dart';
import 'package:logistica_transporte/services/notification_service.dart';

class PassengerSelectionScreen extends StatefulWidget {
  final List<Usuario> allPassengers;
  final List<Usuario> initialSelection;
  final int initialGenericCount;
  final int maxCapacity;
  final List<Area> availableAreas;
  final bool isOccasional;

  const PassengerSelectionScreen({
    super.key,
    required this.allPassengers,
    required this.initialSelection,
    required this.initialGenericCount,
    required this.maxCapacity,
    required this.availableAreas,
    required this.isOccasional,
  });

  @override
  State<PassengerSelectionScreen> createState() =>
      _PassengerSelectionScreenState();
}

class _PassengerSelectionScreenState extends State<PassengerSelectionScreen> {
  late List<Usuario> _selectedPassengers;
  late int _genericPassengerCount;

  List<Area> _selectedAreasForGenerics = [];

  String _searchQuery = '';
  int get _totalSelected => _selectedPassengers.length + _genericPassengerCount;

  @override
  void initState() {
    super.initState();
    _selectedPassengers = List.from(widget.initialSelection);
    _genericPassengerCount = widget.initialGenericCount;
  }

  void _onAreaSelected(bool selected, Area area) {
    setState(() {
      if (selected) {
        // Solo permite seleccionar si aún no hemos alcanzado el límite de pasajeros genéricos
        if (_selectedAreasForGenerics.length < _genericPassengerCount) {
          _selectedAreasForGenerics.add(area);
        } else {
          // Opcional: Mostrar notificación si intenta seleccionar más áreas que genéricos
          NotificationService.showError(
            context,
            message:
                'Solo puedes asignar ${_genericPassengerCount} área(s) (una por pasajero genérico).',
          );
        }
      } else {
        _selectedAreasForGenerics.removeWhere((a) => a.id == area.id);
      }
    });
  }

  // Función para filtrar y agrupar los pasajeros
  Map<String, List<Usuario>> _getFilteredAndGroupedPassengers() {
    final filtered = widget.allPassengers.where((p) {
      final name = p.nombreCompleto?.toLowerCase() ?? '';
      final query = _searchQuery.toLowerCase();
      return name.contains(query);
    }).toList();

    final grouped = <String, List<Usuario>>{};
    for (var passenger in filtered) {
      final area = passenger.areaNombre ?? 'Sin Área';
      if (grouped[area] == null) {
        grouped[area] = [];
      }
      grouped[area]!.add(passenger);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final groupedPassengers = _getFilteredAndGroupedPassengers();
    final areaKeys = groupedPassengers.keys.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Seleccionar Pasajeros (${_totalSelected}/${widget.maxCapacity})',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            // La lógica para devolver los datos ya incluye areaIds
            onPressed: () => Navigator.of(context).pop({
              'registered': _selectedPassengers,
              'generic': _genericPassengerCount,
              'areaIds': _selectedAreasForGenerics
                  .map((area) => area.id)
                  .toList(),
            }),
          ),
        ],
      ),
      body: Column(
        children: [
          // =========================================================
          // SECCIÓN 1: SOLO PARA VIAJES FIJOS (PASAJEROS GENÉRICOS)
          // =========================================================
          if (!widget.isOccasional) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pasajeros sin Registrar',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline_rounded),
                        color: Colors.red,
                        onPressed: _genericPassengerCount > 0
                            ? () => setState(() {
                                _genericPassengerCount--;
                                if (_selectedAreasForGenerics.length >
                                    _genericPassengerCount) {
                                  _selectedAreasForGenerics.removeLast();
                                }
                              })
                            : null,
                      ),
                      Text(
                        '$_genericPassengerCount',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle),
                        onPressed: _totalSelected < widget.maxCapacity
                            ? () => setState(() => _genericPassengerCount++)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (_genericPassengerCount > 0)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selecciona Área(s) para Pasajeros Genéricos (${_selectedAreasForGenerics.length}/$_genericPassengerCount):',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 4.0,
                      children: widget.availableAreas.map((area) {
                        final isSelected = _selectedAreasForGenerics.any(
                          (a) => a.id == area.id,
                        );
                        return ChoiceChip(
                          label: Text(area.nombreArea),
                          selected: isSelected,
                          onSelected: (selected) {
                            _onAreaSelected(selected, area);
                          },
                          selectedColor: Theme.of(
                            context,
                          ).primaryColor.withOpacity(0.8),
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                          ),
                          backgroundColor: Colors.grey.shade200,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        );
                      }).toList(),
                    ),
                    const Divider(height: 20),
                  ],
                ),
              ),
          ], // <-- Fin del if (!widget.isOccasional)
          // =========================================================
          // SECCIÓN 2: SOLO PARA VIAJES OCASIONALES (NOMINALES)
          // =========================================================
          if (widget.isOccasional) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: TextField(
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Buscar pasajero registrado...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
              ),
            ),
            if (_selectedPassengers.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  children: _selectedPassengers
                      .map(
                        (p) => Chip(
                          label: Text(p.nombreCompleto ?? ''),
                          onDeleted: () {
                            setState(() {
                              _selectedPassengers.removeWhere(
                                (sp) => sp.id == p.id,
                              );
                            });
                          },
                        ),
                      )
                      .toList(),
                ),
              ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: areaKeys.length,
                itemBuilder: (context, index) {
                  final area = areaKeys[index];
                  final passengersInArea = groupedPassengers[area]!;
                  return ExpansionTile(
                    title: Text(
                      '$area (${passengersInArea.length})',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    children: passengersInArea.map((pasajero) {
                      final isSelected = _selectedPassengers.any(
                        (p) => p.id == pasajero.id,
                      );
                      return CheckboxListTile(
                        title: Text(pasajero.nombreCompleto ?? 'Sin nombre'),
                        value: isSelected,
                        onChanged: (bool? value) {
                          setState(() {
                            if (value == true) {
                              if (_totalSelected < widget.maxCapacity) {
                                _selectedPassengers.add(pasajero);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Límite de ${widget.maxCapacity} pasajeros alcanzado.',
                                    ),
                                    backgroundColor: Colors.orange,
                                  ),
                                );
                              }
                            } else {
                              _selectedPassengers.removeWhere(
                                (p) => p.id == pasajero.id,
                              );
                            }
                          });
                        },
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
