import 'dart:async';
import 'package:mongo_dart/mongo_dart.dart';
import '../models/geojson_document.dart';
import '../models/punto_interes.dart';

/// Servicio para conectar con MongoDB y manejar datos GeoJSON
class MongoDbService {
  static final MongoDbService _instance = MongoDbService._internal();
  factory MongoDbService() => _instance;
  MongoDbService._internal();

  // Configuración de conexión
  static const String _connectionString = 'mongodb+srv://mendozadiazjuandavid:NIRBvYlJsLPJ605v@cluster0.i4bvy.mongodb.net/geolocalization_flutter?retryWrites=true&w=majority';
  static const String _databaseName = 'geolocalization_flutter';
  static const String _collectionName = 'geojsons';
  
  Db? _database;
  DbCollection? _collection;
  bool _isConnected = false;
  
  // Cache local
  List<GeoJsonDocument> _documentsCache = [];
  DateTime? _lastCacheUpdate;
  static const Duration _cacheExpiration = Duration(minutes: 15);

  /// Inicializa la conexión a MongoDB
  Future<bool> inicializarConexion() async {
    try {
      if (_isConnected && _database != null) {
        print('✅ Ya existe conexión activa con MongoDB');
        return true;
      }

      print('🔄 Conectando a MongoDB...');
      
      _database = Db(_connectionString);
      await _database!.open();
      
      _collection = _database!.collection(_collectionName);
      _isConnected = true;
      
      // Crear índices si no existen
      await _crearIndices();
      
      print('✅ Conexión establecida con MongoDB Atlas');
      return true;
      
    } catch (e) {
      print('❌ Error conectando a MongoDB: $e');
      _isConnected = false;
      return false;
    }
  }

  /// Cierra la conexión a MongoDB
  Future<void> cerrarConexion() async {
    try {
      if (_database != null && _isConnected) {
        await _database!.close();
        _isConnected = false;
        print('🔒 Conexión MongoDB cerrada');
      }
    } catch (e) {
      print('❌ Error cerrando conexión: $e');
    }
  }

  /// Verifica si hay conexión disponible
  bool get tieneConexion => _isConnected && _database != null;

  /// Obtiene todos los documentos GeoJSON desde MongoDB
  Future<List<GeoJsonDocument>> obtenerDocumentosGeoJson({
    String? categoria,
    bool soloActivos = true,
    int? limite,
  }) async {
    try {
      // Verificar cache primero
      if (_esValidoCache() && categoria == null && soloActivos) {
        print('📋 Datos obtenidos desde cache local');
        return _documentsCache;
      }

      // Asegurar conexión
      if (!await _asegurarConexion()) {
        return _obtenerDatosFallback();
      }

      print('🌐 Obteniendo datos desde MongoDB...');
      
      // Construir filtro
      Map<String, dynamic> filtro = {};
      if (soloActivos) filtro['activo'] = true;
      if (categoria != null) filtro['categoria'] = categoria;

      // Realizar consulta
      var cursor = _collection!.find(where.raw(filtro));
      
      if (limite != null) {
        cursor = cursor.take(limite);
      }

      final List<Map<String, dynamic>> documents = await cursor.toList();
      
      final List<GeoJsonDocument> geoJsonDocs = documents
          .map((doc) => GeoJsonDocument.fromMongo(doc))
          .toList();

      // Actualizar cache si es consulta completa
      if (categoria == null && soloActivos) {
        _documentsCache = geoJsonDocs;
        _lastCacheUpdate = DateTime.now();
      }

      print('✅ ${geoJsonDocs.length} documentos obtenidos desde MongoDB');
      return geoJsonDocs;
        
    } catch (e) {
      print('❌ Error obteniendo datos de MongoDB: $e');
      return _obtenerDatosFallback();
    }
  }

  /// Convierte documentos GeoJSON a puntos de interés
  Future<List<PuntoInteres>> obtenerPuntosInteres({
    String? categoria,
    bool soloActivos = true,
    int? limite,
  }) async {
    try {
      final documentos = await obtenerDocumentosGeoJson(
        categoria: categoria,
        soloActivos: soloActivos,
        limite: limite,
      );

      return documentos
          .where((doc) => doc.geometry['type'] == 'Point')
          .map((doc) => _convertirAPuntoInteres(doc))
          .toList();
          
    } catch (e) {
      print('❌ Error convirtiendo a puntos de interés: $e');
      return [];
    }
  }

