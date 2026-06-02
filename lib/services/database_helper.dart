import 'package:logistica_transporte/models/solicitud_simple.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:logistica_transporte/models/viaje_detalle.dart';

class DatabaseHelper {
  // Hacemos la clase un Singleton para asegurar una única instancia de la BD.
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;
  Future<Database> get database async => _database ??= await _initDatabase();

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'gramalote_app.db');
    return await openDatabase(path, version: 1, onCreate: _onCreate);
  }

  // Al crear la BD por primera vez, creamos las tablas.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE viajes (
        id INTEGER PRIMARY KEY,
        estado TEXT,
        placaVehiculo TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE solicitudes_offline (
        id INTEGER PRIMARY KEY,
        viaje_id INTEGER,
        puntoRecogida TEXT,
        puntoLlegada TEXT,
        nombreSolicitante TEXT,
        puntoRecogidaLat REAL,
        puntoRecogidaLng REAL,
        puntoLlegadaLat REAL,
        puntoLlegadaLng REAL
      )
    ''');

    // Futura tabla para guardar acciones hechas sin conexión
    await db.execute('''
      CREATE TABLE acciones_pendientes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        accion TEXT,
        viaje_id INTEGER,
        timestamp TEXT
      )
    ''');
  }

  // Método para guardar un viaje y sus solicitudes para verlos offline
  Future<void> insertTrip(ViajeDetalle viaje) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      // Insertamos el viaje
      await txn.insert('viajes', {
        'id': viaje.id,
        'estado': viaje.estado,
        'placaVehiculo': viaje.placaVehiculo,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      // Insertamos cada solicitud asociada al viaje
      for (var solicitud in viaje.solicitudes) {
        await txn.insert('solicitudes_offline', {
          'id': solicitud.id,
          'viaje_id': viaje.id,
          'puntoRecogida': solicitud.puntoRecogida,
          'puntoLlegada': solicitud.puntoLlegada,
          'nombreSolicitante': solicitud.nombreSolicitante,
          'puntoRecogidaLat': solicitud.puntoRecogidaLat,
          'puntoRecogidaLng': solicitud.puntoRecogidaLng,
          'puntoLlegadaLat': solicitud.puntoLlegadaLat,
          'puntoLlegadaLng': solicitud.puntoLlegadaLng,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<ViajeDetalle?> getTripById(int id) async {
    final db = await instance.database;

    // Buscamos el viaje en la tabla 'viajes'
    final List<Map<String, dynamic>> maps = await db.query(
      'viajes',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      // Si encontramos el viaje, buscamos sus solicitudes asociadas
      final List<Map<String, dynamic>> solicitudesMaps = await db.query(
        'solicitudes_offline',
        where: 'viaje_id = ?',
        whereArgs: [id],
      );

      List<SolicitudSimple> solicitudes = solicitudesMaps.map((s) {
        return SolicitudSimple.fromJson(s);
      }).toList();

      // Construimos y devolvemos el objeto ViajeDetalle completo
      return ViajeDetalle(
        id: maps.first['id'],
        estado: maps.first['estado'],
        placaVehiculo: maps.first['placaVehiculo'],
        solicitudes: solicitudes,
      );
    }
    return null; // Si no se encuentra el viaje
  }
}
