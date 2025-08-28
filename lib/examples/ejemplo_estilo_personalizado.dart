import 'package:flutter/material.dart';
import '../services/mapbox_service.dart';
import '../models/punto_interes.dart';

/// Ejemplo de uso del estilo personalizado de Mapbox
/// Estilo: mapbox://styles/david3107/cmeudyv7u000g01s6f0oe5upb
class EjemploEstiloPersonalizado extends StatefulWidget {
  @override
  _EjemploEstiloPersonalizadoState createState() => _EjemploEstiloPersonalizadoState();
}

class _EjemploEstiloPersonalizadoState extends State<EjemploEstiloPersonalizado> {
  final MapboxService _mapboxService = MapboxService();
  bool _cargando = true;
  String _mensaje = 'Configurando estilo personalizado...';
  Map<String, dynamic>? _configuracionMapa;
  Map<String, String>? _estiloPersonalizado;

  @override
  void initState() {
    super.initState();
    _configurarEstiloPersonalizado();
  }

  Future<void> _configurarEstiloPersonalizado() async {
    try {
      // 1. Configurar token de Mapbox (reemplaza con tu token real)
      _mapboxService.configurarToken('TU_TOKEN_MAPBOX_AQUI');
      
      setState(() {
        _mensaje = 'Cargando estilo personalizado...';
      });

      // 2. Obtener información del estilo personalizado
      _estiloPersonalizado = _mapboxService.obtenerEstiloPersonalizadoPorDefecto();
      
      setState(() {
        _mensaje = 'Cargando puntos de interés...';
      });

      // 3. Cargar puntos de interés para superponer en el mapa
      List<String> rutasJSON = [
        'assets/data/puntos_cucuta.json',
        'assets/data/puntos_interes.json',
      ];
      
      _configuracionMapa = await _mapboxService.obtenerConfiguracionMapbox(rutasJSON);
      
      setState(() {
        _cargando = false;
        _mensaje = 'Estilo personalizado configurado correctamente';
      });

    } catch (e) {
      setState(() {
        _cargando = false;
        _mensaje = 'Error al configurar estilo: $e';
      });
    }
  }

  /// Configuración para usar con MapboxMap widget
  Map<String, dynamic> obtenerConfiguracionCompleta() {
    return {
      // URL del estilo personalizado
      'style_url': _mapboxService.obtenerUrlEstiloPersonalizado(),
      
      // URL para tiles (si necesitas tiles específicos)
      'tiles_url': _mapboxService.obtenerUrlTiles(),
      
      // URL completa del estilo para configuración web
      'style_url_completo': _mapboxService.obtenerUrlEstiloCompleto(),
      
      // Sources y layers de puntos de interés
      'sources': _configuracionMapa?['sources'] ?? {},
      'layers': _configuracionMapa?['layers'] ?? {},
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Estilo Personalizado Mapbox'),
        backgroundColor: Colors.deepPurple,
      ),
      body: _cargando
          ? _buildCargando()
          : _buildContenido(),
    );
  }

  Widget _buildCargando() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.deepPurple),
          ),
          SizedBox(height: 20),
          Text(
            _mensaje,
            style: TextStyle(fontSize: 16),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildContenido() {
    Map<String, dynamic> config = obtenerConfiguracionCompleta();
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Información del estilo
          _buildSeccionEstilo(),
          SizedBox(height: 20),
          
          // Configuración técnica
          _buildSeccionConfiguracion(config),
          SizedBox(height: 20),
          
          // Puntos cargados
          _buildSeccionPuntos(),
          SizedBox(height: 20),
          
          // Ejemplo de código
          _buildSeccionCodigo(),
        ],
      ),
    );
  }

  Widget _buildSeccionEstilo() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '🎨 Estilo Personalizado',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            if (_estiloPersonalizado != null) ...[
              _buildInfoRow('Nombre:', _estiloPersonalizado!['nombre']!),
              _buildInfoRow('ID:', _estiloPersonalizado!['id']!),
              _buildInfoRow('URL:', _estiloPersonalizado!['url_completa']!),
            ],
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.deepPurple.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Este es tu estilo personalizado de Mapbox que será aplicado como base del mapa.',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeccionConfiguracion(Map<String, dynamic> config) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '⚙️ Configuración Técnica',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            _buildInfoRow('Style URL:', config['style_url']),
            _buildInfoRow('Sources:', '${config['sources'].length} configurados'),
            _buildInfoRow('Layers:', '${config['layers'].length} configurados'),
            SizedBox(height: 12),
            Text(
              'Sources disponibles:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            ...config['sources'].keys.map((key) => 
              Padding(
                padding: EdgeInsets.only(left: 16, top: 4),
                child: Text('• $key'),
              )
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeccionPuntos() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📍 Puntos de Interés',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            Text('Los siguientes layers se superponen a tu estilo personalizado:'),
            SizedBox(height: 8),
            if (_configuracionMapa != null) ...[
              ..._configuracionMapa!['layers'].keys.map((layerId) =>
                Padding(
                  padding: EdgeInsets.only(left: 16, top: 4),
                  child: Row(
                    children: [
                      Icon(
                        layerId.contains('circles') ? Icons.circle : Icons.label,
                        size: 16,
                        color: layerId.contains('circles') ? Colors.blue : Colors.green,
                      ),
                      SizedBox(width: 8),
                      Text(layerId),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSeccionCodigo() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '💻 Ejemplo de Uso',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '''// Configurar MapboxMap con tu estilo personalizado
MapboxMap(
  styleString: "${_mapboxService.obtenerUrlEstiloPersonalizado()}",
  onMapCreated: (MapboxMapController controller) async {
    // Agregar sources
    Map sources = config['sources'];
    for (String sourceId in sources.keys) {
      await controller.addSource(sourceId, sources[sourceId]);
    }
    
    // Agregar layers
    Map layers = config['layers'];
    for (String layerId in layers.keys) {
      await controller.addLayer(layerId, layers[layerId]);
    }
  },
  initialCameraPosition: CameraPosition(
    target: LatLng(7.8939, -72.5078), // Cúcuta
    zoom: 12.0,
  ),
)''',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Colors.grey[700]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Función helper para obtener configuración rápida
class ConfiguracionEstiloPersonalizado {
  static Future<Map<String, dynamic>> obtenerConfiguracion() async {
    MapboxService service = MapboxService();
    
    // Configurar token
    service.configurarToken('TU_TOKEN_MAPBOX_AQUI');
    
    // Obtener configuración de puntos
    Map<String, dynamic> configPuntos = await service.obtenerConfiguracionMapbox([
      'assets/data/puntos_cucuta.json',
      'assets/data/puntos_interes.json',
    ]);
    
    return {
      'style_url': service.obtenerUrlEstiloPersonalizado(),
      'style_url_completo': service.obtenerUrlEstiloCompleto(),
      'tiles_url': service.obtenerUrlTiles(),
      'sources': configPuntos['sources'],
      'layers': configPuntos['layers'],
      'estilo_info': service.obtenerEstiloPersonalizadoPorDefecto(),
    };
  }
}