  /// Obtiene documentos por área geográfica (bounding box)
  Future<List<GeoJsonDocument>> obtenerDocumentosPorArea({
    required double latitudMin,
    required double latitudMax,
    required double longitudMin,
    required double longitudMax,
    String? categoria,
    bool soloActivos = true,
  }) async {
    try {
      if (!await _asegurarConexion()) {
        return [];
      }

      // Construir filtro geoespacial para mongo_dart
      final filtroBase = <String, dynamic>{};
      if (soloActivos) filtroBase['activo'] = true;
      if (categoria != null) filtroBase['categoria'] = categoria;

      // Filtro geoespacial usando $geoWithin y $box
      final filtroGeo = where
          .raw(filtroBase)
          .raw({
        'geometry': {
          '\$geoWithin': {
            '\$box': [
              [longitudMin, latitudMin], // esquina inferior izquierda
              [longitudMax, latitudMax], // esquina superior derecha
            ]
          }
        }
      });

      final documents = await _collection!.find(filtroGeo).toList();
      
      return documents
          .map((doc) => GeoJsonDocument.fromMongo(doc))
          .toList();
      
    } catch (e) {
      print('❌ Error en consulta por área: $e');
      return [];
    }
  }

  /// Inserta un nuevo documento GeoJSON
  Future<bool> insertarDocumento(GeoJsonDocument documento) async {
    try {
      if (!await _asegurarConexion()) {
        return false;
      }

      final documentoMongo = documento.toMongo();
      documentoMongo['fechaCreacion'] = DateTime.now();
      documentoMongo['fechaActualizacion'] = DateTime.now();

      final result = await _collection!.insertOne(documentoMongo);
      
      if (result.isSuccess) {
        print('✅ Documento insertado correctamente');
        _invalidarCache();
        return true;
      } else {
        throw Exception('Error en inserción: ${result.errmsg}');
      }
      
    } catch (e) {
      print('❌ Error insertando documento: $e');
      return false;
    }
  }

  /// Actualiza un documento existente
  Future<bool> actualizarDocumento(String id, GeoJsonDocument documento) async {
    try {
      if (!await _asegurarConexion()) {
        return false;
      }

      final objectId = ObjectId.tryParse(id);
      if (objectId == null) {
        throw Exception('ID de documento inválido: $id');
      }

      final documentoActualizado = documento.toMongo();
      documentoActualizado['fechaActualizacion'] = DateTime.now();

      final result = await _collection!.updateOne(
        where.id(objectId),
        modify.set('nombre', documentoActualizado['nombre'])
              .set('descripcion', documentoActualizado['descripcion'])
              .set('categoria', documentoActualizado['categoria'])
              .set('geometry', documentoActualizado['geometry'])
              .set('properties', documentoActualizado['properties'])
              .set('fechaActualizacion', documentoActualizado['fechaActualizacion'])
              .set('activo', documentoActualizado['activo'])
              .set('tags', documentoActualizado['tags']),
      );

      if (result.isSuccess) {
        print('✅ Documento actualizado correctamente');
        _invalidarCache();
        return true;
      } else {
        throw Exception('Error en actualización: ${result.errmsg}');
      }
      
    } catch (e) {
      print('❌ Error actualizando documento: $e');
      return false;
    }
  }

  /// Elimina un documento (soft delete)
  Future<bool> eliminarDocumento(String id) async {
    try {
      if (!await _asegurarConexion()) {
        return false;
      }

      final objectId = ObjectId.tryParse(id);
      if (objectId == null) {
        throw Exception('ID de documento inválido: $id');
      }

      final result = await _collection!.updateOne(
        where.id(objectId),
        modify.set('activo', false)
              .set('fechaActualizacion', DateTime.now()),
      );

      if (result.isSuccess) {
        print('✅ Documento eliminado correctamente');
        _invalidarCache();
        return true;
      } else {
        throw Exception('Error en eliminación: ${result.errmsg}');
      }
      
    } catch (e) {
      print('❌ Error eliminando documento: $e');
      return false;
    }
  }

  /// Obtiene estadísticas de la colección
  Future<Map<String, dynamic>> obtenerEstadisticas() async {
    try {
      if (!await _asegurarConexion()) {
        return {'error': 'Sin conexión a MongoDB'};
      }

      // Contar documentos totales
      final totalActivos = await _collection!.count({'activo': true});
      final totalInactivos = await _collection!.count({'activo': false});

      // Agrupar por categoría
      final pipeline = [
        {
          '\$match': {'activo': true}
        },
        {
          '\$group': {
            '_id': '\$categoria',
            'count': {'\$sum': 1}
          }
        },
        {
          '\$sort': {'count': -1}
        }
      ];

      final categoriasResult = await _collection!.aggregateToStream(pipeline).toList();

      return {
        'totalActivos': totalActivos,
        'totalInactivos': totalInactivos,
        'total': totalActivos + totalInactivos,
        'porCategoria': categoriasResult,
        'ultimaActualizacion': _lastCacheUpdate?.toIso8601String(),
        'cacheValido': _esValidoCache(),
        'conexionActiva': _isConnected,
      };
      
    } catch (e) {
      return {'error': 'Error obteniendo estadísticas: $e'};
    }
  }

