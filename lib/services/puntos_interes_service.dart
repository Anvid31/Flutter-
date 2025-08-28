import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/punto_interes.dart';
import '../models/ubicacion.dart';
import 'mapbox_service.dart';
import 'geolocalizacion_service.dart';

class PuntosInteresService {
  static final PuntosInteresService _instance = PuntosInteresService._internal();
  factory PuntosInteresService() => _instance;
  PuntosInteresService._internal();

  final MapboxService _mapboxService = MapboxService();
  final GeolocalizacionService _geoService = GeolocalizacionService();

  // Cache local de puntos de interés
  List<PuntoInteres> _puntosCache = [];
  DateTime? _ultimaActualizacion;
  static const Duration _tiempoExpiracionCache = Duration(minutes: 30);

  // Favoritos del usuario (en una app real se guardarían en SharedPreferences o BD local)
  final Set<String> _favoritos = {};

  /// Obtiene puntos de interés cercanos a una ubicación
  Future<List<PuntoInteres>> obtenerPuntosCercanos(
    Ubicacion ubicacion, {
    String? categoria,
    double radioKm = 5.0,
    bool usarCache = true,
  }) async {
    try {
      // Verificar cache si está habilitado
      if (usarCache && _esCacheValido()) {
        return _filtrarPuntosPorDistancia(_puntosCache, ubicacion, radioKm, categoria);
      }

      // Intentar cargar puntos desde datos locales de Cúcuta
      List<PuntoInteres> puntos = await _cargarPuntosLocales();

      // Si no hay datos locales suficientes, intentar usar Mapbox como fallback
      if (puntos.isEmpty) {
        puntos = await _mapboxService.buscarPuntosInteresCercanos(
          ubicacion.latitud,
          ubicacion.longitud,
          categoria: categoria ?? '',
          radioKm: radioKm,
          limite: 100,
        );
      }

      // Actualizar cache
      _puntosCache = puntos;
      _ultimaActualizacion = DateTime.now();

      return _filtrarPuntosPorDistancia(puntos, ubicacion, radioKm, categoria);
    } catch (e) {
      // En caso de error, devolver datos del cache si están disponibles
      if (_puntosCache.isNotEmpty) {
        return _filtrarPuntosPorDistancia(_puntosCache, ubicacion, radioKm, categoria);
      }
      throw Exception('Error al obtener puntos de interés: $e');
    }
  }

  /// Carga puntos de interés desde archivos locales
  Future<List<PuntoInteres>> _cargarPuntosLocales() async {
    try {
      // Intentar cargar datos reales de Cúcuta primero
      String jsonStringCucuta = await rootBundle.loadString('assets/data/puntos_cucuta.json');
      List<dynamic> jsonDataCucuta = json.decode(jsonStringCucuta);
      List<PuntoInteres> puntosCucuta = jsonDataCucuta
          .map((json) => PuntoInteres.fromJson(json))
          .toList();
      
      if (puntosCucuta.isNotEmpty) {
        print('Cargados ${puntosCucuta.length} puntos de interés de Cúcuta');
        return puntosCucuta;
      }
    } catch (e) {
      print('No se pudieron cargar los datos de Cúcuta: $e');
    }

    // Fallback a datos genéricos si no se encuentran los de Cúcuta
    try {
      String jsonString = await rootBundle.loadString('assets/data/puntos_interes.json');
      List<dynamic> jsonData = json.decode(jsonString);
      return jsonData.map((json) => PuntoInteres.fromJson(json)).toList();
    } catch (e) {
      print('Error cargando puntos desde archivo genérico: $e');
      return [];
    }
  }

  /// Busca puntos de interés por nombre o categoría
  Future<List<PuntoInteres>> buscarPuntos(
    String termino, {
    Ubicacion? ubicacionReferencia,
    double radioKm = 10.0,
  }) async {
    try {
      if (termino.trim().isEmpty) {
        return [];
      }

      // Si no hay ubicación de referencia, usar la ubicación actual
      ubicacionReferencia ??= await _geoService.obtenerUbicacionActual();

      // Buscar en cache primero
      List<PuntoInteres> resultados = _puntosCache
          .where((punto) =>
              punto.nombre.toLowerCase().contains(termino.toLowerCase()) ||
              punto.categoria.toLowerCase().contains(termino.toLowerCase()) ||
              punto.descripcion.toLowerCase().contains(termino.toLowerCase()))
          .toList();

      // Filtrar por distancia
      resultados = _filtrarPuntosPorDistancia(
        resultados,
        ubicacionReferencia,
        radioKm,
      );

      return resultados;
    } catch (e) {
      throw Exception('Error en búsqueda: $e');
    }
  }

