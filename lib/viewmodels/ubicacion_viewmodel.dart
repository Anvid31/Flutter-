import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/ubicacion.dart';
import '../services/geolocalizacion_service.dart';
import '../utils/constantes.dart';

class UbicacionViewModel extends ChangeNotifier {
  final GeolocalizacionService _geoService = GeolocalizacionService();

  // Estado de la ubicación
  Ubicacion? _ubicacionActual;
  bool _siguiendoUbicacion = false;
  bool _cargandoUbicacion = false;
  String? _errorUbicacion;
  EstadoApp _estado = EstadoApp.listo;

  // Suscripción al stream de ubicación
  StreamSubscription<Ubicacion>? _ubicacionSubscription;

  // Getters públicos
  Ubicacion? get ubicacionActual => _ubicacionActual;
  bool get siguiendoUbicacion => _siguiendoUbicacion;
  bool get cargandoUbicacion => _cargandoUbicacion;
  String? get errorUbicacion => _errorUbicacion;
  EstadoApp get estado => _estado;
  
  bool get tieneUbicacion => _ubicacionActual != null;
  bool get ubicacionEsValida => _ubicacionActual?.esValida ?? false;

  /// Inicializa el ViewModel
  UbicacionViewModel() {
    _inicializar();
  }

  /// Inicialización asíncrona
  void _inicializar() {
    // Escuchar el stream de ubicaciones
    _ubicacionSubscription = _geoService.streamUbicacion.listen(
      _onUbicacionActualizada,
      onError: _onErrorUbicacion,
    );
  }

  /// Obtiene la ubicación actual del usuario
  Future<void> obtenerUbicacionActual() async {
    if (_cargandoUbicacion) return;

    _setCargandoUbicacion(true);
    _setError(null);
    
    try {
      _ubicacionActual = await _geoService.obtenerUbicacionActual(
        timeLimit: GeolocalizacionConstants.timeoutUbicacion,
      );
      _setEstado(EstadoApp.listo);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
      if (e.toString().contains('permisos')) {
        _setEstado(EstadoApp.sinPermisos);
      } else {
        _setEstado(EstadoApp.error);
      }
    } finally {
      _setCargandoUbicacion(false);
    }
  }

  /// Inicia el seguimiento continuo de ubicación
  Future<void> iniciarSeguimientoUbicacion() async {
    if (_siguiendoUbicacion) return;

    try {
      _setError(null);
      await _geoService.iniciarSeguimiento();
      _setSiguiendoUbicacion(true);
      _setEstado(EstadoApp.listo);
    } catch (e) {
      _setError(e.toString());
      if (e.toString().contains('permisos')) {
        _setEstado(EstadoApp.sinPermisos);
      } else {
        _setEstado(EstadoApp.error);
      }
    }
  }

  /// Detiene el seguimiento de ubicación
  void detenerSeguimientoUbicacion() {
    if (!_siguiendoUbicacion) return;

    _geoService.detenerSeguimiento();
    _setSiguiendoUbicacion(false);
  }

  /// Calcula la distancia entre la ubicación actual y un punto
  double? calcularDistanciaA(double latitud, double longitud) {
    if (_ubicacionActual == null) return null;
    
    return _geoService.calcularDistancia(
      _ubicacionActual!.latitud,
      _ubicacionActual!.longitud,
      latitud,
      longitud,
    );
  }

  /// Verifica si el servicio de ubicación está habilitado
  Future<bool> verificarServicioHabilitado() async {
    try {
      return await _geoService.servicioHabilitado;
    } catch (e) {
      _setError('Error al verificar servicio: $e');
      return false;
    }
  }

  /// Verifica y solicita permisos de ubicación
  Future<bool> verificarPermisos() async {
    try {
      await _geoService.verificarPermisos();
      _setEstado(EstadoApp.listo);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setEstado(EstadoApp.sinPermisos);
      return false;
    }
  }

  /// Abre la configuración de ubicación del dispositivo
  Future<void> abrirConfiguracionUbicacion() async {
    try {
      await _geoService.abrirConfiguracionUbicacion();
    } catch (e) {
      _setError('Error al abrir configuración: $e');
    }
  }

  /// Obtiene información detallada sobre la configuración de ubicación
  Future<Map<String, dynamic>?> obtenerInformacionConfiguracion() async {
    try {
      return await _geoService.obtenerInformacionConfiguracion();
    } catch (e) {
      _setError('Error al obtener información: $e');
      return null;
    }
  }

  /// Refresca la ubicación actual
  Future<void> refrescarUbicacion() async {
    await obtenerUbicacionActual();
  }

  /// Maneja actualizaciones del stream de ubicación
  void _onUbicacionActualizada(Ubicacion ubicacion) {
    _ubicacionActual = ubicacion;
    _setError(null);
    _setEstado(EstadoApp.listo);
    notifyListeners();
  }

  /// Maneja errores del stream de ubicación
  void _onErrorUbicacion(dynamic error) {
    _setError('Error en seguimiento: $error');
    _setEstado(EstadoApp.error);
    _setSiguiendoUbicacion(false);
  }

  /// Establece el estado de carga
  void _setCargandoUbicacion(bool cargando) {
    _cargandoUbicacion = cargando;
    notifyListeners();
  }

  /// Establece si está siguiendo ubicación
  void _setSiguiendoUbicacion(bool siguiendo) {
    _siguiendoUbicacion = siguiendo;
    notifyListeners();
  }

  /// Establece el error actual
  void _setError(String? error) {
    _errorUbicacion = error;
    if (error != null) {
      debugPrint('UbicacionViewModel Error: $error');
    }
    notifyListeners();
  }

  /// Establece el estado de la aplicación
  void _setEstado(EstadoApp nuevoEstado) {
    _estado = nuevoEstado;
    notifyListeners();
  }

  /// Limpia el error actual
  void limpiarError() {
    _setError(null);
    _setEstado(EstadoApp.listo);
  }

  /// Obtiene el estado como texto legible
  String get estadoTexto => _estado.mensaje;

  /// Verifica si hay algún error activo
  bool get hayError => _errorUbicacion != null;

  /// Obtiene la precisión de la ubicación actual
  double? get precisionActual => _ubicacionActual?.precision;

  /// Obtiene el timestamp de la última ubicación
  DateTime? get ultimaActualizacion => _ubicacionActual?.timestamp;

  /// Obtiene la edad de la ubicación actual en segundos
  int? get edadUbicacionSegundos {
    if (_ubicacionActual?.timestamp == null) return null;
    return DateTime.now().difference(_ubicacionActual!.timestamp).inSeconds;
  }

  /// Verifica si la ubicación es reciente (menos de 30 segundos)
  bool get ubicacionEsReciente {
    final edad = edadUbicacionSegundos;
    return edad != null && edad < 30;
  }

  /// Obtiene información resumida del estado
  Map<String, dynamic> get resumenEstado {
    return {
      'tiene_ubicacion': tieneUbicacion,
      'siguiendo': _siguiendoUbicacion,
      'cargando': _cargandoUbicacion,
      'estado': _estado.mensaje,
      'error': _errorUbicacion,
      'precision': _ubicacionActual?.precision,
      'edad_segundos': edadUbicacionSegundos,
      'coordenadas': _ubicacionActual != null
          ? '${_ubicacionActual!.latitud.toStringAsFixed(6)}, ${_ubicacionActual!.longitud.toStringAsFixed(6)}'
          : null,
    };
  }

  @override
  void dispose() {
    detenerSeguimientoUbicacion();
    _ubicacionSubscription?.cancel();
    _geoService.dispose();
    super.dispose();
  }
}
