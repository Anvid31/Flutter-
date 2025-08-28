/// Modelo para documentos GeoJSON almacenados en MongoDB
class GeoJsonDocument {
  final String id;
  final String nombre;
  final String descripcion;
  final String categoria;
  final Map<String, dynamic> geometry;
  final Map<String, dynamic> properties;
  final DateTime fechaCreacion;
  final DateTime fechaActualizacion;
  final bool activo;
  final List<String>? tags;

  GeoJsonDocument({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.categoria,
    required this.geometry,
    required this.properties,
    required this.fechaCreacion,
    required this.fechaActualizacion,
    this.activo = true,
    this.tags,
  });

  /// Crea un GeoJsonDocument desde un documento de MongoDB
  factory GeoJsonDocument.fromMongo(Map<String, dynamic> doc) {
    return GeoJsonDocument(
      id: doc['_id']?.toString() ?? '',
      nombre: doc['nombre'] ?? '',
      descripcion: doc['descripcion'] ?? '',
      categoria: doc['categoria'] ?? 'general',
      geometry: Map<String, dynamic>.from(doc['geometry'] ?? {}),
      properties: Map<String, dynamic>.from(doc['properties'] ?? {}),
      fechaCreacion: doc['fechaCreacion']?.toDate() ?? DateTime.now(),
      fechaActualizacion: doc['fechaActualizacion']?.toDate() ?? DateTime.now(),
      activo: doc['activo'] ?? true,
      tags: doc['tags'] != null ? List<String>.from(doc['tags']) : null,
    );
  }

  /// Convierte a formato para guardar en MongoDB
  Map<String, dynamic> toMongo() {
    return {
      'nombre': nombre,
      'descripcion': descripcion,
      'categoria': categoria,
      'geometry': geometry,
      'properties': properties,
      'fechaCreacion': fechaCreacion,
      'fechaActualizacion': fechaActualizacion,
      'activo': activo,
      'tags': tags,
    };
  }

  /// Convierte a Feature GeoJSON para usar en Mapbox
  Map<String, dynamic> toGeoJsonFeature() {
    return {
      'type': 'Feature',
      'id': id,
      'geometry': geometry,
      'properties': {
        ...properties,
        'id': id,
        'name': nombre,
        'description': descripcion,
        'category': categoria,
        'fechaCreacion': fechaCreacion.toIso8601String(),
        'fechaActualizacion': fechaActualizacion.toIso8601String(),
        'activo': activo,
        'tags': tags,
      },
    };
  }

  /// Convierte a FeatureCollection GeoJSON
  static Map<String, dynamic> toGeoJsonFeatureCollection(List<GeoJsonDocument> documents) {
    return {
      'type': 'FeatureCollection',
      'features': documents.map((doc) => doc.toGeoJsonFeature()).toList(),
    };
  }

  /// Crea una copia con campos actualizados
  GeoJsonDocument copyWith({
    String? id,
    String? nombre,
    String? descripcion,
    String? categoria,
    Map<String, dynamic>? geometry,
    Map<String, dynamic>? properties,
    DateTime? fechaCreacion,
    DateTime? fechaActualizacion,
    bool? activo,
    List<String>? tags,
  }) {
    return GeoJsonDocument(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      categoria: categoria ?? this.categoria,
      geometry: geometry ?? this.geometry,
      properties: properties ?? this.properties,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      activo: activo ?? this.activo,
      tags: tags ?? this.tags,
    );
  }

  @override
  String toString() {
    return 'GeoJsonDocument(id: $id, nombre: $nombre, categoria: $categoria)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GeoJsonDocument && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
