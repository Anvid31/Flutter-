import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import '../models/ubicacion.dart';
import '../models/punto_interes.dart';
import 'mapbox_icon_service.dart';

class MapboxService {
  static final MapboxService _instance = MapboxService._internal();
  factory MapboxService() => _instance;
  MapboxService._internal();

  // Token de acceso de Mapbox (debe configurarse)
  String? _accessToken;
  
  // Cache para datos JSON
  Map<String, List<PuntoInteres>> _puntosCache = {};
  
  // Servicio de iconos
  final MapboxIconService _iconService = MapboxIconService();

  /// Configura el token de acceso de Mapbox
  void configurarToken(String token) {
    _accessToken = token;
  }

  /// Configura el token desde las configuraciones de la app
  void configurarTokenDesdeEnv() {
    // Aquí deberías configurar tu token real de Mapbox
    // Por ejemplo, desde variables de entorno o configuración
    // _accessToken = 'YOUR_MAPBOX_ACCESS_TOKEN';
    
    // Para pruebas locales, puedes poner el token directamente:
    // _accessToken = 'pk.eyJ1IjoiZGF2aWQzMTA3IiwiYSI6ImNtZXVkeXY3dTAwMGcwMXM2ZjBvZTV1cGIifQ.YOUR_SECRET_TOKEN';
    
    // O cargar desde assets/config.json
    _cargarTokenDesdeConfig();
  }

  /// Carga el token desde un archivo de configuración
  Future<void> _cargarTokenDesdeConfig() async {
    try {
      final String configString = await rootBundle.loadString('assets/config/mapbox_config.json');
      final Map<String, dynamic> config = json.decode(configString);
      _accessToken = config['mapbox_access_token'];
    } catch (e) {
      print('Error cargando configuración de Mapbox: $e');
      // Fallback - usa un token de demo (limitado)
      _accessToken = null;
    }
  }

  /// Verifica si el token está configurado
  bool get tieneTokenConfigurado => _accessToken != null && _accessToken!.isNotEmpty;

  /// Obtiene la URL de los tiles del mapa
  String obtenerUrlTiles({
    String estilo = 'david3107/cmeudyv7u000g01s6f0oe5upb',
    bool retina = false,
  }) {
    if (!tieneTokenConfigurado) {
      throw Exception('Token de Mapbox no configurado');
    }
    
    String retinaParam = retina ? '@2x' : '';
    
    // Detectar si es un estilo personalizado (contiene usuario/id) o uno predefinido
    if (estilo.contains('/')) {
      // Estilo personalizado: usuario/id
      return 'https://api.mapbox.com/styles/v1/$estilo/tiles/256/{z}/{x}/{y}$retinaParam?access_token=$_accessToken';
    } else {
      // Estilo predefinido de Mapbox
      return 'https://api.mapbox.com/styles/v1/mapbox/$estilo/tiles/256/{z}/{x}/{y}$retinaParam?access_token=$_accessToken';
    }
  }

  /// Obtiene la URL completa del estilo personalizado (formato mapbox://)
  String obtenerUrlEstiloPersonalizado({
    String estilo = 'david3107/cmeudyv7u000g01s6f0oe5upb',
  }) {
    if (!tieneTokenConfigurado) {
      // Si no hay token, usar un estilo público por defecto
      return 'mapbox://styles/mapbox/outdoors-v11';
    }
    
    return 'mapbox://styles/$estilo';
  }

  /// Obtiene la URL del estilo para uso en web o configuración de mapa
  String obtenerUrlEstiloCompleto({
    String estilo = 'david3107/cmeudyv7u000g01s6f0oe5upb',
  }) {
    if (!tieneTokenConfigurado) {
      throw Exception('Token de Mapbox no configurado');
    }
    
    return 'https://api.mapbox.com/styles/v1/$estilo?access_token=$_accessToken';
  }

  /// Obtiene el token de acceso (para uso en el SDK de Mapbox)
  String? get accessToken => _accessToken;

