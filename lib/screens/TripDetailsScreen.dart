import 'dart:async';
// ignore: unnecessary_import
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:logistica_transporte/screens/screens.dart';
import 'package:map_launcher/map_launcher.dart' hide MapType;
import 'package:permission_handler/permission_handler.dart';
import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/models/solicitud_simple.dart';
import 'package:logistica_transporte/models/viaje_detalle.dart';
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/widgets/loading_indicator.dart';

import 'package:logistica_transporte/services/database_helper.dart';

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
  Position? _initialPosition;
  final Completer<Position> _locationCompleter = Completer<Position>();

  @override
  void initState() {
    super.initState();
    _initializeScreen();
    _loadCustomMarker();
    _loadTripDetails();
    _initializeMapAndLocation();
    _loadCustomMarker();
  }

  Future<void> _initializeScreen() async {
    try {
      // 1. Cargar datos del viaje PRIMERO (Esto es rápido y no bloquea)
      await _loadTripDetails();

      // 2. Iniciar mapa en segundo plano sin bloquear la UI principal
      // No usamos await aquí para que la pantalla se dibuje inmediatamente
      _initializeMapAndLocation();
    } catch (e) {
      if (mounted) {
        NotificationService.showError(context, message: "Error inicial: $e");
      }
    }
  }

  Future<void> _initializeMapAndLocation() async {
    try {
      // Verificamos permisos con timeout para no congelar
      var status = await Permission.location.status;
      if (!status.isGranted) {
        status = await Permission.location.request();
        if (!status.isGranted) {
          print("Permiso de ubicación denegado");
          return; // Salimos amablemente sin error fatal
        }
      }

      // Obtenemos posición con timeout
      _initialPosition =
          await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high,
          ).timeout(
            const Duration(seconds: 5),
            onTimeout: () {
              return Position(
                longitude: -72.7947,
                latitude: 6.3333,
                timestamp: DateTime.now(),
                accuracy: 0,
                altitude: 0,
                heading: 0,
                speed: 0,
                speedAccuracy: 0,
                altitudeAccuracy: 0,
                headingAccuracy: 0,
              );
            },
          );

      if (!_locationCompleter.isCompleted && _initialPosition != null) {
        _locationCompleter.complete(_initialPosition);
      }

      if (mounted && _initialPosition != null) {
        _centerMapOnDriverLocation(_initialPosition!);
      }
      _startLocationUpdates();

      // Intentar dibujar ruta si ya tenemos datos del viaje
      final viaje = await _detailsFuture;
      if (viaje != null &&
          viaje.solicitudes.isNotEmpty &&
          _initialPosition != null) {
        _drawRouteFromDriverToFirstStop(viaje.solicitudes, _initialPosition!);
      }
    } catch (e) {
      print("Error en mapa: $e");
      // No mostramos error bloqueante, el usuario igual puede ver la info textual
    }
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  Future<void> _centerMapOnDriverLocation(Position position) async {
    final GoogleMapController controller = await _mapController.future;
    controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(position.latitude, position.longitude),
          zoom: 16.0,
        ),
      ),
    );
  }

  LatLngBounds _boundsFromLatLngList(List<LatLng> list) {
    // MEJORA 3: Pequeña guarda para evitar errores si la lista es muy corta.
    if (list.length < 2) {
      final fallback = LatLng(6.3333, -72.7947);
      return LatLngBounds(southwest: fallback, northeast: fallback);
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

  Future<void> _launchNavigation(double lat, double lng, String title) async {
    final availableMaps = await MapLauncher.installedMaps;

    if (availableMaps.isNotEmpty) {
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

  Future<ViajeDetalle?> _loadTripDetails() {
    final future = _apiService
        .getViajeDetalle(widget.token, widget.viajeId)
        .then((viaje) {
          if (viaje != null) {
            DatabaseHelper.instance.insertTrip(viaje);
          }
          // Simplemente devuelve el viaje, ya no intenta dibujar la ruta aquí
          return DatabaseHelper.instance.getTripById(widget.viajeId);
        })
        .catchError((error) {
          print(
            "Fallo al cargar desde la API: $error. Intentando desde BD local...",
          );
          return DatabaseHelper.instance.getTripById(widget.viajeId);
        });

    // Asignamos el future y actualizamos la UI para que el FutureBuilder reaccione
    if (mounted) {
      setState(() {
        _detailsFuture = future;
      });
    }

    return future;
  }

  Future<void> _drawRouteFromDriverToFirstStop(
    List<SolicitudSimple> paradas,
    Position driverPosition,
  ) async {
    if (paradas.isEmpty) return;

    final primeraParada = paradas.first;

    if (primeraParada.puntoRecogidaLat == 0 &&
        primeraParada.puntoRecogidaLng == 0) {
      print(
        "Coordenadas 0,0 detectadas. Omitiendo ruta para evitar error ZERO_RESULTS.",
      );
      return;
    }
    const String apiKey =
        "AIzaSyA3x75fGXbkLzr1JvLXCcQNHq2v_mcuctk"; // Tu API Key

    try {
      final result = await _apiService.getDirections(
        '${driverPosition.latitude},${driverPosition.longitude}',
        '${primeraParada.puntoRecogidaLat},${primeraParada.puntoRecogidaLng}',
        apiKey,
      );

      if (result.points.isNotEmpty) {
        final polylineCoordinates = result.points
            .map((point) => LatLng(point.latitude, point.longitude))
            .toList();

        if (mounted) {
          setState(() {
            // MEJORA 3: Limpiamos rutas anteriores para evitar sobre-dibujado.
            _polylines.clear();
            _polylines.add(
              Polyline(
                polylineId: const PolylineId('route'),
                points: polylineCoordinates,
                color: Colors.blueAccent,
                width: 5,
              ),
            );
          });

          final GoogleMapController controller = await _mapController.future;
          controller.animateCamera(
            CameraUpdate.newLatLngBounds(
              _boundsFromLatLngList([
                LatLng(driverPosition.latitude, driverPosition.longitude),
                ...polylineCoordinates,
              ]),
              75.0,
            ),
          );
        }
      } else {
        // MEJORA 3: Damos feedback si la API de Google no devuelve una ruta.
        print(
          "La API de Google no devolvió puntos para la ruta. Estado: ${result.status}",
        );
        if (mounted) {
          NotificationService.showError(
            context,
            message: 'No se pudo generar la ruta: ${result.errorMessage}',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        NotificationService.showError(context, message: e.toString());
      }
    }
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
    if (mounted) {
      setState(() {
        _carIcon = BitmapDescriptor.fromBytes(markerIconBytes);
      });
    }
  }

  // NUEVO: Función aislada para obtener la ubicación actual una sola vez.
  Future<Position> _getCurrentLocation() async {
    var status = await Permission.location.request();
    if (status.isGranted) {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Por favor, activa el GPS.');
      }
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } else {
      throw Exception('El permiso de ubicación es necesario para continuar.');
    }
  }

  Future<void> _startLocationUpdates() async {
    try {
      var status = await Permission.location.status;
      if (status.isGranted) {
        _positionStream = Geolocator.getPositionStream().listen((
          Position position,
        ) {
          _updateDriverMarker(position);
        });
      } else if (status.isDenied || status.isPermanentlyDenied) {
        if (mounted) {
          await openAppSettings();
        }
      }
    } catch (e) {
      if (mounted) {
        NotificationService.showError(
          context,
          message: 'No se pudo obtener la ubicación en tiempo real.',
        );
      }
    }
  }

  void _updateDriverMarker(Position position) {
    if (_carIcon == null) return;
    if (mounted) {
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

  Future<void> _handleIniciarViaje() async {
    setState(() => _isUpdating = true);
    try {
      // 1. Esperamos a que el servidor confirme que el viaje inició.
      await _apiService.iniciarViaje(widget.token, widget.viajeId);
      if (mounted) {
        NotificationService.showSuccess(
          context,
          message: 'Viaje iniciado correctamente.',
        );

        _loadTripDetails();
      }
    } catch (e) {
      if (mounted) {
        NotificationService.showError(context, message: e.toString());
      }
    } finally {
      // 3. Una vez que todo ha sido ordenado, quitamos el indicador de carga principal.
      if (mounted) {
        setState(() => _isUpdating = false);
      }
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

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => DriverHomeScreen(token: widget.token),
        ),
        (route) => false, // Esto elimina la pantalla de detalles de la memoria
      );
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
          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(
              child: Text('No se encontraron detalles para este viaje.'),
            );
          }

          final viaje = snapshot.data!;
          final Set<Marker> stopMarkers = _createMarkers(viaje.solicitudes);
          if (_driverMarker != null) {
            stopMarkers.add(_driverMarker!);
          }

          final initialCameraPos = _initialPosition != null
              ? CameraPosition(
                  target: LatLng(
                    _initialPosition!.latitude,
                    _initialPosition!.longitude,
                  ),
                  zoom: 16.0,
                )
              : const CameraPosition(
                  target: LatLng(6.3333, -72.7947),
                  zoom: 12,
                );

          return _isUpdating
              ? const LoadingIndicator()
              : Column(
                  children: [
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.4,
                      child: GoogleMap(
                        mapType: MapType.normal,
                        initialCameraPosition: initialCameraPos,
                        polylines: _polylines,
                        onMapCreated: (GoogleMapController controller) {
                          if (!_mapController.isCompleted) {
                            _mapController.complete(controller);
                          }
                        },
                        markers: stopMarkers,
                        myLocationButtonEnabled: false,
                        myLocationEnabled: false,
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
                                tooltip: 'Navegar a la parada de llegada',
                                onPressed: () {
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
