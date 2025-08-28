import 'package:flutter/material.dart';
import '../services/mapbox_service.dart';
import '../models/punto_interes.dart';

/// Ejemplo de uso del MapboxService actualizado para cargar puntos JSON como sources y layers
class EjemploUsoMapboxService {
  final MapboxService _mapboxService = MapboxService();

  /// Inicializa el servicio con token y carga puntos
  Future<void> inicializarServicio() async {
    // 1. Configurar token de Mapbox (reemplaza con tu token real)
    _mapboxService.configurarToken('TU_TOKEN_MAPBOX_AQUI');
    
    // 2. Definir rutas de archivos JSON en assets
    List<String> rutasJSON = [
      'assets/data/puntos_cucuta.json',
      'assets/data/puntos_interes.json',
    ];
    
    // 3. Cargar puntos desde JSON y obtener configuración para Mapbox
    Map<String, dynamic> configuracionMapbox = await _mapboxService.obtenerConfiguracionMapbox(rutasJSON);
    
    // La configuración contiene:
    // - sources: Map con los datos GeoJSON organizados por archivo
    // - layers: Map con los layers de círculos y etiquetas para cada source
    
    print('Sources configurados: ${configuracionMapbox['sources'].keys}');
    print('Layers configurados: ${configuracionMapbox['layers'].keys}');
    
    // 4. También puedes obtener todos los puntos como lista
    List<PuntoInteres> todosPuntos = await _mapboxService.cargarTodosPuntosDesdeJSON(rutasJSON);
    print('Total de puntos cargados: ${todosPuntos.length}');
  }

  /// Ejemplo de cómo agregar sources y layers al mapa de Mapbox
  Future<Map<String, dynamic>> configurarMapaConPuntos() async {
    // Rutas de tus archivos JSON
    List<String> rutasJSON = [
      'assets/data/puntos_cucuta.json',
      'assets/data/puntos_interes.json',
    ];
    
    // Obtener configuración completa
    Map<String, dynamic> config = await _mapboxService.obtenerConfiguracionMapbox(rutasJSON);
    
    // Los sources estarán con estos IDs:
    // - "puntos_cucuta" (del archivo puntos_cucuta.json)
    // - "puntos_interes" (del archivo puntos_interes.json)
    
    // Los layers estarán con estos IDs:
    // - "puntos_cucuta_circles" y "puntos_cucuta_labels"
    // - "puntos_interes_circles" y "puntos_interes_labels"
    
    return config;
  }

  /// Ejemplo de filtrado de puntos
  Future<void> filtrarPuntos() async {
    // Cargar todos los puntos
    List<String> rutasJSON = [
      'assets/data/puntos_cucuta.json',
      'assets/data/puntos_interes.json',
    ];
    
    List<PuntoInteres> todosPuntos = await _mapboxService.cargarTodosPuntosDesdeJSON(rutasJSON);
    
    // Filtrar por categoría
    List<PuntoInteres> restaurantes = _mapboxService.filtrarPuntosPorCategoria(todosPuntos, 'restaurante');
    List<PuntoInteres> hospitales = _mapboxService.filtrarPuntosPorCategoria(todosPuntos, 'hospital');
    
    print('Restaurantes encontrados: ${restaurantes.length}');
    print('Hospitales encontrados: ${hospitales.length}');
    
    // Filtrar por radio desde un punto específico (ej: centro de Cúcuta)
    double latitudCentro = 7.8939; // Parque Santander, Cúcuta
    double longitudCentro = -72.5078;
    double radioKm = 2.0; // 2 km
    
    List<PuntoInteres> puntosEnRadio = _mapboxService.obtenerPuntosEnRadio(
      todosPuntos,
      latitudCentro,
      longitudCentro,
      radioKm,
    );
    
    print('Puntos dentro de ${radioKm}km del centro: ${puntosEnRadio.length}');
  }