  /// Carga puntos desde archivos JSON en assets
  Future<List<PuntoInteres>> cargarPuntosDesdeJSON(String rutaArchivo) async {
    // Verificar cache primero
    if (_puntosCache.containsKey(rutaArchivo)) {
      return _puntosCache[rutaArchivo]!;
    }

    try {
      String jsonString = await rootBundle.loadString(rutaArchivo);
      List<dynamic> jsonData = json.decode(jsonString);
      
      List<PuntoInteres> puntos = jsonData.map((data) => PuntoInteres.fromJson(data)).toList();
      
      // Guardar en cache
      _puntosCache[rutaArchivo] = puntos;
      
      return puntos;
    } catch (e) {
      throw Exception('Error al cargar puntos desde $rutaArchivo: $e');
    }
  }

  /// Convierte lista de PuntoInteres a formato GeoJSON
  Map<String, dynamic> convertirPuntosAGeoJSON(List<PuntoInteres> puntos, String sourceId) {
    List<Map<String, dynamic>> features = puntos.map((punto) {
      return {
        'type': 'Feature',
        'geometry': {
          'type': 'Point',
          'coordinates': [punto.longitud, punto.latitud], // GeoJSON usa [lon, lat]
        },
        'properties': {
          'id': punto.id,
          'name': punto.nombre,
          'description': punto.descripcion,
          'category': punto.categoria,
          'rating': punto.rating,
          'phone': punto.telefono,
          'address': punto.direccion,
          'isFavorite': punto.esFavorito,
        },
      };
    }).toList();

    return {
      'type': 'FeatureCollection',
      'features': features,
    };
  }

  /// Obtiene configuración de sources para Mapbox desde archivos JSON
  Future<Map<String, Map<String, dynamic>>> obtenerMapboxSources(List<String> rutasJSON) async {
    Map<String, Map<String, dynamic>> sources = {};
    
    for (String ruta in rutasJSON) {
      try {
        List<PuntoInteres> puntos = await cargarPuntosDesdeJSON(ruta);
        String sourceId = _extraerNombreArchivo(ruta);
        
        Map<String, dynamic> geojsonData = convertirPuntosAGeoJSON(puntos, sourceId);
        
        sources[sourceId] = {
          'type': 'geojson',
          'data': geojsonData,
        };
      } catch (e) {
        print('Error al procesar $ruta: $e');
      }
    }
    
    return sources;
  }

  /// Obtiene configuración de layers para Mapbox con iconos personalizados
  Map<String, Map<String, dynamic>> obtenerMapboxLayersConIconos(List<String> sourceIds) {
    Map<String, Map<String, dynamic>> layers = {};
    
    for (String sourceId in sourceIds) {
      // Layer principal con símbolos y colores dinámicos
      layers['${sourceId}_symbols'] = {
        'id': '${sourceId}_symbols',
        'type': 'symbol',
        'source': sourceId,
        'layout': {
          'text-field': _obtenerExpresionTextoCategoria(),
          'text-font': ['Arial Unicode MS Regular'],
          'text-size': [
            'interpolate',
            ['linear'],
            ['zoom'],
            8, 16,   // A zoom 8, texto de 16px
            16, 24,  // A zoom 16, texto de 24px
            20, 32   // A zoom 20, texto de 32px
          ],
          'text-allow-overlap': true,
          'text-ignore-placement': false,
        },
        'paint': {
          'text-color': _obtenerExpresionColorCategoria(),
          'text-halo-color': '#ffffff',
          'text-halo-width': 2,
        },
      };
      
      // Layer para etiquetas de nombres (aparece en zoom alto)
      layers['${sourceId}_labels'] = {
        'id': '${sourceId}_labels',
        'type': 'symbol',
        'source': sourceId,
        'layout': {
          'text-field': ['get', 'name'],
          'text-font': ['Open Sans Regular', 'Arial Unicode MS Regular'],
          'text-size': [
            'interpolate',
            ['linear'],
            ['zoom'],
            12, 0,   // Ocultar en zoom bajo
            14, 10,  // Mostrar desde zoom 14
            20, 14   // Tamaño máximo
          ],
          'text-offset': [0, 2],
          'text-anchor': 'top',
          'text-max-width': 10,
        },
        'paint': {
          'text-color': '#2c3e50',
          'text-halo-color': '#ffffff',
          'text-halo-width': 1,
        },
      };
      
      // Layer de respaldo con círculos (para zoom muy bajo)
      layers['${sourceId}_circles_backup'] = {
        'id': '${sourceId}_circles_backup',
        'type': 'circle',
        'source': sourceId,
        'paint': {
          'circle-radius': [
            'interpolate',
            ['linear'],
            ['zoom'],
            6, 2,
            10, 4,
            14, 0  // Desaparece cuando aparecen los símbolos
          ],
          'circle-color': _obtenerExpresionColorCategoria(),
          'circle-opacity': 0.8,
          'circle-stroke-width': 1,
          'circle-stroke-color': '#ffffff',
        },
      };
    }
    
    return layers;
  }

