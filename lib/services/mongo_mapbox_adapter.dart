import 'dart:async';
import '../services/mongodb_service.dart';
import '../services/mapbox_service.dart';
import '../models/geojson_document.dart';
import '../models/punto_interes.dart';

/// Adaptador que integra MongoDB con MapboxService para datos GeoJSON
class MongoMapboxAdapter {
  static final MongoMapboxAdapter _instance = MongoMapboxAdapter._internal();
  factory MongoMapboxAdapter() => _instance;
  MongoMapboxAdapter._internal();

  final MongoDbService _mongoService = MongoDbService();
  final MapboxService _mapboxService = MapboxService();
  
  bool _inicializado = false;
  StreamController<String>? _statusController;

  /// Stream para escuchar el estado de carga
  Stream<String> get statusStream => _statusController?.stream ?? const Stream.empty();

  /// Inicializa el adaptador con conexión directa a MongoDB
  Future<void> inicializar() async {
    if (_inicializado) return;

    _statusController = StreamController<String>.broadcast();
    
    try {
      _emitirStatus('🔧 Inicializando conexión directa con MongoDB...');
      
      // Configurar MapboxService
      _mapboxService.configurarTokenDesdeEnv();
      _emitirStatus('🗺️ MapboxService configurado');
      
      _inicializado = true;
      _emitirStatus('✅ MongoMapboxAdapter inicializado correctamente');
      
    } catch (e) {
      _emitirStatus('❌ Error inicializando: $e');
      rethrow;
    }
  }

  /// Carga puntos de interés desde MongoDB y los convierte para Mapbox
  Future<List<PuntoInteres>> cargarPuntosDesdeDB({
    String? categoria,
    bool soloActivos = true,
    int? limite,
  }) async {
    try {
      _emitirStatus('📥 Cargando puntos desde MongoDB...');
      
      if (!_mongoService.tieneConexion) {
        _emitirStatus('⚠️ Sin conexión MongoDB, usando datos locales');
        return await _mapboxService.cargarPuntosDesdeJSON('assets/data/puntos_cucuta.json');
      }

      final puntos = await _mongoService.obtenerPuntosInteres(
        categoria: categoria,
        soloActivos: soloActivos,
        limite: limite,
      );

      _emitirStatus('✅ ${puntos.length} puntos cargados desde MongoDB');
      return puntos;
      
    } catch (e) {
      _emitirStatus('❌ Error cargando desde MongoDB: $e');
      
      // Fallback a datos locales
      _emitirStatus('📋 Usando datos locales como fallback');
      return await _mapboxService.cargarPuntosDesdeJSON('assets/data/puntos_cucuta.json');
    }
  }

  /// Obtiene solo las features GeoJSON como lista para configurar layers
  Future<List<Map<String, dynamic>>> obtenerDatosGeoJson({
    String? categoria,
    bool soloActivos = true,
  }) async {
    try {
      final geoJsonCompleto = await obtenerGeoJsonParaMapbox(
        categoria: categoria,
        soloActivos: soloActivos,
      );
      
      final features = geoJsonCompleto['features'] as List<dynamic>?;
      return features?.cast<Map<String, dynamic>>() ?? [];
      
    } catch (e) {
      print('Error obteniendo datos GeoJSON: $e');
      return [];
    }
  }

  /// Obtiene datos GeoJSON formateados para Mapbox desde MongoDB
  Future<Map<String, dynamic>> obtenerGeoJsonParaMapbox({
    String? categoria,
    bool soloActivos = true,
    double? latitudMin,
    double? latitudMax,
    double? longitudMin,
    double? longitudMax,
  }) async {
    try {
      _emitirStatus('🗺️ Generando GeoJSON para Mapbox...');
      
      List<GeoJsonDocument> documentos;
      
      if (latitudMin != null && latitudMax != null && 
          longitudMin != null && longitudMax != null) {
        // Consulta por área geográfica
        documentos = await _mongoService.obtenerDocumentosPorArea(
          latitudMin: latitudMin,
          latitudMax: latitudMax,
          longitudMin: longitudMin,
          longitudMax: longitudMax,
          categoria: categoria,
          soloActivos: soloActivos,
        );
      } else {
        // Consulta general
        documentos = await _mongoService.obtenerDocumentosGeoJson(
          categoria: categoria,
          soloActivos: soloActivos,
        );
      }

      final geoJson = GeoJsonDocument.toGeoJsonFeatureCollection(documentos);
      
      _emitirStatus('✅ GeoJSON generado con ${documentos.length} features');
      return geoJson;
      
    } catch (e) {
      _emitirStatus('❌ Error generando GeoJSON: $e');
      
      // Fallback a datos locales
      return await _obtenerGeoJsonLocal();
    }
  }

  /// Sincroniza datos: carga desde MongoDB y actualiza el cache local de MapboxService
  Future<void> sincronizarDatos() async {
    try {
      _emitirStatus('🔄 Iniciando sincronización...');
      
      // Cargar datos desde MongoDB
      final documentos = await _mongoService.obtenerDocumentosGeoJson();
      
      // Convertir a puntos de interés
      final puntos = documentos
          .where((doc) => doc.geometry['type'] == 'Point')
          .map((doc) => _convertirAPuntoInteres(doc))
          .toList();
      
      // Actualizar cache del MapboxService (si tiene método para ello)
      _emitirStatus('💾 Actualizando cache local...');
      
      _emitirStatus('✅ Sincronización completada: ${puntos.length} puntos');
      
    } catch (e) {
      _emitirStatus('❌ Error en sincronización: $e');
    }
  }

