import 'dart:async';
// ignore: unnecessary_import
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:gramalote_movil/screens/screens.dart';
import 'package:map_launcher/map_launcher.dart' hide MapType;

import 'package:gramalote_movil/api/api_service.dart';
import 'package:gramalote_movil/models/solicitud_simple.dart';
import 'package:gramalote_movil/models/viaje_detalle.dart';
import 'package:gramalote_movil/services/notification_service.dart';
import 'package:gramalote_movil/widgets/loading_indicator.dart';

import 'package:gramalote_movil/services/database_helper.dart';

class TripDetailsScreen extends StatefulWidget {
  final String token;
  final int viajeId;

  const TripDetailsScreen({
    super.key,
    required this.token,
    required this.viajeId,
  });

  @override
  State<TripDetailsScreen> createState() => _TripDetailsScreenState();
}

class _TripDetailsScreenState extends State<TripDetailsScreen> {
  final ApiService _apiService = ApiService();
  late Future<ViajeDetalle?> _detailsFuture;
  final Completer<GoogleMapController> _mapController = Completer();
  bool _isUpdating = false;

  StreamSubscription<Position>? _positionStream;
  BitmapDescriptor? _carIcon;
  Marker? _driverMarker;
  final Set<Polyline> _polylines = {};

  @override
  void initState() {
    super.initState();
    _loadTripDetails();
    _loadCustomMarker();
    _startLocationUpdates();
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  Future<void> _launchNavigation(double lat, double lng, String title) async {
    final availableMaps = await MapLauncher.installedMaps;

    if (availableMaps.isNotEmpty) {
      // Abre el primer mapa disponible (usualmente Google Maps en Android)
      await availableMaps.first.showMarker(
        coords: Coords(lat, lng),
        title: title,
      );
    } else {
      if (mounted) {
        NotificationService.showError(
          context,
          message: 'No se encontraron aplicaciones de mapas.',
        );
      }
    }
  }

  void _loadTripDetails() {
    setState(() {
      // Primero intentamos cargar desde la API
      _detailsFuture = _apiService
          .getViajeDetalle(widget.token, widget.viajeId)
          .then((viaje) {
            // Si tenemos éxito, guardamos en la BD local
            DatabaseHelper.instance.insertTrip(viaje);
            if (viaje.solicitudes.isNotEmpty) _drawRoute(viaje.solicitudes);
            return viaje;
          })
          .catchError((error) {
            // Si la API falla (ej. sin internet), intentamos cargar desde la BD local
            print("Fallo al cargar desde la API, intentando desde BD local...");
            // ignore: invalid_return_type_for_catch_error
            return DatabaseHelper.instance.getTripById(widget.viajeId);
          });
    });
  }

  Future<void> _drawRoute(List<SolicitudSimple> paradas) async {
    if (paradas.length < 1) return;

    final origen = paradas.first;
    final destino = paradas.last;
    const String apiKey = "AIzaSyA3x75fGXbkLzr1JvLXCcQNHq2v_mcuctk";

    try {
      // Ahora esperamos un PolylineResult
      final result = await _apiService.getDirections(
        '${origen.puntoRecogidaLat},${origen.puntoRecogidaLng}',
        '${destino.puntoLlegadaLat},${destino.puntoLlegadaLng}',
        apiKey,
      );

      if (result.points.isNotEmpty) {
        final polylineCoordinates = result.points
            .map((point) => LatLng(point.latitude, point.longitude))
            .toList();

        if (mounted) {
          final GoogleMapController controller = await _mapController.future;
          controller.animateCamera(
            CameraUpdate.newLatLngBounds(
              _boundsFromLatLngList(polylineCoordinates),
              75.0,
            ),
          );
        }

        setState(() {
          _polylines.add(
            Polyline(
              polylineId: const PolylineId('route'),
              points: polylineCoordinates,
              color: Colors.blueAccent,
              width: 5,
            ),
          );
        });
      }
    } catch (e) {
      if (mounted) {
        NotificationService.showError(context, message: e.toString());
      }
    }
  }

  // --- FUNCIÓN CORREGIDA PARA MANEJAR LISTAS VACÍAS ---
  LatLngBounds _boundsFromLatLngList(List<LatLng> list) {
    if (list.isEmpty) {
      // Devuelve un valor por defecto si no hay puntos para evitar el crash
      return LatLngBounds(
        southwest: const LatLng(6.33, -75.58),
        northeast: const LatLng(6.34, -75.57),
      );
    }
    double x0 = list.first.latitude, x1 = list.first.latitude;
    double y0 = list.first.longitude, y1 = list.first.longitude;
    for (LatLng latLng in list) {
      if (latLng.latitude > x1) x1 = latLng.latitude;
      if (latLng.latitude < x0) x0 = latLng.latitude;
      if (latLng.longitude > y1) y1 = latLng.longitude;
      if (latLng.longitude < y0) y0 = latLng.longitude;
    }
    return LatLngBounds(northeast: LatLng(x1, y1), southwest: LatLng(x0, y0));
  }

  Future<Uint8List> getBytesFromAsset(String path, int width) async {
    ByteData data = await rootBundle.load(path);

    ui.Codec codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(),
      targetWidth: width,
    );
    ui.FrameInfo fi = await codec.getNextFrame();
    return (await fi.image.toByteData(
      format: ui.ImageByteFormat.png,
    ))!.buffer.asUint8List();
  }