  /// Obtiene información de iconos disponibles
  Map<String, Map<String, dynamic>> obtenerIconosDisponibles() {
    return _iconService.obtenerInfoIconos();
  }

  /// Obtiene el símbolo para una categoría específica
  String obtenerSimboloCategoria(String categoria) {
    return _iconService.obtenerSimboloCategoria(categoria);
  }

  /// Obtiene el color para una categoría específica
  int obtenerColorCategoria(String categoria) {
    return _iconService.obtenerColorCategoria(categoria);
  }

  /// Obtiene las categorías disponibles
  List<String> obtenerCategoriasDisponibles() {
    return _iconService.obtenerCategoriasDisponibles();
  }

  /// Genera expresión para símbolos de texto basados en categoría
  List<dynamic> _obtenerExpresionTextoCategoria() {
    return _iconService.obtenerExpresionSimboloCategoria();
  }

  /// Genera expresión para colores dinámicos basados en categoría
  List<dynamic> _obtenerExpresionColorCategoria() {
    return _iconService.obtenerExpresionColorCategoria();
  }

  /// Obtiene configuración de layers para Mapbox
  Map<String, Map<String, dynamic>> obtenerMapboxLayers(List<String> sourceIds) {
    Map<String, Map<String, dynamic>> layers = {};
    
    for (String sourceId in sourceIds) {
      // Layer para círculos (puntos)
      layers['${sourceId}_circles'] = {
        'id': '${sourceId}_circles',
        'type': 'circle',
        'source': sourceId,
        'paint': _obtenerEstiloPuntos(),
      };
      
      // Layer para etiquetas
      layers['${sourceId}_labels'] = {
        'id': '${sourceId}_labels',
        'type': 'symbol',
        'source': sourceId,
        'layout': {
          'text-field': ['get', 'name'],
          'text-font': ['Open Sans Regular', 'Arial Unicode MS Regular'],
          'text-size': 12,
          'text-offset': [0, 1.5],
          'text-anchor': 'top',
        },
        'paint': {
          'text-color': '#000000',
          'text-halo-color': '#ffffff',
          'text-halo-width': 1,
        },
      };
    }
    
    return layers;
  }

  /// Obtiene estilo de puntos basado en la categoría
  Map<String, dynamic> _obtenerEstiloPuntos() {
    // Colores por categoría
    Map<String, String> coloresPorCategoria = {
      'restaurante': '#FF6B6B',
      'hospital': '#4ECDC4',
      'gasolinera': '#45B7D1',
      'banco': '#96CEB4',
      'supermercado': '#FFEAA7',
      'escuela': '#DDA0DD',
      'parque': '#98D8C8',
      'museo': '#F7DC6F',
      'hotel': '#FFB6C1',
      'farmacia': '#90EE90',
    };

    List<dynamic> caseExpression = ['case'];
    
    // Agregar condiciones para cada categoría
    for (String categoria in coloresPorCategoria.keys) {
      caseExpression.addAll([
        ['==', ['get', 'category'], categoria],
        coloresPorCategoria[categoria]!,
      ]);
    }
    
    // Color por defecto
    caseExpression.add('#3498db');

    return {
      'circle-radius': [
        'interpolate',
        ['linear'],
        ['zoom'],
        8, 4,
        16, 12
      ],
      'circle-color': caseExpression,
      'circle-opacity': 0.8,
      'circle-stroke-width': 2,
      'circle-stroke-color': '#ffffff',
    };
  }

  /// Carga múltiples archivos JSON y combina los puntos
  Future<List<PuntoInteres>> cargarTodosPuntosDesdeJSON(List<String> rutasJSON) async {
    List<PuntoInteres> todosPuntos = [];
    
    for (String ruta in rutasJSON) {
      try {
        List<PuntoInteres> puntos = await cargarPuntosDesdeJSON(ruta);
        todosPuntos.addAll(puntos);
      } catch (e) {
        print('Error al cargar puntos desde $ruta: $e');
      }
    }
    
    return todosPuntos;
  }

