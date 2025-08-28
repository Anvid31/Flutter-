import 'dart:convert';
import '../models/punto_interes.dart';

class GeoJsonUtils {
  /// Convierte una lista de puntos de interés a formato GeoJSON
  static Map<String, dynamic> puntosAGeoJson(List<PuntoInteres> puntos) {
    final features = puntos.map((punto) => _puntoAFeature(punto)).toList();
    
    return {
      "type": "FeatureCollection",
      "features": features,
    };
  }

  /// Convierte un punto individual a una Feature de GeoJSON
  static Map<String, dynamic> _puntoAFeature(PuntoInteres punto) {
    return {
      "type": "Feature",
      "id": punto.id,
      "geometry": {
        "type": "Point",
        "coordinates": [punto.longitud, punto.latitud],
      },
      "properties": {
        "id": punto.id,
        "nombre": punto.nombre,
        "descripcion": punto.descripcion,
        "categoria": punto.categoria,
        "telefono": punto.telefono ?? "",
        "direccion": punto.direccion ?? "",
        "rating": punto.rating ?? 0.0,
        "es_favorito": punto.esFavorito,
        "icono": _obtenerIconoParaCategoria(punto.categoria),
        "color": _obtenerColorParaCategoria(punto.categoria),
      },
    };
  }

  /// Filtra puntos por categoría en un GeoJSON existente
  static Map<String, dynamic> filtrarGeoJsonPorCategoria(
    Map<String, dynamic> geoJson, 
    String categoria
  ) {
    final features = (geoJson['features'] as List)
        .where((feature) => feature['properties']['categoria'] == categoria)
        .toList();
    
    return {
      "type": "FeatureCollection",
      "features": features,
    };
  }

  /// Busca puntos por término en un GeoJSON
  static Map<String, dynamic> buscarEnGeoJson(
    Map<String, dynamic> geoJson, 
    String termino
  ) {
    final terminoLower = termino.toLowerCase();
    final features = (geoJson['features'] as List)
        .where((feature) {
          final props = feature['properties'];
          return props['nombre'].toString().toLowerCase().contains(terminoLower) ||
                 props['descripcion'].toString().toLowerCase().contains(terminoLower) ||
                 props['categoria'].toString().toLowerCase().contains(terminoLower);
        })
        .toList();
    
    return {
      "type": "FeatureCollection",
      "features": features,
    };
  }

  /// Obtiene el icono Material Design para una categoría
  static String _obtenerIconoParaCategoria(String categoria) {
    switch (categoria.toLowerCase()) {
      case 'restaurante':
        return 'restaurant';
      case 'gasolinera':
        return 'local_gas_station';
      case 'hospital':
        return 'local_hospital';
      case 'banco':
        return 'account_balance';
      case 'farmacia':
        return 'local_pharmacy';
      case 'supermercado':
        return 'shopping_cart';
      case 'hotel':
        return 'hotel';
      case 'escuela':
        return 'school';
      case 'parque':
        return 'park';
      case 'museo':
        return 'museum';
      default:
        return 'place';
    }
  }

  /// Obtiene el color hexadecimal para una categoría
  static String _obtenerColorParaCategoria(String categoria) {
    const colores = {
      'restaurante': '#FF6B35',
      'gasolinera': '#4CAF50',
      'hospital': '#F44336',
      'banco': '#2196F3',
      'farmacia': '#9C27B0',
      'supermercado': '#FF9800',
      'hotel': '#795548',
      'escuela': '#607D8B',
      'parque': '#8BC34A',
      'museo': '#E91E63',
    };
    
    return colores[categoria.toLowerCase()] ?? '#2196F3';
  }

  /// Crea un GeoJSON para la ubicación del usuario
  static Map<String, dynamic> ubicacionUsuarioAGeoJson(double lat, double lng) {
    return {
      "type": "FeatureCollection",
      "features": [
        {
          "type": "Feature",
          "id": "user_location",
          "geometry": {
            "type": "Point",
            "coordinates": [lng, lat],
          },
          "properties": {
            "id": "user_location",
            "nombre": "Tu ubicación",
            "descripcion": "Ubicación GPS actual",
            "categoria": "usuario",
            "icono": "my_location",
            "color": "#1976D2",
          },
        }
      ],
    };
  }

  /// Convierte GeoJSON a string para usar con Mapbox
  static String geoJsonAString(Map<String, dynamic> geoJson) {
    return jsonEncode(geoJson);
  }

  /// Obtiene los bounds (límites) de un GeoJSON
  static Map<String, double> obtenerBoundsGeoJson(Map<String, dynamic> geoJson) {
    final features = geoJson['features'] as List;
    if (features.isEmpty) {
      return {
        'minLng': -72.52,
        'minLat': 7.88,
        'maxLng': -72.49,
        'maxLat': 7.92,
      };
    }

    double minLng = double.infinity;
    double minLat = double.infinity;
    double maxLng = double.negativeInfinity;
    double maxLat = double.negativeInfinity;

    for (final feature in features) {
      final coords = feature['geometry']['coordinates'] as List;
      final lng = coords[0] as double;
      final lat = coords[1] as double;

      minLng = minLng > lng ? lng : minLng;
      maxLng = maxLng < lng ? lng : maxLng;
      minLat = minLat > lat ? lat : minLat;
      maxLat = maxLat < lat ? lat : maxLat;
    }

    return {
      'minLng': minLng,
      'minLat': minLat,
      'maxLng': maxLng,
      'maxLat': maxLat,
    };
  }
}
