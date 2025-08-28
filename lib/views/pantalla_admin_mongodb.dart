import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/mongo_mapbox_adapter.dart';
import '../services/mongodb_service.dart';
import '../utils/constantes.dart';

/// Pantalla para administrar la conexión MongoDB y gestionar datos
class PantallaAdminMongoDB extends StatefulWidget {
  const PantallaAdminMongoDB({super.key});

  @override
  State<PantallaAdminMongoDB> createState() => _PantallaAdminMongoDBState();
}

class _PantallaAdminMongoDBState extends State<PantallaAdminMongoDB> {
  final MongoMapboxAdapter _adapter = MongoMapboxAdapter();
  final MongoDbService _mongoService = MongoDbService();
  
  bool _conectando = false;
  bool _conectado = false;
  String _estadoConexion = 'Desconectado';
  Map<String, dynamic>? _estadisticas;
  List<String> _logs = [];

  @override
  void initState() {
    super.initState();
    _escucharEstado();
    _verificarEstadoInicial();
  }

  void _escucharEstado() {
    _adapter.statusStream.listen((mensaje) {
      setState(() {
        _logs.insert(0, '${DateTime.now().toString().substring(11, 19)} - $mensaje');
        if (_logs.length > 50) _logs.removeLast();
        
        if (mensaje.contains('✅') && mensaje.contains('inicializado')) {
          _conectado = true;
          _estadoConexion = 'Conectado';
          _conectando = false;
        } else if (mensaje.contains('❌')) {
          _conectado = false;
          _estadoConexion = 'Error';
          _conectando = false;
        }
      });
    });
  }

