/// Servicio simplificado para iconos que usa símbolos en lugar de imágenes personalizadas
class MapboxIconService {
  bool _iconosCargados = false;
  
  MapboxIconService();

  /// Verifica si los iconos ya están cargados
  bool get iconosCargados => _iconosCargados;

  /// Inicializa el sistema de iconos (no requiere cargar imágenes)
  Future<void> cargarIconosPersonalizados() async {
    if (_iconosCargados) return;

    try {
      print('🎨 Sistema de iconos inicializado (usando símbolos de texto)');
      _iconosCargados = true;
      print('✅ Sistema de iconos listo');
    } catch (e) {
      print('❌ Error inicializando iconos: $e');
      _iconosCargados = true; // Marcar como cargado de todos modos
    }
  }

  /// Obtiene el símbolo de texto para una categoría (emoji o letra)
  String obtenerSimboloCategoria(String categoria) {
    final Map<String, String> simbolos = {
      'restaurante': '🍽️',
      'hospital': '🏥',
      'gasolinera': '⛽',
      'banco': '🏦',
      'farmacia': '💊',
      'supermercado': '🛒',
      'hotel': '🏨',
      'escuela': '🏫',
      'parque': '🌳',
      'museo': '🏛️',
      'general': '📍',
    };
    
    return simbolos[categoria] ?? '📍';
  }

  /// Obtiene color por categoría (para usar en layers)
  int obtenerColorCategoria(String categoria) {
    final Map<String, int> colores = {
      'restaurante': 0xFFFF6B6B, // Rojo coral
      'hospital': 0xFF4ECDC4,    // Turquesa
      'gasolinera': 0xFF45B7D1,  // Azul cielo
      'banco': 0xFF96CEB4,       // Verde menta
      'farmacia': 0xFF90EE90,    // Verde claro
      'supermercado': 0xFFFFEAA7, // Amarillo suave
      'hotel': 0xFFFFB6C1,       // Rosa claro
      'escuela': 0xFFDDA0DD,     // Lavanda
      'parque': 0xFF98D8C8,      // Verde agua
      'museo': 0xFFF7DC6F,       // Amarillo dorado
      'general': 0xFF2196F3,     // Azul material
    };
    
    return colores[categoria] ?? 0xFF2196F3;
  }

  /// Genera expresión para colores dinámicos basados en categoría
  List<dynamic> obtenerExpresionColorCategoria() {
    return [
      "case",
      ["==", ["get", "category"], "restaurante"], obtenerColorCategoria('restaurante'),
      ["==", ["get", "category"], "hospital"], obtenerColorCategoria('hospital'),
      ["==", ["get", "category"], "gasolinera"], obtenerColorCategoria('gasolinera'),
      ["==", ["get", "category"], "banco"], obtenerColorCategoria('banco'),
      ["==", ["get", "category"], "farmacia"], obtenerColorCategoria('farmacia'),
      ["==", ["get", "category"], "supermercado"], obtenerColorCategoria('supermercado'),
      ["==", ["get", "category"], "hotel"], obtenerColorCategoria('hotel'),
      ["==", ["get", "category"], "escuela"], obtenerColorCategoria('escuela'),
      ["==", ["get", "category"], "parque"], obtenerColorCategoria('parque'),
      ["==", ["get", "category"], "museo"], obtenerColorCategoria('museo'),
      obtenerColorCategoria('general') // Color por defecto
    ];
  }

