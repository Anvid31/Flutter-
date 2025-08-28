import 'package:flutter/material.dart';
import '../services/mapbox_icon_service.dart';
import '../utils/constantes.dart';

/// Pantalla de prueba para verificar el sistema de iconos
class TestSistemaIconos extends StatefulWidget {
  const TestSistemaIconos({super.key});

  @override
  State<TestSistemaIconos> createState() => _TestSistemaIconosState();
}

class _TestSistemaIconosState extends State<TestSistemaIconos> {
  late MapboxIconService _iconService;
  bool _cargando = true;
  String _estado = 'Inicializando...';

  @override
  void initState() {
    super.initState();
    _inicializarServicios();
  }

  Future<void> _inicializarServicios() async {
    try {
      setState(() {
        _estado = 'Inicializando servicios...';
      });

      _iconService = MapboxIconService();

      setState(() {
        _estado = 'Cargando iconos...';
      });

      await _iconService.cargarIconosPersonalizados();

      setState(() {
        _cargando = false;
        _estado = '✅ Sistema de iconos cargado correctamente';
      });
    } catch (e) {
      setState(() {
        _cargando = false;
        _estado = '❌ Error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Test Sistema de Iconos'),
        backgroundColor: ColoresApp.primario,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Estado del sistema
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _cargando 
                    ? Colors.orange.withOpacity(0.1) 
                    : _estado.contains('✅') 
                        ? Colors.green.withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _cargando 
                      ? Colors.orange 
                      : _estado.contains('✅') 
                          ? Colors.green
                          : Colors.red,
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  if (_cargando)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    Icon(
                      _estado.contains('✅') ? Icons.check_circle : Icons.error,
                      color: _estado.contains('✅') ? Colors.green : Colors.red,
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _estado,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: _cargando 
                            ? Colors.orange.shade700 
                            : _estado.contains('✅') 
                                ? Colors.green.shade700
                                : Colors.red.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 20),
            
            if (!_cargando && _estado.contains('✅')) ...[
              // Información del sistema de iconos
              const Text(
                '🎨 Información del Sistema',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Lista de categorías e iconos disponibles
              Expanded(
                child: ListView.builder(
                  itemCount: _iconService.obtenerCategoriasDisponibles().length,
                  itemBuilder: (context, index) {
                    final categoria = _iconService.obtenerCategoriasDisponibles()[index];
                    final info = _iconService.obtenerInfoIconos()[categoria];
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Color(info!['color']).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Color(info['color']).withOpacity(0.5),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              info['simbolo'],
                              style: const TextStyle(fontSize: 20),
                            ),
                          ),
                        ),
                        title: Text(
                          categoria.toUpperCase(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(info['color']),
                          ),
                        ),
                        subtitle: Text(info['descripcion']),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Color(info['color']).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '#${info['color'].toRadixString(16).substring(2).toUpperCase()}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(info['color']),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Botones de prueba
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _probarExpresiones(),
                      icon: const Icon(Icons.code),
                      label: const Text('Probar Expresiones'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColoresApp.primario,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _recargarSistema(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Recargar'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColoresApp.secundario,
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

  void _probarExpresiones() {
    try {
      final expresionColor = _iconService.obtenerExpresionColorCategoria();
      final expresionSimbolo = _iconService.obtenerExpresionSimboloCategoria();
      
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('🔍 Expresiones Generadas'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Expresión de Colores:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    expresionColor.toString(),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Expresión de Símbolos:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    expresionSimbolo.toString(),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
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
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error probando expresiones: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _recargarSistema() async {
    setState(() {
      _cargando = true;
      _estado = 'Recargando sistema...';
    });
    
    await _iconService.recargarIconos();
    
    setState(() {
      _cargando = false;
      _estado = '✅ Sistema recargado correctamente';
    });
  }
}