  /// Estructura de datos que devuelve el servicio
  void mostrarEstructuraDatos() {
    /*
    La configuración devuelta por obtenerConfiguracionMapbox() tiene esta estructura:
    
    {
      "sources": {
        "puntos_cucuta": {
          "type": "geojson",
          "data": {
            "type": "FeatureCollection",
            "features": [
              {
                "type": "Feature",
                "geometry": {
                  "type": "Point",
                  "coordinates": [-72.4967, 7.8890]
                },
                "properties": {
                  "id": "cucuta_001",
                  "name": "Centro Comercial Ventura Plaza",
                  "description": "Centro comercial principal...",
                  "category": "supermercado",
                  "rating": 4.2,
                  "phone": "+57 7 5712000",
                  "address": "Av. Libertadores, Cúcuta...",
                  "isFavorite": false
                }
              }
              // ... más puntos
            ]
          }
        },
        "puntos_interes": {
          // ... similar estructura para el segundo archivo
        }
      },
      "layers": {
        "puntos_cucuta_circles": {
          "id": "puntos_cucuta_circles",
          "type": "circle",
          "source": "puntos_cucuta",
          "paint": {
            "circle-radius": [...],
            "circle-color": [...],
            "circle-opacity": 0.8,
            "circle-stroke-width": 2,
            "circle-stroke-color": "#ffffff"
          }
        },
        "puntos_cucuta_labels": {
          "id": "puntos_cucuta_labels",
          "type": "symbol",
          "source": "puntos_cucuta",
          "layout": {
            "text-field": ["get", "name"],
            "text-font": ["Open Sans Regular", "Arial Unicode MS Regular"],
            "text-size": 12,
            "text-offset": [0, 1.5],
            "text-anchor": "top"
          },
          "paint": {
            "text-color": "#000000",
            "text-halo-color": "#ffffff",
            "text-halo-width": 1
          }
        }
        // ... más layers para otros sources
      }
    }
    */
  }
}

/// Widget de ejemplo que muestra cómo integrar esto en una pantalla Flutter
class PantallaMapaConPuntos extends StatefulWidget {
  @override
  _PantallaMapaConPuntosState createState() => _PantallaMapaConPuntosState();
}

class _PantallaMapaConPuntosState extends State<PantallaMapaConPuntos> {
  final EjemploUsoMapboxService _ejemplo = EjemploUsoMapboxService();
  bool _cargando = true;
  Map<String, dynamic>? _configuracionMapa;
  List<PuntoInteres> _puntosCargados = [];
  String _mensaje = 'Inicializando...';

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    try {
      setState(() {
        _mensaje = 'Cargando configuración del mapa...';
      });

      // Inicializar servicio
      await _ejemplo.inicializarServicio();
      
      // Obtener configuración para el mapa
      Map<String, dynamic> config = await _ejemplo.configurarMapaConPuntos();
      
      // Cargar puntos
      MapboxService mapboxService = MapboxService();
      List<PuntoInteres> puntos = await mapboxService.cargarTodosPuntosDesdeJSON([
        'assets/data/puntos_cucuta.json',
        'assets/data/puntos_interes.json',
      ]);

      setState(() {
        _configuracionMapa = config;
        _puntosCargados = puntos;
        _cargando = false;
        _mensaje = 'Datos cargados correctamente';
      });

      // Mostrar ejemplos de filtrado
      await _ejemplo.filtrarPuntos();
      
    } catch (e) {
      setState(() {
        _cargando = false;
        _mensaje = 'Error al cargar datos: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mapa con Puntos JSON'),
      ),
      body: _cargando
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(_mensaje),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: Container(
                    // Aquí iría tu widget de mapa de Mapbox
                    // Ejemplo: MapboxMap, OpenStreetMap, etc.
                    child: Center(
                      child: Text('Aquí se mostraría el mapa con los puntos'),
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Estado: $_mensaje'),
                      SizedBox(height: 8),
                      Text('Puntos cargados: ${_puntosCargados.length}'),
                      SizedBox(height: 8),
                      if (_configuracionMapa != null) ...[
                        Text('Sources: ${_configuracionMapa!['sources'].keys.join(', ')}'),
                        Text('Layers: ${_configuracionMapa!['layers'].keys.join(', ')}'),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