  /// Convierte GeoJsonDocument a PuntoInteres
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
      rating: doc.properties['calificacion']?.toDouble(),
      esFavorito: doc.properties['esFavorito'] ?? false,
    );
  }

  /// Verifica si el cache es válido
  bool _esValidoCache() {
    if (_lastCacheUpdate == null || _documentsCache.isEmpty) return false;
    return DateTime.now().difference(_lastCacheUpdate!) < _cacheExpiration;
  }

  /// Invalida el cache
  void _invalidarCache() {
    _lastCacheUpdate = null;
    _documentsCache.clear();
  }

  /// Limpia el cache
  void limpiarCache() {
    _invalidarCache();
    print('🗑️ Cache de MongoDB limpiado');
  }

  /// Fuerza la recarga de datos
  Future<void> recargarDatos() async {
    _invalidarCache();
    await obtenerDocumentosGeoJson();
  }

  /// Obtiene documentos cerca de un punto específico
  Future<List<GeoJsonDocument>> obtenerDocumentosCercanos({
    required double latitud,
    required double longitud,
    required double radioKm,
    String? categoria,
    bool soloActivos = true,
    int? limite,
  }) async {
    try {
      if (!await _asegurarConexion()) {
        return [];
      }

      final filtroBase = <String, dynamic>{};
      if (soloActivos) filtroBase['activo'] = true;
      if (categoria != null) filtroBase['categoria'] = categoria;

      // Convertir radio de km a metros para MongoDB
      final radioMetros = radioKm * 1000;

      // Filtro geoespacial usando $near
      final filtroGeo = where
          .raw(filtroBase)
          .raw({
        'geometry': {
          '\$near': {
            '\$geometry': {
              'type': 'Point',
              'coordinates': [longitud, latitud]
            },
            '\$maxDistance': radioMetros
          }
        }
      });

      var cursor = _collection!.find(filtroGeo);
      if (limite != null) {
        cursor = cursor.take(limite);
      }

      final documents = await cursor.toList();
      
      return documents
          .map((doc) => GeoJsonDocument.fromMongo(doc))
          .toList();
      
    } catch (e) {
      print('❌ Error en consulta por cercanía: $e');
      return [];
    }
  }

  /// Asegura que hay conexión activa
  Future<bool> _asegurarConexion() async {
    if (!_isConnected || _database == null) {
      return await inicializarConexion();
    }
    return true;
  }

  /// Crea índices necesarios para consultas optimizadas
  Future<void> _crearIndices() async {
    try {
      // Índice geoespacial 2dsphere para consultas de ubicación
      await _collection!.createIndex(keys: {'geometry': '2dsphere'});
      
      // Índices para consultas frecuentes
      await _collection!.createIndex(key: 'categoria');
      await _collection!.createIndex(key: 'activo');
      await _collection!.createIndex(keys: {'fechaCreacion': -1});
      
      print('✅ Índices MongoDB creados');
    } catch (e) {
      print('⚠️ Error creando índices (pueden existir): $e');
    }
  }

  /// Datos de fallback cuando no hay conexión
  List<GeoJsonDocument> _obtenerDatosFallback() {
    // Retornar cache si existe
    if (_documentsCache.isNotEmpty) {
      print('📋 Usando datos de cache como fallback');
      return _documentsCache;
    }
    
    // Retornar datos de ejemplo mínimos
    return [
      GeoJsonDocument(
        id: 'fallback_1',
        nombre: 'Sin conexión - Datos locales',
        descripcion: 'No se pudo conectar a MongoDB',
        categoria: 'general',
        geometry: {
          'type': 'Point',
          'coordinates': [-72.5078, 7.8939]
        },
        properties: {
          'direccion': 'Cúcuta, Colombia',
          'estado': 'fallback',
        },
        fechaCreacion: DateTime.now(),
        fechaActualizacion: DateTime.now(),
      ),
    ];
  }

  /// Prueba la conexión con ping
  Future<bool> probarConexion() async {
    try {
      if (!await _asegurarConexion()) {
        return false;
      }

      // Hacer un ping simple usando isConnected
      final isConnected = _database!.isConnected;
      
      print(isConnected ? '✅ Ping MongoDB exitoso' : '❌ Ping MongoDB falló');
      return isConnected;
      
    } catch (e) {
      print('❌ Error en ping MongoDB: $e');
      return false;
    }
  }

  /// Obtiene información de conexión
  Map<String, dynamic> get infoConexion => {
    'conectado': _isConnected,
    'baseDatos': _databaseName,
    'coleccion': _collectionName,
    'cacheItems': _documentsCache.length,
    'ultimoCache': _lastCacheUpdate?.toIso8601String(),
    'cacheValido': _esValidoCache(),
  };
}