  Future<void> _verificarEstadoInicial() async {
    final mongoService = MongoDbService();
    setState(() {
      _conectado = mongoService.tieneConexion;
      _estadoConexion = _conectado ? 'Conectado' : 'Desconectado';
    });

    if (_conectado) {
      await _cargarEstadisticas();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administración MongoDB'),
        backgroundColor: ColoresApp.primario,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _conectado ? _recargarDatos : null,
            tooltip: 'Recargar datos',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildEstadoConexion(),
            const SizedBox(height: 20),
            if (!_conectado) _buildConfiguracionConexion(),
            if (_conectado) ...[
              _buildEstadisticas(),
              const SizedBox(height: 20),
              _buildAccionesRapidas(),
              const SizedBox(height: 20),
            ],
            _buildLogs(),
          ],
        ),
      ),
    );
  }

  Widget _buildEstadoConexion() {
    Color colorEstado = _conectado ? Colors.green : Colors.orange;
    if (_estadoConexion == 'Error') colorEstado = Colors.red;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorEstado.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorEstado, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _conectado ? Icons.cloud_done : Icons.cloud_off,
                color: colorEstado,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                'Estado: $_estadoConexion',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colorEstado,
                ),
              ),
              if (_conectando) ...[
                const SizedBox(width: 12),
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(colorEstado),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Base de datos: geolocalization_flutter\nColección: geojsons',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildConfiguracionConexion() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '� Conexión Directa MongoDB',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Conectando directamente a MongoDB Atlas usando mongo_dart driver:',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Usando conexión directa - No requiere API Key',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.blue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _conectando ? null : _conectarMongoDB,
                icon: const Icon(Icons.link),
                label: Text(_conectando ? 'Conectando...' : 'Conectar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColoresApp.primario,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _buildInstrucciones(),
          ],
        ),
      ),
    );
  }

  Widget _buildInstrucciones() {
    return ExpansionTile(
      title: const Text('📖 Información técnica'),
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Configuración actual:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                '• Driver: mongo_dart (conexión nativa)\n'
                '• Base de datos: geolocalization_flutter\n'
                '• Colección: geojsons\n'
                '• Autenticación: Atlas Connection String\n'
                '• Sin dependencia de API Keys deprecated',
                style: TextStyle(fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEstadisticas() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '📊 Estadísticas de la Base de Datos',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (_estadisticas == null)
              const Center(child: CircularProgressIndicator())
            else ...[
              _buildEstadisticaItem(
                'Total de documentos',
                _estadisticas!['total']?.toString() ?? '0',
                Icons.description,
              ),
              const SizedBox(height: 8),
              if (_estadisticas!['porCategoria'] != null) ...[
                const Text(
                  'Por categoría:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                ...(_estadisticas!['porCategoria'] as List).map((cat) => 
                  _buildEstadisticaItem(
                    cat['_id'] ?? 'Sin categoría',
                    cat['count']?.toString() ?? '0',
                    Icons.category,
                  ),
                ).toList(),
              ],
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _cargarEstadisticas,
                icon: const Icon(Icons.refresh),
                label: const Text('Actualizar estadísticas'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColoresApp.secundario,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEstadisticaItem(String titulo, String valor, IconData icono) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icono, size: 20, color: ColoresApp.primario),
          const SizedBox(width: 12),
          Expanded(child: Text(titulo)),
          Text(
            valor,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: ColoresApp.primario,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccionesRapidas() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '⚡ Acciones Rápidas',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _sincronizarDatos,
                    icon: const Icon(Icons.sync),
                    label: const Text('Sincronizar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _limpiarCaches,
                    icon: const Icon(Icons.clear),
                    label: const Text('Limpiar Cache'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _verEstructuraBD,
                icon: const Icon(Icons.schema),
                label: const Text('Ver estructura recomendada'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColoresApp.info,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogs() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  '📋 Logs del Sistema',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.copy),
                  onPressed: _copiarLogs,
                  tooltip: 'Copiar logs',
                ),
                IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () => setState(() => _logs.clear()),
                  tooltip: 'Limpiar logs',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 200,
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(8),
              ),
              child: _logs.isEmpty
                  ? const Center(
                      child: Text(
                        'No hay logs disponibles',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      reverse: true,
                      itemCount: _logs.length,
                      itemBuilder: (context, index) {
                        final log = _logs[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            log,
                            style: TextStyle(
                              color: log.contains('✅') 
                                  ? Colors.green
                                  : log.contains('❌')
                                      ? Colors.red
                                      : log.contains('⚠️')
                                          ? Colors.orange
                                          : Colors.white,
                              fontSize: 12,
                              fontFamily: 'monospace',
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _conectarMongoDB() async {
    setState(() {
      _conectando = true;
      _estadoConexion = 'Conectando...';
    });

    try {
      // Inicializar conexión directa sin API Key
      await _adapter.inicializar();
      
      // Verificar conexión
      final conectado = await _mongoService.probarConexion();
      if (conectado) {
        await _cargarEstadisticas();
      }
      
    } catch (e) {
      _mostrarError('Error conectando: $e');
    } finally {
      setState(() {
        _conectando = false;
      });
    }
  }

  Future<void> _cargarEstadisticas() async {
    try {
      final stats = await _adapter.obtenerEstadisticas();
      setState(() {
        _estadisticas = stats;
      });
    } catch (e) {
      _mostrarError('Error cargando estadísticas: $e');
    }
  }

  Future<void> _sincronizarDatos() async {
    try {
      await _adapter.sincronizarDatos();
      await _cargarEstadisticas();
      _mostrarExito('Datos sincronizados correctamente');
    } catch (e) {
      _mostrarError('Error sincronizando: $e');
    }
  }

  Future<void> _recargarDatos() async {
    try {
      await _adapter.recargarDatos();
      await _cargarEstadisticas();
      _mostrarExito('Datos recargados correctamente');
    } catch (e) {
      _mostrarError('Error recargando: $e');
    }
  }

  void _limpiarCaches() {
    _adapter.limpiarCaches();
    _mostrarExito('Caches limpiados');
  }

  void _verEstructuraBD() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('📋 Estructura Recomendada'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Estructura de documento para MongoDB:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '''{
  "_id": ObjectId,
  "nombre": "Nombre del lugar",
  "descripcion": "Descripción detallada",
  "categoria": "restaurante",
  "geometry": {
    "type": "Point",
    "coordinates": [-72.5078, 7.8939]
  },
  "properties": {
    "direccion": "Dirección completa",
    "telefono": "+57 123 456 7890",
    "rating": 4.5,
    "esFavorito": false
  },
  "fechaCreacion": ISODate,
  "fechaActualizacion": ISODate,
  "activo": true,
  "imagen": "url_de_imagen",
  "tags": ["tag1", "tag2"]
}''',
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
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  void _copiarLogs() {
    final logsText = _logs.join('\n');
    Clipboard.setData(ClipboardData(text: logsText));
    _mostrarExito('Logs copiados al portapapeles');
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: ColoresApp.error,
      ),
    );
  }

  void _mostrarExito(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: ColoresApp.exito,
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
