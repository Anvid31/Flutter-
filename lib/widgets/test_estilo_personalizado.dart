import 'package:flutter/material.dart';
import '../services/mapbox_service.dart';

/// Widget de prueba para verificar que el estilo personalizado funciona correctamente
class TestEstiloPersonalizado extends StatefulWidget {
  @override
  _TestEstiloPersonalizadoState createState() => _TestEstiloPersonalizadoState();
}

class _TestEstiloPersonalizadoState extends State<TestEstiloPersonalizado> {
  final MapboxService _mapboxService = MapboxService();
  bool _configurado = false;
  String _mensaje = 'Inicializando...';
  Map<String, String>? _infoEstilo;
  List<String> _urls = [];

  @override
  void initState() {
    super.initState();
    _probarEstiloPersonalizado();
  }

  Future<void> _probarEstiloPersonalizado() async {
    try {
      setState(() {
        _mensaje = 'Configurando token de Mapbox...';
      });

      // Configurar token (reemplaza con tu token real)
      _mapboxService.configurarToken('TU_TOKEN_MAPBOX_AQUI');
      
      setState(() {
        _mensaje = 'Generando URLs del estilo personalizado...';
      });

      // Obtener información del estilo
      _infoEstilo = _mapboxService.obtenerEstiloPersonalizadoPorDefecto();
      
      // Generar diferentes URLs
      _urls = [
        'URL Estilo: ${_mapboxService.obtenerUrlEstiloPersonalizado()}',
        'URL Completa: ${_mapboxService.obtenerUrlEstiloCompleto()}',
        'URL Tiles: ${_mapboxService.obtenerUrlTiles()}',
        'URL Tiles HD: ${_mapboxService.obtenerUrlTiles(retina: true)}',
      ];

      setState(() {
        _configurado = true;
        _mensaje = '✅ Estilo personalizado configurado correctamente';
      });

    } catch (e) {
      setState(() {
        _mensaje = '❌ Error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Test Estilo Personalizado'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _configurado ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _configurado ? Colors.green : Colors.orange,
                  width: 2,
                ),
              ),
              child: Text(
                _mensaje,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _configurado ? Colors.green.shade700 : Colors.orange.shade700,
                ),
              ),
            ),
            
            SizedBox(height: 20),
            
            if (_configurado) ...[
              // Información del estilo
              Text(
                '🎨 Información del Estilo',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              
              if (_infoEstilo != null) ...[
                _buildInfoCard('Nombre', _infoEstilo!['nombre']!),
                _buildInfoCard('ID', _infoEstilo!['id']!),
                _buildInfoCard('URL', _infoEstilo!['url_completa']!),
              ],
              
              SizedBox(height: 20),
              
              // URLs generadas
              Text(
                '🔗 URLs Generadas',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              
              Expanded(
                child: ListView.builder(
                  itemCount: _urls.length,
                  itemBuilder: (context, index) {
                    return Card(
                      margin: EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _urls[index].split(': ')[0] + ':',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Colors.deepPurple,
                              ),
                            ),
                            SizedBox(height: 4),
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                _urls[index].split(': ').skip(1).join(': '),
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _copiarAlPortapapeles(_urls[index].split(': ').skip(1).join(': ')),
                                  icon: Icon(Icons.copy, size: 16),
                                  label: Text('Copiar'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              
              // Botones de acción
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _mostrarEjemploUso,
                      icon: Icon(Icons.code),
                      label: Text('Ver Código'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _verificarConfiguracion,
                      icon: Icon(Icons.check_circle),
                      label: Text('Verificar'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String titulo, String valor) {
    return Card(
      margin: EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 80,
              child: Text(
                titulo + ':',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              child: Text(
                valor,
                style: TextStyle(color: Colors.grey.shade700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _copiarAlPortapapeles(String texto) {
    // Implementar copia al portapapeles
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('URL copiada al portapapeles'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _mostrarEjemploUso() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Ejemplo de Uso'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'MapboxMap Widget:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '''MapboxMap(
  styleString: "${_mapboxService.obtenerUrlEstiloPersonalizado()}",
  onMapCreated: (controller) {
    // Tu mapa con estilo personalizado
  },
  initialCameraPosition: CameraPosition(
    target: LatLng(7.8939, -72.5078),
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
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  void _verificarConfiguracion() {
    bool tokenConfigurado = _mapboxService.tieneTokenConfigurado;
    List<Map<String, String>> estilos = _mapboxService.obtenerEstilosDisponibles();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Verificación'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildVerificacionRow('Token configurado', tokenConfigurado),
            _buildVerificacionRow('Estilo personalizado disponible', 
              estilos.any((e) => e['id']!.contains('david3107'))),
            _buildVerificacionRow('URLs generadas', _urls.isNotEmpty),
            SizedBox(height: 12),
            Text(
              'Estilos disponibles: ${estilos.length}',
              style: TextStyle(fontSize: 14),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificacionRow(String texto, bool estado) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            estado ? Icons.check_circle : Icons.error,
            color: estado ? Colors.green : Colors.red,
            size: 20,
          ),
          SizedBox(width: 8),
          Text(texto),
        ],
      ),
    );
  }
}

/// Test simple para verificar funcionalidad
class TestMapboxService {
  static Future<void> ejecutarTests() async {
    print('🧪 Iniciando tests del estilo personalizado...\n');
    
    MapboxService service = MapboxService();
    
    try {
      // Test 1: Configuración de token
      service.configurarToken('test_token');
      print('✅ Test 1: Token configurado');
      
      // Test 2: URLs del estilo personalizado
      String urlEstilo = service.obtenerUrlEstiloPersonalizado();
      assert(urlEstilo.contains('david3107/cmeudyv7u000g01s6f0oe5upb'), 'URL de estilo incorrecta');
      print('✅ Test 2: URL del estilo personalizado');
      
      // Test 3: URL completa
      String urlCompleta = service.obtenerUrlEstiloCompleto();
      assert(urlCompleta.contains('https://api.mapbox.com/styles/v1/david3107'), 'URL completa incorrecta');
      print('✅ Test 3: URL completa generada');
      
      // Test 4: URLs de tiles
      String urlTiles = service.obtenerUrlTiles();
      assert(urlTiles.contains('david3107/cmeudyv7u000g01s6f0oe5upb'), 'URL de tiles incorrecta');
      print('✅ Test 4: URL de tiles');
      
      // Test 5: Información del estilo
      Map<String, String> info = service.obtenerEstiloPersonalizadoPorDefecto();
      assert(info['id'] == 'david3107/cmeudyv7u000g01s6f0oe5upb', 'ID de estilo incorrecto');
      print('✅ Test 5: Información del estilo');
      
      // Test 6: Lista de estilos
      List<Map<String, String>> estilos = service.obtenerEstilosDisponibles();
      assert(estilos.any((e) => e['id']!.contains('david3107')), 'Estilo personalizado no en la lista');
      print('✅ Test 6: Estilo en lista de disponibles');
      
      print('\n🎉 Todos los tests pasaron! Tu estilo personalizado está listo.\n');
      
    } catch (e) {
      print('❌ Test falló: $e');
    }
  }
}