  /// Genera expresión para símbolos de texto basados en categoría  
  List<dynamic> obtenerExpresionSimboloCategoria() {
    return [
      "case",
      ["==", ["get", "category"], "restaurante"], obtenerSimboloCategoria('restaurante'),
      ["==", ["get", "category"], "hospital"], obtenerSimboloCategoria('hospital'),
      ["==", ["get", "category"], "gasolinera"], obtenerSimboloCategoria('gasolinera'),
      ["==", ["get", "category"], "banco"], obtenerSimboloCategoria('banco'),
      ["==", ["get", "category"], "farmacia"], obtenerSimboloCategoria('farmacia'),
      ["==", ["get", "category"], "supermercado"], obtenerSimboloCategoria('supermercado'),
      ["==", ["get", "category"], "hotel"], obtenerSimboloCategoria('hotel'),
      ["==", ["get", "category"], "escuela"], obtenerSimboloCategoria('escuela'),
      ["==", ["get", "category"], "parque"], obtenerSimboloCategoria('parque'),
      ["==", ["get", "category"], "museo"], obtenerSimboloCategoria('museo'),
      obtenerSimboloCategoria('general') // Símbolo por defecto
    ];
  }

  /// Obtiene lista de todas las categorías disponibles
  List<String> obtenerCategoriasDisponibles() {
    return [
      'restaurante', 'hospital', 'gasolinera', 'banco', 'farmacia',
      'supermercado', 'hotel', 'escuela', 'parque', 'museo', 'general'
    ];
  }

  /// Obtiene información detallada de los iconos
  Map<String, Map<String, dynamic>> obtenerInfoIconos() {
    final Map<String, Map<String, dynamic>> info = {};
    
    for (String categoria in obtenerCategoriasDisponibles()) {
      info[categoria] = {
        'simbolo': obtenerSimboloCategoria(categoria),
        'color': obtenerColorCategoria(categoria),
        'descripcion': _obtenerDescripcionCategoria(categoria),
      };
    }
    
    return info;
  }

  /// Obtiene descripción legible de una categoría
  String _obtenerDescripcionCategoria(String categoria) {
    final Map<String, String> descripciones = {
      'restaurante': 'Restaurantes y lugares de comida',
      'hospital': 'Hospitales y centros médicos',
      'gasolinera': 'Estaciones de servicio',
      'banco': 'Bancos y cajeros automáticos',
      'farmacia': 'Farmacias y droguerías',
      'supermercado': 'Supermercados y tiendas',
      'hotel': 'Hoteles y alojamiento',
      'escuela': 'Colegios y universidades',
      'parque': 'Parques y áreas recreativas',
      'museo': 'Museos y centros culturales',
      'general': 'Otros puntos de interés',
    };
    
    return descripciones[categoria] ?? 'Punto de interés';
  }

  /// Recargar iconos (no hace nada en esta implementación simplificada)
  Future<void> recargarIconos() async {
    _iconosCargados = false;
    await cargarIconosPersonalizados();
  }

  /// Crea un SymbolLayer configurado con el icono específico para una categoría
  Future<Map<String, dynamic>> crearSymbolLayerConIcono({
    required String layerId,
    required String sourceId,
    required String categoria,
  }) async {
    String simbolo = obtenerSimboloCategoria(categoria);
    int color = obtenerColorCategoria(categoria);
    
    return {
      'id': layerId,
      'type': 'symbol',
      'source': sourceId,
      'layout': {
        'text-field': simbolo,
        'text-size': 20,
        'text-font': ['Noto Color Emoji Regular', 'Open Sans Regular'],
        'text-allow-overlap': true,
        'text-ignore-placement': true,
        'icon-allow-overlap': true,
        'icon-ignore-placement': true,
      },
      'paint': {
        'text-color': '#${color.toRadixString(16).substring(2)}',
        'text-halo-color': '#FFFFFF',
        'text-halo-width': 1,
      },
    };
  }

  /// Crea un CircleLayer simple como fallback
  Future<Map<String, dynamic>> crearCircleLayerConColor({
    required String layerId,
    required String sourceId,
    required String categoria,
  }) async {
    int color = obtenerColorCategoria(categoria);
    
    return {
      'id': layerId,
      'type': 'circle',
      'source': sourceId,
      'paint': {
        'circle-radius': 8,
        'circle-color': '#${color.toRadixString(16).substring(2)}',
        'circle-stroke-width': 2,
        'circle-stroke-color': '#FFFFFF',
      },
    };
  }
}