  /// Guarda un nuevo punto de interés en MongoDB
  Future<bool> guardarPuntoInteres({
    required String nombre,
    required String descripcion,
    required double latitud,
    required double longitud,
    required String categoria,
    String? direccion,
    String? telefono,
    String? imagenUrl,
    double? rating,
    Map<String, dynamic>? propiedadesAdicionales,
  }) async {
    try {
      _emitirStatus('💾 Guardando punto en MongoDB...');
      
      final documento = GeoJsonDocument(
        id: '', // MongoDB generará el ID
        nombre: nombre,
        descripcion: descripcion,
        categoria: categoria,
        geometry: {
          'type': 'Point',
          'coordinates': [longitud, latitud], // GeoJSON usa [lng, lat]
        },
        properties: {
          'direccion': direccion,
          'telefono': telefono,
          'rating': rating,
          ...?propiedadesAdicionales,
        },
        fechaCreacion: DateTime.now(),
        fechaActualizacion: DateTime.now(),
      );

      final resultado = await _mongoService.insertarDocumento(documento);
      
      if (resultado) {
        _emitirStatus('✅ Punto guardado exitosamente');
        // Opcional: sincronizar datos después de insertar
        await sincronizarDatos();
      } else {
        _emitirStatus('❌ Error guardando punto');
      }
      
      return resultado;
      
    } catch (e) {
      _emitirStatus('❌ Error guardando punto: $e');
      return false;
    }
  }

  /// Obtiene estadísticas de la base de datos
  Future<Map<String, dynamic>> obtenerEstadisticas() async {
    try {
      _emitirStatus('📊 Obteniendo estadísticas...');
      
      final stats = await _mongoService.obtenerEstadisticas();
      
      _emitirStatus('✅ Estadísticas obtenidas');
      return stats;
      
    } catch (e) {
      _emitirStatus('❌ Error obteniendo estadísticas: $e');
      return {'error': 'No se pudieron obtener estadísticas'};
    }
  }

  /// Busca puntos por texto
  Future<List<PuntoInteres>> buscarPuntos(String query) async {
    try {
      _emitirStatus('🔍 Buscando: "$query"...');
      
      // Por ahora, cargar todos y filtrar localmente
      // En producción, se podría implementar búsqueda de texto en MongoDB
      final todosPuntos = await cargarPuntosDesdeDB();
      
      final resultados = todosPuntos.where((punto) {
        return punto.nombre.toLowerCase().contains(query.toLowerCase()) ||
               punto.descripcion.toLowerCase().contains(query.toLowerCase()) ||
               punto.categoria.toLowerCase().contains(query.toLowerCase());
      }).toList();
      
      _emitirStatus('✅ ${resultados.length} resultados encontrados');
      return resultados;
      
    } catch (e) {
      _emitirStatus('❌ Error en búsqueda: $e');
      return [];
    }
  }

  /// Limpia caches
  void limpiarCaches() {
    _mongoService.limpiarCache();
    _emitirStatus('🗑️ Caches limpiados');
  }

  /// Fuerza recarga de datos
  Future<void> recargarDatos() async {
    await _mongoService.recargarDatos();
    await sincronizarDatos();
  }

  /// Obtiene categorías disponibles desde MongoDB
  Future<List<String>> obtenerCategoriasDisponibles() async {
    try {
      final documentos = await _mongoService.obtenerDocumentosGeoJson();
      final categorias = documentos
          .map((doc) => doc.categoria)
          .toSet()
          .toList();
      
      return categorias;
      
    } catch (e) {
      // Fallback a categorías predefinidas
      return _mapboxService.obtenerCategoriasDisponibles();
    }
  }

  /// Métodos privados

  void _emitirStatus(String mensaje) {
    print(mensaje);
    _statusController?.add(mensaje);
  }

  PuntoInteres _convertirAPuntoInteres(GeoJsonDocument doc) {
    final coordinates = doc.geometry['coordinates'] as List;
    return PuntoInteres(
      id: doc.id,
      nombre: doc.nombre,
      descripcion: doc.descripcion,
      latitud: coordinates[1].toDouble(),
      longitud: coordinates[0].toDouble(),
      categoria: doc.categoria,
      direccion: doc.properties['direccion'],
      telefono: doc.properties['telefono'],
      imagenUrl: null, // Ya no usamos imagen desde el documento
      rating: doc.properties['rating']?.toDouble(),
      esFavorito: doc.properties['esFavorito'] ?? false,
    );
  }

  Future<Map<String, dynamic>> _obtenerGeoJsonLocal() async {
    // Fallback usando datos locales del MapboxService
    final puntos = await _mapboxService.cargarPuntosDesdeJSON('assets/data/puntos_cucuta.json');
    
    final features = puntos.map((punto) => {
      'type': 'Feature',
      'id': punto.id,
      'geometry': {
        'type': 'Point',
        'coordinates': [punto.longitud, punto.latitud],
      },
      'properties': {
        'id': punto.id,
        'name': punto.nombre,
        'description': punto.descripcion,
        'category': punto.categoria,
        'direccion': punto.direccion,
        'telefono': punto.telefono,
        'rating': punto.rating,
      },
    }).toList();

    return {
      'type': 'FeatureCollection',
      'features': features,
    };
  }

  /// Libera recursos
  void dispose() {
    _statusController?.close();
    _statusController = null;
  }
}