  /// Filtra puntos por categoría
  List<PuntoInteres> filtrarPuntosPorCategoria(List<PuntoInteres> puntos, String categoria) {
    if (categoria.isEmpty) return puntos;
    return puntos.where((punto) => 
      punto.categoria.toLowerCase().contains(categoria.toLowerCase())
    ).toList();
  }

  /// Obtiene puntos dentro de un radio específico
  List<PuntoInteres> obtenerPuntosEnRadio(
    List<PuntoInteres> puntos,
    double latitudCentro,
    double longitudCentro,
    double radioKm,
  ) {
    return puntos.where((punto) {
      double distancia = _calcularDistanciaHaversine(
        latitudCentro,
        longitudCentro,
        punto.latitud,
        punto.longitud,
      );
      return distancia <= radioKm;
    }).toList();
  }

  /// Calcula distancia usando fórmula de Haversine
  double _calcularDistanciaHaversine(double lat1, double lon1, double lat2, double lon2) {
    const double radioTierra = 6371; // Radio de la Tierra en km
    double dLat = _gradosARadianes(lat2 - lat1);
    double dLon = _gradosARadianes(lon2 - lon1);
    
    double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_gradosARadianes(lat1)) * math.cos(_gradosARadianes(lat2)) *
        math.sin(dLon / 2) * math.sin(dLon / 2);
    
