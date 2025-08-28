import 'package:flutter/foundation.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import '../models/punto_interes.dart';
import '../utils/geojson_utils.dart';

class MapboxLayerService {
  static const String puntosSourceId = 'puntos-source';
  static const String puntosLayerId = 'puntos-layer';
  static const String usuarioSourceId = 'usuario-source';
  static const String usuarioLayerId = 'usuario-layer';

  final MapboxMap _map;
  bool _layersInicializados = false;
  
  // Referencias a los sources para poder actualizarlos
  GeoJsonSource? _puntosSource;
  GeoJsonSource? _usuarioSource;

  MapboxLayerService(this._map);

  /// Inicializa todos los layers y sources necesarios
  Future<void> inicializarLayers() async {
    if (_layersInicializados) return;

    try {
      // Agregar source vacío para puntos de interés
      _puntosSource = GeoJsonSource(
        id: puntosSourceId,
        data: GeoJsonUtils.geoJsonAString({
          "type": "FeatureCollection",
          "features": [],
        }),
      );
      await _map.style.addSource(_puntosSource!);

      // Agregar layer para puntos de interés con círculos
      await _map.style.addLayer(CircleLayer(
        id: puntosLayerId,
        sourceId: puntosSourceId,
        circleColor: 0xFFFF3B30,
        circleRadius: 10.0,
        circleStrokeWidth: 2.0,
        circleStrokeColor: 0xFFFFFFFF,
      ));

      // Agregar source para ubicación del usuario
      _usuarioSource = GeoJsonSource(
        id: usuarioSourceId,
        data: GeoJsonUtils.geoJsonAString({
          "type": "FeatureCollection",
          "features": [],
        }),
      );
      await _map.style.addSource(_usuarioSource!);

      // Agregar layer para ubicación del usuario con círculo azul
      await _map.style.addLayer(CircleLayer(
        id: usuarioLayerId,
        sourceId: usuarioSourceId,
        circleColor: 0xFF2196F3,
        circleRadius: 12.0,
        circleStrokeWidth: 3.0,
        circleStrokeColor: 0xFFFFFFFF,
      ));

      _layersInicializados = true;
      debugPrint('✅ Layers de Mapbox inicializados correctamente');
    } catch (e) {
      debugPrint('❌ Error inicializando layers: $e');
      throw Exception('Error inicializando layers de Mapbox: $e');
    }
  }

  /// Actualiza los puntos de interés en el mapa
  Future<void> actualizarPuntos(List<PuntoInteres> puntos) async {
    if (!_layersInicializados) {
      await inicializarLayers();
    }

    try {
      final geoJson = GeoJsonUtils.puntosAGeoJson(puntos);
      final geoJsonString = GeoJsonUtils.geoJsonAString(geoJson);
      
      if (_puntosSource != null) {
        // Actualizar el source con los nuevos datos
        await _puntosSource!.updateGeoJSON(geoJsonString);
        debugPrint('✅ ${puntos.length} puntos cargados correctamente');
      } else {
        debugPrint('❌ Error: source de puntos no está inicializado');
      }
    } catch (e) {
      debugPrint('❌ Error actualizando puntos: $e');
    }
  }

  /// Actualiza la ubicación del usuario en el mapa
  Future<void> actualizarUbicacionUsuario(double lat, double lng) async {
    if (!_layersInicializados) {
      await inicializarLayers();
    }

    try {
      final geoJson = GeoJsonUtils.ubicacionUsuarioAGeoJson(lat, lng);
      final geoJsonString = GeoJsonUtils.geoJsonAString(geoJson);
      
      if (_usuarioSource != null) {
        // Actualizar el source con la nueva ubicación
        await _usuarioSource!.updateGeoJSON(geoJsonString);
        debugPrint('✅ Ubicación del usuario actualizada: $lat, $lng');
      } else {
        debugPrint('❌ Error: source de usuario no está inicializado');
      }
    } catch (e) {
      debugPrint('❌ Error actualizando ubicación usuario: $e');
    }
  }