  /// Obtiene detalles de un punto de interés específico
  Future<PuntoInteres?> obtenerDetallePunto(String id) async {
    try {
      // Buscar en cache primero
      for (var punto in _puntosCache) {
        if (punto.id == id) {
          return punto;
        }
      }
      
      // Si no está en cache, intentar cargar datos locales
      List<PuntoInteres> puntosLocales = await _cargarPuntosLocales();
      for (var punto in puntosLocales) {
        if (punto.id == id) {
          return punto;
        }
      }
      
      // TODO: Si no está en datos locales, hacer llamada específica a la API
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Gestión de favoritos
  void toggleFavorito(String puntoId) {
    if (_favoritos.contains(puntoId)) {
      _favoritos.remove(puntoId);
    } else {
      _favoritos.add(puntoId);
    }
  }

  bool esFavorito(String puntoId) {
    return _favoritos.contains(puntoId);
  }

  List<String> get favoritos => _favoritos.toList();

  /// Obtiene solo los puntos marcados como favoritos
  List<PuntoInteres> obtenerFavoritos() {
    return _puntosCache
        .where((punto) => _favoritos.contains(punto.id))
        .toList();
  }

  /// Filtra puntos por categorías disponibles
  List<String> obtenerCategorias() {
    Set<String> categorias = {};
    for (var punto in _puntosCache) {
      categorias.add(punto.categoria);
    }
    return categorias.toList()..sort();
  }

  /// Obtiene estadísticas de puntos de interés
  Map<String, int> obtenerEstadisticasCategorias() {
    Map<String, int> estadisticas = {};
    for (var punto in _puntosCache) {
      estadisticas[punto.categoria] = (estadisticas[punto.categoria] ?? 0) + 1;
    }
    return estadisticas;
  }

  /// Limpia el cache
  void limpiarCache() {
    _puntosCache.clear();
    _ultimaActualizacion = null;
  }

  /// Exporta puntos de interés a JSON
  String exportarPuntosAJson(List<PuntoInteres> puntos) {
    List<Map<String, dynamic>> puntosJson = 
        puntos.map((punto) => punto.toJson()).toList();
    return jsonEncode(puntosJson);
  }

  /// Importa puntos de interés desde JSON
  List<PuntoInteres> importarPuntosDesdeJson(String jsonString) {
    try {
      List<dynamic> puntosJson = jsonDecode(jsonString);
      return puntosJson
          .map((json) => PuntoInteres.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Error al importar puntos: $e');
    }
  }

  /// Verifica si el cache es válido
  bool _esCacheValido() {
    if (_ultimaActualizacion == null || _puntosCache.isEmpty) {
      return false;
    }
    
    Duration tiempoTranscurrido = DateTime.now().difference(_ultimaActualizacion!);
    return tiempoTranscurrido < _tiempoExpiracionCache;
  }

  /// Filtra puntos por distancia y opcionalmente por categoría
  List<PuntoInteres> _filtrarPuntosPorDistancia(
    List<PuntoInteres> puntos,
    Ubicacion ubicacion,
    double radioKm, [
    String? categoria,
  ]) {
    return puntos.where((punto) {
      // Filtro por distancia
      double distancia = punto.calcularDistancia(
        ubicacion.latitud,
        ubicacion.longitud,
      );
      
      bool dentroDeltaRadio = distancia <= radioKm;
      
      // Filtro por categoría (opcional)
      bool coincideCategoria = categoria == null || 
          categoria.isEmpty || 
          punto.categoria.toLowerCase().contains(categoria.toLowerCase());
      
      return dentroDeltaRadio && coincideCategoria;
    }).toList();
  }

  /// Ordena puntos por distancia desde una ubicación
  List<PuntoInteres> ordenarPorDistancia(
    List<PuntoInteres> puntos,
    Ubicacion ubicacion,
  ) {
    puntos.sort((a, b) {
      double distanciaA = a.calcularDistancia(ubicacion.latitud, ubicacion.longitud);
      double distanciaB = b.calcularDistancia(ubicacion.latitud, ubicacion.longitud);
      return distanciaA.compareTo(distanciaB);
    });
    return puntos;
  }

  /// Obtiene información del estado del servicio
  Map<String, dynamic> obtenerEstadoServicio() {
    return {
      'puntos_en_cache': _puntosCache.length,
      'ultima_actualizacion': _ultimaActualizacion?.toIso8601String(),
      'cache_valido': _esCacheValido(),
      'favoritos_count': _favoritos.length,
      'categorias_disponibles': obtenerCategorias().length,
    };
  }
}
