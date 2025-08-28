import 'dart:math' as math;

class PuntoInteres {
  final String id;
  final String nombre;
  final String descripcion;
  final double latitud;
  final double longitud;
  final String categoria;
  final String? imagenUrl;
  final String? telefono;
  final String? direccion;
  final double? rating;
  final bool esFavorito;

  PuntoInteres({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.latitud,
    required this.longitud,
    required this.categoria,
    this.imagenUrl,
    this.telefono,
    this.direccion,
    this.rating,
    this.esFavorito = false,
  });

  factory PuntoInteres.fromJson(Map<String, dynamic> json) {
    return PuntoInteres(
      id: json['id'] ?? '',
      nombre: json['nombre'] ?? '',
      descripcion: json['descripcion'] ?? '',
      latitud: json['latitud']?.toDouble() ?? 0.0,
      longitud: json['longitud']?.toDouble() ?? 0.0,
      categoria: json['categoria'] ?? '',
      imagenUrl: json['imagen_url'],
      telefono: json['telefono'],
      direccion: json['direccion'],
      rating: json['rating']?.toDouble(),
      esFavorito: json['es_favorito'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'descripcion': descripcion,
      'latitud': latitud,
      'longitud': longitud,
      'categoria': categoria,
      'imagen_url': imagenUrl,
      'telefono': telefono,
      'direccion': direccion,
      'rating': rating,
      'es_favorito': esFavorito,
    };
  }

  PuntoInteres copyWith({
    String? id,
    String? nombre,
    String? descripcion,
    double? latitud,
    double? longitud,
    String? categoria,
    String? imagenUrl,
    String? telefono,
    String? direccion,
    double? rating,
    bool? esFavorito,
  }) {
    return PuntoInteres(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      categoria: categoria ?? this.categoria,
      imagenUrl: imagenUrl ?? this.imagenUrl,
      telefono: telefono ?? this.telefono,
      direccion: direccion ?? this.direccion,
      rating: rating ?? this.rating,
      esFavorito: esFavorito ?? this.esFavorito,
    );
  }

  // Calcular distancia desde una ubicación dada
  double calcularDistancia(double lat, double lon) {
    // Implementación simple usando la fórmula de Haversine
    const double radioTierra = 6371; // Radio de la Tierra en km
    
    double dLat = _gradosARadianes(latitud - lat);
    double dLon = _gradosARadianes(longitud - lon);
    
    double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_gradosARadianes(lat)) * math.cos(_gradosARadianes(latitud)) *
        math.sin(dLon / 2) * math.sin(dLon / 2);
    
    double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    
    return radioTierra * c;
  }

  double _gradosARadianes(double grados) {
    return grados * (math.pi / 180);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PuntoInteres &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'PuntoInteres{id: $id, nombre: $nombre, categoria: $categoria, latitud: $latitud, longitud: $longitud}';
  }
}