  /// Filtra puntos por categoría
  Future<void> filtrarPorCategoria(List<PuntoInteres> todosPuntos, String categoria) async {
    final puntosFiltrados = todosPuntos.where((p) => p.categoria == categoria).toList();
    await actualizarPuntos(puntosFiltrados);
  }

  /// Busca puntos por término
  Future<void> buscarPuntos(List<PuntoInteres> todosPuntos, String termino) async {
    final terminoLower = termino.toLowerCase();
    final puntosEncontrados = todosPuntos.where((p) =>
      p.nombre.toLowerCase().contains(terminoLower) ||
      p.descripcion.toLowerCase().contains(terminoLower) ||
      p.categoria.toLowerCase().contains(terminoLower)
    ).toList();
    
    await actualizarPuntos(puntosEncontrados);
  }

  /// Limpia todos los puntos del mapa
  Future<void> limpiarPuntos() async {
    await actualizarPuntos([]);
  }

  /// Ajusta la vista del mapa para mostrar todos los puntos
  Future<void> ajustarVistaAPuntos(List<PuntoInteres> puntos, {double padding = 50}) async {
    if (puntos.isEmpty) return;

    try {
      final geoJson = GeoJsonUtils.puntosAGeoJson(puntos);
      final bounds = GeoJsonUtils.obtenerBoundsGeoJson(geoJson);

      final camera = CameraOptions(
        center: Point(coordinates: Position(
          (bounds['minLng']! + bounds['maxLng']!) / 2,
          (bounds['minLat']! + bounds['maxLat']!) / 2,
        )),
      );

      await _map.setCamera(camera);
      
      // Calcular zoom apropiado basado en bounds
      final latDiff = bounds['maxLat']! - bounds['minLat']!;
      final lngDiff = bounds['maxLng']! - bounds['minLng']!;
      final maxDiff = latDiff > lngDiff ? latDiff : lngDiff;
      
      double zoom = 15.0;
      if (maxDiff > 0.1) zoom = 12.0;
      else if (maxDiff > 0.05) zoom = 13.0;
      else if (maxDiff > 0.02) zoom = 14.0;
      
      await _map.setCamera(CameraOptions(zoom: zoom));
      
      print('✅ Vista ajustada para ${puntos.length} puntos');
    } catch (e) {
      print('❌ Error ajustando vista: $e');
    }
  }

  /// Actualiza el estilo del layer según el modo oscuro
  Future<void> actualizarEstiloModoOscuro(bool modoOscuro) async {
    if (!_layersInicializados) return;

    try {
      final circleColor = modoOscuro ? 0xFFBB86FC : 0xFFFF3B30;

      await _map.style.setStyleLayerProperty(
        puntosLayerId,
        "circle-color",
        circleColor,
      );

      print('✅ Estilo actualizado para modo ${modoOscuro ? "oscuro" : "claro"}');
    } catch (e) {
      print('❌ Error actualizando estilo: $e');
    }
  }

  /// Obtiene información del punto en una coordenada específica
  Future<Map<String, dynamic>?> obtenerPuntoEnCoordenada(ScreenCoordinate coordenada) async {
    if (!_layersInicializados) return null;

    try {
      final features = await _map.queryRenderedFeatures(
        RenderedQueryGeometry.fromScreenCoordinate(coordenada),
        RenderedQueryOptions(layerIds: [puntosLayerId]),
      );

      if (features.isNotEmpty) {
        print('✅ Feature encontrado en coordenada');
        return null;
      }
    } catch (e) {
      print('❌ Error obteniendo punto en coordenada: $e');
    }

    return null;
  }

  /// Resalta un punto específico
  Future<void> resaltarPunto(String puntoId) async {
    // Implementación futura para resaltar puntos específicos
  }

  /// Elimina el resaltado de puntos
  Future<void> quitarResaltado() async {
    // Implementación futura para quitar resaltados
  }

  /// Libera recursos
  void dispose() {
    _layersInicializados = false;
  }
}
