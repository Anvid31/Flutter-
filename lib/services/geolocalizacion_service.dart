import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../models/ubicacion.dart';

class GeolocalizacionService {
  static final GeolocalizacionService _instance = GeolocalizacionService._internal();
  factory GeolocalizacionService() => _instance;
  GeolocalizacionService._internal();

  StreamSubscription<Position>? _positionStream;
  final StreamController<Ubicacion> _ubicacionController = StreamController<Ubicacion>.broadcast();

  Stream<Ubicacion> get streamUbicacion => _ubicacionController.stream;

  /// Verifica si el servicio de ubicación está habilitado
  Future<bool> get servicioHabilitado async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Verifica y solicita permisos de ubicación
  Future<LocationPermission> verificarPermisos() async {
    LocationPermission permission = await Geolocator.checkPermission();
    
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Permisos de ubicación denegados');
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Permisos de ubicación denegados permanentemente. Habilite los permisos en la configuración.');
    }
    
    return permission;
  }

  /// Obtiene la ubicación actual del usuario
  Future<Ubicacion> obtenerUbicacionActual({
    Duration? timeLimit,
  }) async {
    try {
      // Verificar permisos
      await verificarPermisos();
      
      // Verificar que el servicio esté habilitado
      bool servicioActivo = await servicioHabilitado;
      if (!servicioActivo) {
        throw Exception('El servicio de ubicación no está habilitado');
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(timeLimit ?? const Duration(seconds: 15));

      return _convertirPosicionAUbicacion(position);
    } catch (e) {
      throw Exception('Error al obtener ubicación: $e');
    }
  }

  /// Inicia el seguimiento continuo de ubicación
  Future<void> iniciarSeguimiento({
    LocationAccuracy precision = LocationAccuracy.high,
    int distanciaMinima = 10,
  }) async {
    try {
      await verificarPermisos();
      
      bool servicioActivo = await servicioHabilitado;
      if (!servicioActivo) {
        throw Exception('El servicio de ubicación no está habilitado');
      }

      if (_positionStream != null) return;

      _positionStream = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen(
        (Position position) {
          Ubicacion ubicacion = _convertirPosicionAUbicacion(position);
          _ubicacionController.add(ubicacion);
        },
        onError: (error) {
          print('Error en el seguimiento de ubicación: $error');
        },
      );
      
    } catch (e) {
      throw Exception('Error al iniciar seguimiento: $e');
    }
  }

  /// Detiene el seguimiento de ubicación
  void detenerSeguimiento() {
    _positionStream?.cancel();
    _positionStream = null;
  }

  /// Calcula la distancia entre dos puntos en metros
  double calcularDistancia(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }

  /// Convierte Position de geolocator a nuestro modelo Ubicacion
  Ubicacion _convertirPosicionAUbicacion(Position position) {
    return Ubicacion(
      latitud: position.latitude,
      longitud: position.longitude,
      altitud: position.altitude,
      precision: position.accuracy,
      velocidad: position.speed,
      direccion: position.heading,
      timestamp: position.timestamp,
    );
  }

  /// Libera los recursos
  void dispose() {
    detenerSeguimiento();
    _ubicacionController.close();
  }

  /// Abre la configuración de ubicación del dispositivo
  Future<bool> abrirConfiguracionUbicacion() async {
    return await Geolocator.openLocationSettings();
  }

  /// Obtiene información sobre la configuración de ubicación actual
  Future<Map<String, dynamic>> obtenerInformacionConfiguracion() async {
    bool servicioHabilitado = await this.servicioHabilitado;
    LocationPermission permisos = await Geolocator.checkPermission();
    
    return {
      'servicio_habilitado': servicioHabilitado,
      'permisos': permisos.toString(),
      'precision_disponible': await _verificarPrecisionDisponible(),
    };
  }

  Future<List<String>> _verificarPrecisionDisponible() async {
    List<String> precisiones = [];
    
    // En Android se puede verificar diferentes niveles de precisión
    precisiones.addAll([
      'Baja',
      'Media',
      'Alta',
      'La mejor disponible'
    ]);
    
    return precisiones;
  }
}
