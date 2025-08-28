import 'dart:math' as math;

class Ubicacion {
  final double latitud;
  final double longitud;
  final double? altitud;
  final double? precision;
  final double? velocidad;
  final double? direccion;
  final DateTime timestamp;

  Ubicacion({
    required this.latitud,
    required this.longitud,
    this.altitud,
    this.precision,
    this.velocidad,
    this.direccion,
    required this.timestamp,
  });

  factory Ubicacion.fromJson(Map<String, dynamic> json) {
    return Ubicacion(
      latitud: json['latitud']?.toDouble() ?? 0.0,
      longitud: json['longitud']?.toDouble() ?? 0.0,
      altitud: json['altitud']?.toDouble(),
      precision: json['precision']?.toDouble(),
      velocidad: json['velocidad']?.toDouble(),
      direccion: json['direccion']?.toDouble(),
      timestamp: DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'latitud': latitud,
      'longitud': longitud,
      'altitud': altitud,
      'precision': precision,
      'velocidad': velocidad,
      'direccion': direccion,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  Ubicacion copyWith({
    double? latitud,
    double? longitud,
    double? altitud,
    double? precision,
    double? velocidad,
    double? direccion,
    DateTime? timestamp,
  }) {
    return Ubicacion(
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      altitud: altitud ?? this.altitud,
      precision: precision ?? this.precision,
      velocidad: velocidad ?? this.velocidad,
      direccion: direccion ?? this.direccion,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Ubicacion &&
          runtimeType == other.runtimeType &&
          latitud == other.latitud &&
          longitud == other.longitud &&
          timestamp == other.timestamp;

  @override
  int get hashCode => latitud.hashCode ^ longitud.hashCode ^ timestamp.hashCode;

  @override
  String toString() {
    return 'Ubicacion{latitud: $latitud, longitud: $longitud, precision: $precision, timestamp: $timestamp}';
  }

  // Verifica si la ubicación es válida
  bool get esValida {
    return latitud >= -90 && 
           latitud <= 90 && 
           longitud >= -180 && 
           longitud <= 180;
  }

  // Convierte la ubicación a coordenadas legibles
  String get coordenadasLegibles {
    String latDir = latitud >= 0 ? 'N' : 'S';
    String lonDir = longitud >= 0 ? 'E' : 'W';
    return '${latitud.abs().toStringAsFixed(6)}°$latDir, ${longitud.abs().toStringAsFixed(6)}°$lonDir';
  }

  // Calcula la distancia en kilómetros desde esta ubicación hasta otra ubicación
  double calcularDistanciaHasta(double latitud2, double longitud2) {
    const double radioTierra = 6371; // Radio de la Tierra en kilómetros

    // Convertir grados a radianes
    double lat1Rad = latitud * math.pi / 180;
    double lon1Rad = longitud * math.pi / 180;
    double lat2Rad = latitud2 * math.pi / 180;
    double lon2Rad = longitud2 * math.pi / 180;

    // Diferencias
    double deltaLat = lat2Rad - lat1Rad;
    double deltaLon = lon2Rad - lon1Rad;

    // Fórmula de Haversine
    double a = math.sin(deltaLat / 2) * math.sin(deltaLat / 2) +
        math.cos(lat1Rad) * math.cos(lat2Rad) * 
        math.sin(deltaLon / 2) * math.sin(deltaLon / 2);
    
    double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    
    return radioTierra * c;
  }

  // Calcula la distancia hasta otra ubicación
  double calcularDistanciaHastaUbicacion(Ubicacion otra) {
    return calcularDistanciaHasta(otra.latitud, otra.longitud);
  }
}