    double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return radioTierra * c;
  }

  double _gradosARadianes(double grados) {
    return grados * (math.pi / 180);
  }

  /// Extrae el nombre del archivo sin la extensión
  String _extraerNombreArchivo(String ruta) {
    return ruta.split('/').last.split('.').first;
  }

  /// Obtiene configuración completa para Mapbox (sources + layers)
  Future<Map<String, dynamic>> obtenerConfiguracionMapbox(List<String> rutasJSON) async {
    Map<String, Map<String, dynamic>> sources = await obtenerMapboxSources(rutasJSON);
    Map<String, Map<String, dynamic>> layers = obtenerMapboxLayers(sources.keys.toList());
    
    return {
      'sources': sources,
      'layers': layers,
    };
  }

  /// Geocodificación: convierte dirección a coordenadas
  Future<List<Ubicacion>> geocodificar(String direccion) async {
    if (!tieneTokenConfigurado) {
      throw Exception('Token de Mapbox no configurado para geocodificación');
    }

    try {
      final String url = 'https://api.mapbox.com/geocoding/v5/mapbox.places/${Uri.encodeComponent(direccion)}.json?access_token=$_accessToken&limit=5';
      
      final response = await http.get(Uri.parse(url));
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> features = data['features'] ?? [];
        
        return features.map<Ubicacion>((feature) {
          final List<double> coordinates = List<double>.from(feature['geometry']['coordinates']);
          return Ubicacion(
            latitud: coordinates[1], // Mapbox usa [lon, lat]
            longitud: coordinates[0],
            timestamp: DateTime.now(),
            direccion: feature['place_name'],
          );
        }).toList();
      } else {
        throw Exception('Error en la API de geocodificación: ${response.statusCode}');
      }
    } catch (e) {
      print('Error en geocodificación: $e');
      // Fallback a geocodificación simulada para desarrollo
      await Future.delayed(const Duration(milliseconds: 500));
      return [
        Ubicacion(
          latitud: 7.8939, // Cúcuta por defecto
          longitud: -72.5078,
          timestamp: DateTime.now(),
          direccion: 1241,
        ),
      ];
    }
  }

  /// Geocodificación inversa: convierte coordenadas a dirección
  Future<String> geocodificacionInversa(double latitud, double longitud) async {
    if (!tieneTokenConfigurado) {
      return 'Ubicación: ${latitud.toStringAsFixed(4)}, ${longitud.toStringAsFixed(4)}';
    }

    try {
      final String url = 'https://api.mapbox.com/geocoding/v5/mapbox.places/$longitud,$latitud.json?access_token=$_accessToken';
      
      final response = await http.get(Uri.parse(url));
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> features = data['features'] ?? [];
        
        if (features.isNotEmpty) {
          return features[0]['place_name'] ?? 'Dirección no encontrada';
        }
      }
      
      throw Exception('No se encontró dirección');
    } catch (e) {
      print('Error en geocodificación inversa: $e');
      return 'Dirección aproximada: ${latitud.toStringAsFixed(4)}, ${longitud.toStringAsFixed(4)}';
    }
  }

  /// Busca puntos de interés cercanos usando la API de Mapbox Places
  Future<List<PuntoInteres>> buscarPuntosInteresCercanos(
    double latitud,
    double longitud, {
    String categoria = '',
    double radioKm = 5.0,
    int limite = 50,
  }) async {
    if (!tieneTokenConfigurado) {
      print('Token de Mapbox no configurado, usando datos simulados');
      return _generarPuntosInteresSimulados(latitud, longitud, categoria, limite);
    }

    try {
      // Construir query para categorías específicas
      String query = categoria.isNotEmpty ? categoria : 'restaurant,hospital,gas_station,bank,pharmacy,supermarket';
      
      final String url = 'https://api.mapbox.com/geocoding/v5/mapbox.places/$query.json'
          '?access_token=$_accessToken'
          '&proximity=$longitud,$latitud'
          '&limit=$limite'
          '&radius=${(radioKm * 1000).toInt()}'; // Radio en metros
      
      final response = await http.get(Uri.parse(url));
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> features = data['features'] ?? [];
        
        return features.map<PuntoInteres>((feature) {
          final List<double> coordinates = List<double>.from(feature['geometry']['coordinates']);
          final Map<String, dynamic> properties = feature['properties'] ?? {};
          
          return PuntoInteres(
            id: feature['id'] ?? 'poi_${DateTime.now().millisecondsSinceEpoch}',
            nombre: feature['text'] ?? 'Punto de interés',
            descripcion: feature['place_name'] ?? '',
            latitud: coordinates[1],
            longitud: coordinates[0],
            categoria: _determinarCategoria(feature['place_type'] ?? [], feature['properties']),
            rating: (properties['rating']?.toDouble() ?? 0.0),
            telefono: properties['phone'],
            direccion: feature['place_name'],
          );
        }).toList();
      } else {
        throw Exception('Error en la API de Places: ${response.statusCode}');
      }
    } catch (e) {
      print('Error al buscar puntos de interés: $e');
      // Fallback a datos simulados
      return _generarPuntosInteresSimulados(latitud, longitud, categoria, limite);
    }
  }

  /// Determina la categoría basada en los tipos de lugar de Mapbox
  String _determinarCategoria(List<dynamic> placeTypes, Map<String, dynamic>? properties) {
    // Mapeo de tipos de Mapbox a nuestras categorías
    final Map<String, String> mapeoTipos = {
      'poi.restaurant': 'restaurante',
      'poi.hospital': 'hospital',
      'poi.fuel': 'gasolinera',
      'poi.bank': 'banco',
      'poi.pharmacy': 'farmacia',
      'poi.shopping': 'supermercado',
      'poi.lodging': 'hotel',
      'poi.school': 'escuela',
      'poi.park': 'parque',
      'poi.museum': 'museo',
    };

    for (String tipo in placeTypes.cast<String>()) {
      if (mapeoTipos.containsKey(tipo)) {
        return mapeoTipos[tipo]!;
      }
    }

    // Fallback basado en el nombre o propiedades
    return 'general';
  }

  /// Obtiene rutas entre dos puntos usando la API de Directions
  Future<Map<String, dynamic>> obtenerRuta(
    Ubicacion origen,
    Ubicacion destino, {
    String perfil = 'driving', // driving, walking, cycling
    bool incluirPasos = true,
  }) async {
    if (!tieneTokenConfigurado) {
      print('Token no configurado, usando ruta simulada');
      await Future.delayed(const Duration(milliseconds: 1000));
      return {
        'distancia': 2500.0, // metros
        'duracion': 480.0, // segundos
        'geometria': _generarGeometriaRutaSimulada(origen, destino),
        'pasos': incluirPasos ? _generarPasosRutaSimulados() : [],
      };
    }

    try {
      final String coordenadas = '${origen.longitud},${origen.latitud};${destino.longitud},${destino.latitud}';
      final String url = 'https://api.mapbox.com/directions/v5/mapbox/$perfil/$coordenadas'
          '?access_token=$_accessToken'
          '&geometries=geojson'
          '&steps=${incluirPasos ? 'true' : 'false'}'
          '&overview=full';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> routes = data['routes'] ?? [];
        
        if (routes.isNotEmpty) {
          final Map<String, dynamic> route = routes[0];
          
          return {
            'distancia': route['distance']?.toDouble() ?? 0.0,
            'duracion': route['duration']?.toDouble() ?? 0.0,
            'geometria': route['geometry']['coordinates'] ?? [],
            'pasos': incluirPasos ? _procesarPasosRuta(route['legs']) : [],
          };
        }
      }
      
      throw Exception('No se encontraron rutas');
    } catch (e) {
      print('Error al obtener ruta: $e');
      // Fallback a ruta simulada
      return {
        'distancia': 2500.0,
        'duracion': 480.0,
        'geometria': _generarGeometriaRutaSimulada(origen, destino),
        'pasos': incluirPasos ? _generarPasosRutaSimulados() : [],
      };
    }
  }

  /// Procesa los pasos de la ruta desde la respuesta de la API
  List<Map<String, dynamic>> _procesarPasosRuta(List<dynamic>? legs) {
    if (legs == null || legs.isEmpty) return [];
    
    List<Map<String, dynamic>> pasos = [];
    
    for (var leg in legs) {
      final List<dynamic> steps = leg['steps'] ?? [];
      for (var step in steps) {
        pasos.add({
          'instruccion': step['maneuver']['instruction'] ?? '',
          'distancia': step['distance']?.toDouble() ?? 0.0,
          'duracion': step['duration']?.toDouble() ?? 0.0,
        });
      }
    }
    
    return pasos;
  }

  /// Convierte coordenadas a formato Mapbox
  String coordenadasAMapbox(double latitud, double longitud) {
    return '$longitud,$latitud';
  }

  /// Valida si las coordenadas están dentro de los límites válidos
  bool validarCoordenadas(double latitud, double longitud) {
    return latitud >= -85.0511 && 
           latitud <= 85.0511 && 
           longitud >= -180 && 
           longitud <= 180;
  }

  /// Genera puntos de interés simulados para testing
  List<PuntoInteres> _generarPuntosInteresSimulados(
    double latCentro,
    double lonCentro,
    String categoria,
    int limite,
  ) {
    List<PuntoInteres> puntos = [];
    List<Map<String, dynamic>> tiposLugares = [
      {'nombre': 'Restaurante El Paisa', 'categoria': 'restaurante', 'descripcion': 'Comida típica colombiana'},
      {'nombre': 'Hospital Universitario Erasmo Meoz', 'categoria': 'hospital', 'descripcion': 'Centro médico principal'},
      {'nombre': 'Estación de Servicio Terpel', 'categoria': 'gasolinera', 'descripcion': 'Combustible y servicios'},
      {'nombre': 'Banco de Bogotá', 'categoria': 'banco', 'descripcion': 'Servicios bancarios completos'},
      {'nombre': 'Farmacia Cruz Verde', 'categoria': 'farmacia', 'descripcion': 'Medicamentos y productos de salud'},
      {'nombre': 'Éxito Cúcuta', 'categoria': 'supermercado', 'descripcion': 'Supermercado y centro comercial'},
      {'nombre': 'Hotel Dann Carlton', 'categoria': 'hotel', 'descripcion': 'Hotel ejecutivo centro'},
      {'nombre': 'Universidad Francisco de Paula Santander', 'categoria': 'escuela', 'descripcion': 'Institución educativa superior'},
      {'nombre': 'Parque Santander', 'categoria': 'parque', 'descripcion': 'Parque central de la ciudad'},
      {'nombre': 'Casa de la Cultura', 'categoria': 'museo', 'descripcion': 'Centro cultural y museo local'},
    ];

    for (int i = 0; i < math.min(limite, tiposLugares.length * 2); i++) {
      var tipo = tiposLugares[i % tiposLugares.length];
      
      // Generar coordenadas aleatorias cerca del centro (más realistas para Cúcuta)
      double offsetLat = ((i * 0.003) - 0.015) * (i % 2 == 0 ? 1 : -1);
      double offsetLon = ((i * 0.004) - 0.020) * (i % 3 == 0 ? 1 : -1);
      
      // Asegurar que las coordenadas estén dentro de Cúcuta
      double lat = (latCentro + offsetLat).clamp(7.85, 7.95);
      double lon = (lonCentro + offsetLon).clamp(-72.55, -72.45);
      
      if (categoria.isEmpty || tipo['categoria'].toString().contains(categoria)) {
        puntos.add(PuntoInteres(
          id: 'poi_cucuta_$i',
          nombre: '${tipo['nombre']} ${i > tiposLugares.length ? (i ~/ tiposLugares.length + 1) : ''}',
          descripcion: tipo['descripcion'],
          latitud: lat,
          longitud: lon,
          categoria: tipo['categoria'],
          rating: 3.0 + (i % 5) * 0.4, // Rating entre 3.0 y 4.6
          telefono: '+57 7 ${580 + i}${1000 + (i * 7)}',
          direccion: 'Calle ${10 + i} #${15 + i}-${20 + i}, Cúcuta',
        ));
      }
    }

    return puntos;
  }

  /// Genera geometría de ruta simulada
  List<List<double>> _generarGeometriaRutaSimulada(Ubicacion origen, Ubicacion destino) {
    List<List<double>> coordenadas = [];
    
    int numeroSegmentos = 8;
    for (int i = 0; i <= numeroSegmentos; i++) {
      double t = i / numeroSegmentos;
      
      // Agregar variación para simular calles reales
      double variacion = math.sin(t * math.pi * 2) * 0.001;
      
      double lat = origen.latitud + (destino.latitud - origen.latitud) * t + variacion;
      double lon = origen.longitud + (destino.longitud - origen.longitud) * t + variacion;
      
      coordenadas.add([lon, lat]); // Mapbox usa [longitud, latitud]
    }
    
    return coordenadas;
  }

  /// Genera pasos de navegación simulados
  List<Map<String, dynamic>> _generarPasosRutaSimulados() {
    return [
      {
        'instruccion': 'Dirígete al norte por la Avenida Gran Colombia',
        'distancia': 800.0,
        'duracion': 120.0,
      },
      {
        'instruccion': 'Gira a la derecha en la Calle 13',
        'distancia': 600.0,
        'duracion': 90.0,
      },
      {
        'instruccion': 'Continúa por la Carrera 1E',
        'distancia': 450.0,
        'duracion': 75.0,
      },
      {
        'instruccion': 'Gira a la izquierda en la Avenida Libertadores',
        'distancia': 350.0,
        'duracion': 60.0,
      },
      {
        'instruccion': 'Continúa recto hasta el destino',
        'distancia': 300.0,
        'duracion': 45.0,
      },
    ];
  }

  /// Obtiene estilos de mapa disponibles
  List<Map<String, String>> obtenerEstilosDisponibles() {
    return [
      {
        'id': 'david3107/cmeudyv7u000g01s6f0oe5upb',
        'nombre': 'Estilo Personalizado David',
        'descripcion': 'Estilo personalizado para la región de Cúcuta',
        'tipo': 'personalizado',
      },
      {
        'id': 'streets-v12', 
        'nombre': 'Calles', 
        'descripcion': 'Mapa de calles clásico',
        'tipo': 'predefinido'
      },
      {
        'id': 'outdoors-v12', 
        'nombre': 'Exterior', 
        'descripcion': 'Ideal para actividades al aire libre',
        'tipo': 'predefinido'
      },
      {
        'id': 'light-v11', 
        'nombre': 'Claro', 
        'descripcion': 'Estilo minimalista y claro',
        'tipo': 'predefinido'
      },
      {
        'id': 'dark-v11', 
        'nombre': 'Oscuro', 
        'descripción': 'Estilo oscuro para uso nocturno',
        'tipo': 'predefinido'
      },
      {
        'id': 'satellite-v9', 
        'nombre': 'Satélite', 
        'descripcion': 'Vista satelital',
        'tipo': 'predefinido'
      },
      {
        'id': 'satellite-streets-v12', 
        'nombre': 'Satélite con Calles', 
        'descripcion': 'Combina vista satelital con información de calles',
        'tipo': 'predefinido'
      },
      {
        'id': 'navigation-day-v1', 
        'nombre': 'Navegación Día', 
        'descripcion': 'Optimizado para navegación diurna',
        'tipo': 'predefinido'
      },
      {
        'id': 'navigation-night-v1', 
        'nombre': 'Navegación Noche', 
        'descripcion': 'Optimizado para navegación nocturna',
        'tipo': 'predefinido'
      },
    ];
  }

  /// Obtiene el estilo personalizado por defecto
  Map<String, String> obtenerEstiloPersonalizadoPorDefecto() {
    if (tieneTokenConfigurado) {
      return {
        'id': 'david3107/cmeudyv7u000g01s6f0oe5upb',
        'nombre': 'Estilo Personalizado David',
        'url_completa': 'mapbox://styles/david3107/cmeudyv7u000g01s6f0oe5upb',
        'url_tiles': obtenerUrlTiles(estilo: 'david3107/cmeudyv7u000g01s6f0oe5upb'),
      };
    } else {
      // Fallback a estilo público
      return {
        'id': 'mapbox/outdoors-v12',
        'nombre': 'Outdoors (Público)',
        'url_completa': 'mapbox://styles/mapbox/outdoors-v12',
        'url_tiles': 'https://api.mapbox.com/styles/v1/mapbox/outdoors-v12/tiles/256/{z}/{x}/{y}?access_token=pk.demo',
      };
    }
  }

  /// Verifica la conectividad y validez del token
  Future<bool> verificarToken() async {
    if (!tieneTokenConfigurado) return false;

    try {
      final String url = 'https://api.mapbox.com/tokens/v2?access_token=$_accessToken';
      final response = await http.get(Uri.parse(url));
      return response.statusCode == 200;
    } catch (e) {
      print('Error verificando token: $e');
      return false;
    }
  }

  /// Inicializa el servicio con configuración automática
  Future<void> inicializar() async {
    try {
      // Intentar cargar token desde configuración
      await _cargarTokenDesdeConfig();
      
      // Verificar si el token es válido
      if (tieneTokenConfigurado) {
        bool tokenValido = await verificarToken();
        if (!tokenValido) {
          print('Token de Mapbox inválido o expirado');
          _accessToken = null;
        } else {
          print('Mapbox Service inicializado correctamente');
        }
      } else {
        print('Mapbox Service iniciado sin token (modo offline)');
      }
    } catch (e) {
      print('Error inicializando Mapbox Service: $e');
    }
  }

  /// Crea layers con iconos basados en categoría automáticamente
  Future<Map<String, dynamic>> crearLayersConIconosAutomaticos(List<Map<String, dynamic>> features) async {
    // Agrupar features por categoría
    Map<String, List<Map<String, dynamic>>> featuresPorCategoria = {};
    
    for (var feature in features) {
      String categoria = feature['properties']?['category'] ?? 
                        feature['properties']?['categoria'] ?? 
                        'default';
      
      if (!featuresPorCategoria.containsKey(categoria)) {
        featuresPorCategoria[categoria] = [];
      }
      featuresPorCategoria[categoria]!.add(feature);
    }

    Map<String, dynamic> layers = {};
    
    // Crear un layer por categoría
    for (String categoria in featuresPorCategoria.keys) {
      String sourceId = 'puntos_$categoria';
      String layerId = 'layer_$categoria';
      
      // Crear source GeoJSON para esta categoría
      Map<String, dynamic> geoJsonSource = {
        'type': 'FeatureCollection',
        'features': featuresPorCategoria[categoria]!
      };
      
      // Crear layer con icono específico para la categoría
      Map<String, dynamic> symbolLayer = await _iconService.crearSymbolLayerConIcono(
        layerId: layerId,
        sourceId: sourceId,
        categoria: categoria,
      );
      
      layers['$sourceId\_source'] = {
        'type': 'geojson',
        'data': geoJsonSource,
      };
      
      layers['$layerId\_layer'] = symbolLayer;
    }
    
    return layers;
  }

  /// Configura layers con iconos automáticos en el mapa a partir de datos MongoDB
  Future<void> configurarLayersAutomaticos(dynamic mapboxMap, List<Map<String, dynamic>> geoJsonFeatures) async {
    try {
      // Crear layers agrupados por categoría
      final layers = await crearLayersConIconosAutomaticos(geoJsonFeatures);
      
      // Agregar sources y layers al mapa
      for (String key in layers.keys) {
        if (key.endsWith('_source')) {
          String sourceId = key.replaceAll('_source', '');
          await mapboxMap.style.addSource(sourceId, layers[key]);
        } else if (key.endsWith('_layer')) {
          await mapboxMap.style.addLayer(layers[key]);
        }
      }
      
      print('Layers con iconos automáticos configurados: ${layers.length ~/ 2} categorías');
    } catch (e) {
      print('Error configurando layers automáticos: $e');
    }
  }
}