  Future<void> _loadCustomMarker() async {
    final Uint8List markerIconBytes = await getBytesFromAsset(
      'assets/icons/car_pin.png',
      150,
    );
    _carIcon = BitmapDescriptor.fromBytes(markerIconBytes);
  }

  Future<void> _startLocationUpdates() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled && mounted) {
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('GPS Desactivado'),
            content: const Text(
              'Para continuar, por favor, activa los servicios de ubicación de tu dispositivo.',
            ),
            actions: [
              TextButton(
                child: const Text('Cancelar'),
                onPressed: () => Navigator.of(context).pop(),
              ),
              TextButton(
                child: const Text('Ir a Ajustes'),
                onPressed: () {
                  Geolocator.openLocationSettings(); // Abre los ajustes del teléfono
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        );
        return; // Detiene la ejecución si el GPS no está activo
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission != LocationPermission.whileInUse &&
            permission != LocationPermission.always) {
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) return;

      _positionStream = Geolocator.getPositionStream().listen((
        Position position,
      ) {
        _updateDriverMarker(position);
      });
    } catch (e) {
      if (mounted) {
        NotificationService.showError(
          context,
          message: 'No se pudo obtener la ubicación.',
        );
      }
    }
  }

  void _updateDriverMarker(Position position) {
    if (_carIcon == null) return;
    setState(() {
      _driverMarker = Marker(
        markerId: const MarkerId('driver'),
        position: LatLng(position.latitude, position.longitude),
        icon: _carIcon!,
        rotation: position.heading,
        anchor: const Offset(0.5, 0.5),
        flat: true,
      );
    });
  }

  Set<Marker> _createMarkers(List<SolicitudSimple> solicitudes) {
    final Set<Marker> markers = {};
    for (var solicitud in solicitudes) {
      markers.add(
        Marker(
          markerId: MarkerId('recogida_${solicitud.id}'),
          position: LatLng(
            solicitud.puntoRecogidaLat,
            solicitud.puntoRecogidaLng,
          ),
          infoWindow: InfoWindow(
            title: 'Recogida: ${solicitud.nombreSolicitante}',
            snippet: solicitud.puntoRecogida,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
        ),
      );
      markers.add(
        Marker(
          markerId: MarkerId('llegada_${solicitud.id}'),
          position: LatLng(
            solicitud.puntoLlegadaLat,
            solicitud.puntoLlegadaLng,
          ),
          infoWindow: InfoWindow(
            title: 'Llegada: ${solicitud.nombreSolicitante}',
            snippet: solicitud.puntoLlegada,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ),
      );
    }
    return markers;
  }

  void _reloadData() {
    _polylines.clear();
    _loadTripDetails();
    setState(() {
      _detailsFuture = _apiService.getViajeDetalle(
        widget.token,
        widget.viajeId,
      );
    });
    _detailsFuture.then((viaje) {
      if (viaje!.solicitudes.isNotEmpty) {
        _drawRoute(viaje.solicitudes);
      }
    });
  }

  Future<void> _handleIniciarViaje() async {
    setState(() => _isUpdating = true);
    try {
      await _apiService.iniciarViaje(widget.token, widget.viajeId);
      if (mounted) {
        NotificationService.showSuccess(
          context,
          message: 'Viaje iniciado correctamente.',
        );
      }
      _reloadData();
    } catch (e) {
      if (mounted) {
        NotificationService.showError(context, message: e.toString());
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _handleFinalizarViaje() async {
    setState(() => _isUpdating = true);
    try {
      await _apiService.finalizarViaje(widget.token, widget.viajeId);
      if (!mounted) return;
      NotificationService.showSuccess(
        context,
        message: 'Viaje finalizado correctamente.',
      );
      // Reactivamos el pop() que ahora funcionará de forma segura.
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        NotificationService.showError(context, message: e.toString());
        setState(() => _isUpdating = false);
      }
    }
  }

  void _handleReiniciarViaje() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AppendPointScreen(token: widget.token, viajeId: widget.viajeId),
      ),
    );

    if (result == true && mounted) {
      // En lugar de pop(), usamos pushReplacement para reemplazar la pantalla actual
      // por una nueva instancia de sí misma, forzando una recarga limpia.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) =>
              TripDetailsScreen(token: widget.token, viajeId: widget.viajeId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Detalles del Viaje #${widget.viajeId}')),
      body: FutureBuilder<ViajeDetalle?>(
        future: _detailsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !_isUpdating) {
            return const LoadingIndicator();
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Error al cargar detalles: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(
              child: Text('No se encontraron detalles para este viaje.'),
            );
          }

          final viaje = snapshot.data!;
          final Set<Marker> stopMarkers = _createMarkers(viaje.solicitudes);
          if (_driverMarker != null) {
            stopMarkers.add(_driverMarker!);
          }

          return _isUpdating
              ? const LoadingIndicator()
              : Column(
                  children: [
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.4,
                      child: GoogleMap(
                        mapType: MapType.normal,
                        initialCameraPosition: const CameraPosition(
                          target: LatLng(6.3333, -75.5833),
                          zoom: 12,
                        ),
                        polylines: _polylines,
                        onMapCreated: (GoogleMapController controller) {
                          if (!_mapController.isCompleted) {
                            _mapController.complete(controller);
                          }
                        },
                        markers: stopMarkers,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12.0,
                        horizontal: 16.0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (viaje.estado == 'ASIGNADO')
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _handleIniciarViaje,
                                icon: const Icon(Icons.play_arrow),
                                label: const Text('Iniciar Viaje'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ),
                          if (viaje.estado == 'EN_CAMINO')
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _handleFinalizarViaje,
                                icon: const Icon(Icons.stop),
                                label: const Text('Finalizar Viaje'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ),
                          if (viaje.estado == 'FINALIZADO')
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _handleReiniciarViaje,
                                icon: const Icon(Icons.replay),
                                label: const Text('Reiniciar Viaje'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.orange,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8.0),
                      child: Text(
                        'Paradas del Viaje',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: viaje.solicitudes.length,
                        itemBuilder: (context, index) {
                          final solicitud = viaje.solicitudes[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                child: Text('${index + 1}'),
                              ),
                              title: Text(
                                'Solicitante: ${solicitud.nombreSolicitante ?? "N/A"}',
                              ),
                              subtitle: Text(
                                'Recogida: ${solicitud.puntoRecogida ?? "N/A"}\nLlegada: ${solicitud.puntoLlegada ?? "N/A"}',
                              ),
                              isThreeLine: true,

                              trailing: IconButton(
                                icon: Icon(
                                  Icons.navigation,
                                  color: Theme.of(context).primaryColor,
                                ),
                                tooltip: 'Iniciar navegación a este punto',
                                onPressed: () {
                                  // Al presionar, llamamos a la función con las coordenadas de LLEGADA de esta parada
                                  _launchNavigation(
                                    solicitud.puntoLlegadaLat,
                                    solicitud.puntoLlegadaLng,
                                    solicitud.puntoLlegada ?? 'Destino',
                                  );
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
        },
      ),
    );
  }
}
