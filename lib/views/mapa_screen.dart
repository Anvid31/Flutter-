import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import '../viewmodels/mapa_viewmodel.dart';
import '../viewmodels/ubicacion_viewmodel.dart';
import '../models/punto_interes.dart';
import '../utils/constantes.dart';
import '../services/mapbox_layer_service.dart';
import '../services/mapbox_service.dart'; // Agregar import del servicio
import '../services/mongo_mapbox_adapter.dart';
import 'detalle_punto_screen.dart';
import 'pantalla_iconos_mapbox.dart';

class MapaScreen extends StatefulWidget {
  const MapaScreen({super.key});

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> with TickerProviderStateMixin {
  late AnimationController _fabAnimationController;
  bool _mostrandoPanelBusqueda = false;
  bool _mostrandoMapa = true;
  final TextEditingController _controladorBusqueda = TextEditingController();
  
  // Controlador del mapa Mapbox con GeoJSON
  MapboxMap? _mapboxMap;
  MapboxLayerService? _layerService;
  double _zoomActual = 14.0;
  
  // Sistema de popups y modo oscuro
  PuntoInteres? _puntoSeleccionado;
  bool _modoOscuro = false;
  
  // Servicio de Mapbox
  late MapboxService _mapboxService;
  
  // Adapter para MongoDB
  late MongoMapboxAdapter _mongoAdapter;
  
  // Mapeo escalable de iconos y categorías
  static const Map<String, IconData> _iconosPorCategoria = {
    'restaurante': Icons.restaurant,
    'gasolinera': Icons.local_gas_station,
    'hospital': Icons.local_hospital,
    'banco': Icons.account_balance,
    'farmacia': Icons.local_pharmacy,
    'supermercado': Icons.shopping_cart,
    'hotel': Icons.hotel,
    'escuela': Icons.school,
    'parque': Icons.park,
    'museo': Icons.museum,
  };

  @override
  void initState() {
    super.initState();
    _fabAnimationController = AnimationController(
      duration: AppConstants.animacionRapida,
      vsync: this,
    );
    
    // Inicializar servicio de Mapbox
    _mapboxService = MapboxService();
    
    // Inicializar adapter de MongoDB
    _mongoAdapter = MongoMapboxAdapter();
    
    // Inicializar ViewModels
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ubicacionVM = Provider.of<UbicacionViewModel>(context, listen: false);
      final mapaVM = Provider.of<MapaViewModel>(context, listen: false);
      
      ubicacionVM.iniciarSeguimientoUbicacion();
      mapaVM.cargarPuntosInteresCercanos();
      
      // Mostrar mensaje de confirmación del sistema de iconos
      _mostrarMensajeIconosActivos();
    });
  }

  @override
  void dispose() {
    _fabAnimationController.dispose();
    _controladorBusqueda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: _buildCuerpo(),
      floatingActionButton: _buildFAB(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: const Text('Mapa de Cúcuta'),
      backgroundColor: ColoresApp.primario,
      foregroundColor: Colors.white,
      elevation: 2,
      actions: [
        // Toggle entre vista de mapa y lista
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                Icons.map,
                color: _mostrandoMapa ? Colors.yellow : Colors.white70,
              ),
              onPressed: () {
                setState(() {
                  _mostrandoMapa = true;
                });
              },
              tooltip: 'Vista de Mapa',
            ),
            IconButton(
              icon: Icon(
                Icons.list,
                color: !_mostrandoMapa ? Colors.yellow : Colors.white70,
              ),
              onPressed: () {
                setState(() {
                  _mostrandoMapa = false;
                });
              },
              tooltip: 'Vista de Lista',
            ),
          ],
        ),
        
        // Indicador de sistema de iconos activo
        IconButton(
          icon: const Icon(Icons.palette),
          color: Colors.yellow,
          onPressed: () => _mostrarPantallaIconos(),
          tooltip: 'Sistema de Iconos Activo - Ver detalles',
        ),
        
        // Botón de búsqueda
        IconButton(
          icon: Icon(_mostrandoPanelBusqueda ? Icons.search_off : Icons.search),
          onPressed: () {
            setState(() {
              _mostrandoPanelBusqueda = !_mostrandoPanelBusqueda;
              if (!_mostrandoPanelBusqueda) {
                _controladorBusqueda.clear();
                Provider.of<MapaViewModel>(context, listen: false).limpiarBusqueda();
              }
            });
          },
          tooltip: 'Buscar',
        ),
      ],
    );
  }

  Widget _buildCuerpo() {
    return Consumer2<MapaViewModel, UbicacionViewModel>(
      builder: (context, mapaVM, ubicacionVM, child) {
        return Column(
          children: [
            // Panel de búsqueda (opcional)
            if (_mostrandoPanelBusqueda) _buildPanelBusqueda(mapaVM),
            
            // Contenido principal
            Expanded(
              child: _mostrandoMapa 
                  ? _buildMapaMapbox(mapaVM, ubicacionVM)
                  : _buildListaPuntos(mapaVM, ubicacionVM),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMapaMapbox(MapaViewModel mapaVM, UbicacionViewModel ubicacionVM) {
    return Stack(
      children: [
        // Mapa de Mapbox con estilo personalizado
        MapWidget(
          key: const ValueKey("mapWidget"),
          // Configurar el estilo personalizado desde el inicio
          styleUri: _obtenerEstiloMapa(),
          onMapCreated: (MapboxMap mapboxMap) async {
            _mapboxMap = mapboxMap;
            _layerService = MapboxLayerService(_mapboxMap!);
            
            // Configurar posición inicial
            if (ubicacionVM.ubicacionActual != null) {
              _zoomActual = 15.0;
              await _mapboxMap!.setCamera(CameraOptions(
                center: Point(coordinates: Position(
                  ubicacionVM.ubicacionActual!.longitud,
                  ubicacionVM.ubicacionActual!.latitud,
                )),
                zoom: _zoomActual,
              ));
            } else {
              _zoomActual = 14.0;
              await _mapboxMap!.setCamera(CameraOptions(
                center: Point(coordinates: Position(-72.5078, 7.8939)), // Cúcuta
                zoom: _zoomActual,
              ));
            }
          },
          onStyleLoadedListener: (StyleLoadedEventData data) async {
            // Inicializar layers cuando el estilo esté completamente cargado
            await _inicializarLayersGeoJson();
            // Luego actualizar datos
            await _actualizarDatosEnMapa(mapaVM, ubicacionVM);
          },
          onCameraChangeListener: (CameraChangedEventData data) async {
            // Actualizar zoom actual
            if (_mapboxMap != null) {
              try {
                final cameraState = await _mapboxMap!.getCameraState();
                final nuevoZoom = cameraState.zoom;
                if ((nuevoZoom - _zoomActual).abs() > 1.0) {
                  _zoomActual = nuevoZoom;
                  // El texto se ajusta automáticamente con las expresiones del layer
                }
              } catch (e) {
                print('Error obteniendo camera state: $e');
              }
            }
          },
          onTapListener: (MapContentGestureContext context) async {
            // Manejar taps en el mapa para mostrar popups
            if (_mapboxMap != null) {
              try {
                final screenCoord = await _mapboxMap!.pixelForCoordinate(context.point);
                await _manejarTapEnMapa(screenCoord, mapaVM);
              } catch (e) {
                print('Error convirtiendo coordenadas: $e');
                setState(() {
                  _puntoSeleccionado = null;
                });
              }
            }
          },
        ),

        // Panel de información de ubicación
        Positioned(
          top: 16,
          left: 16,
          right: 16,
          child: _buildPanelInfoUbicacion(ubicacionVM),
        ),

        // Popup de punto seleccionado
        if (_puntoSeleccionado != null)
          Positioned(
            top: 100,
            left: 16,
            right: 16,
            child: _buildPopupPunto(_puntoSeleccionado!),
          ),

        // Controles del mapa
        Positioned(
          bottom: 100,
          left: 16,
          child: Column(
            children: [
              // Botón para mostrar lista de puntos
              FloatingActionButton.small(
                heroTag: "mostrarPuntos",
                onPressed: () => _mostrarListaPuntos(mapaVM),
                backgroundColor: _modoOscuro ? Colors.grey[800] : Colors.white,
                child: Icon(
                  Icons.list, 
                  color: _modoOscuro ? Colors.white : ColoresApp.primario
                ),
              ),
              const SizedBox(height: 8),
              // Botón selector de estilos
              FloatingActionButton.small(
                heroTag: "estilos",
                onPressed: () => _mostrarSelectorEstilos(),
                backgroundColor: _modoOscuro ? Colors.grey[800] : Colors.white,
                child: Icon(
                  Icons.layers, 
                  color: _modoOscuro ? Colors.white : ColoresApp.primario
                ),
              ),
              const SizedBox(height: 8),
              // Botón de modo oscuro
              FloatingActionButton.small(
                heroTag: "modoOscuro",
                onPressed: () => _toggleModoOscuro(),
                backgroundColor: _modoOscuro ? Colors.white : Colors.grey[800],
                child: Icon(
                  _modoOscuro ? Icons.light_mode : Icons.dark_mode,
                  color: _modoOscuro ? Colors.black : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Método para obtener el estilo del mapa
  String _obtenerEstiloMapa() {
    if (_mapboxService.tieneTokenConfigurado) {
      // Usar el estilo personalizado por defecto
      try {
        return _mapboxService.obtenerUrlEstiloPersonalizado();
      } catch (e) {
        print('Error obteniendo estilo personalizado: $e');
        // Fallback a estilo predefinido
        return MapboxStyles.OUTDOORS;
      }
    } else {
      // Si no hay token, usar estilo predefinido
      return MapboxStyles.OUTDOORS;
    }
  }

  // Método para mostrar selector de estilos
  void _mostrarSelectorEstilos() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16),
          height: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Seleccionar Estilo de Mapa',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ColoresApp.primario,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: _mapboxService.obtenerEstilosDisponibles().map((estilo) {
                    return ListTile(
                      leading: Icon(
                        estilo['tipo'] == 'personalizado' ? Icons.palette : Icons.map,
                        color: ColoresApp.primario,
                      ),
                      title: Text(estilo['nombre']!),
                      subtitle: Text(estilo['descripcion'] ?? estilo['tipo']!),
                      onTap: () {
                        Navigator.pop(context);
                        _cambiarEstiloMapa(estilo['id']!);
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Método para cambiar el estilo del mapa
  void _cambiarEstiloMapa(String estiloId) async {
    if (_mapboxMap == null || !_mapboxService.tieneTokenConfigurado) return;

    try {
      String estiloUrl;
      
      if (estiloId.contains('/')) {
        // Estilo personalizado
        estiloUrl = "mapbox://styles/$estiloId";
      } else {
        // Estilo predefinido de Mapbox
        estiloUrl = "mapbox://styles/mapbox/$estiloId";
      }

      print('Cambiando a estilo: $estiloUrl');
      await _mapboxMap!.loadStyleURI(estiloUrl);
      
      // Mostrar mensaje de confirmación
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Estilo de mapa actualizado'),
          backgroundColor: ColoresApp.primario,
        ),
      );
    } catch (e) {
      print('Error cambiando estilo: $e');
      _mostrarError('Error al cambiar el estilo del mapa');
    }
  }

  Widget _buildPanelInfoUbicacion(UbicacionViewModel ubicacionVM) {
    if (ubicacionVM.cargandoUbicacion) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            const Text('Obteniendo ubicación GPS...'),
          ],
        ),
      );
    }

    if (ubicacionVM.ubicacionActual != null) {
      final ubicacion = ubicacionVM.ubicacionActual!;
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.location_on, color: ColoresApp.primario, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Tu ubicación GPS',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Lat: ${ubicacion.latitud.toStringAsFixed(4)}°, Lon: ${ubicacion.longitud.toStringAsFixed(4)}°',
              style: TextStyle(fontSize: 12, color: Colors.grey[700]),
            ),
            if (ubicacion.precision != null)
              Text(
                'Precisión: ±${ubicacion.precision!.toStringAsFixed(1)}m',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
          ],
        ),
      );
    }

    return Container();
  }

  Widget _buildListaPuntos(MapaViewModel mapaVM, UbicacionViewModel ubicacionVM) {
    if (ubicacionVM.cargandoUbicacion) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Obteniendo tu ubicación real...'),
          ],
        ),
      );
    }

    if (ubicacionVM.errorUbicacion != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: ColoresApp.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Error: ${ubicacionVM.errorUbicacion}',
              textAlign: TextAlign.center,
              style: TextStyle(color: ColoresApp.error),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ubicacionVM.iniciarSeguimientoUbicacion(),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.blue[100]!,
            Colors.green[100]!,
          ],
        ),
      ),
      child: Column(
        children: [
          // Header con información de ubicación real
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (ubicacionVM.ubicacionActual != null) ...[
                  Row(
                    children: [
                      Icon(Icons.location_on, color: ColoresApp.primario),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Tu ubicación actual',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Lat: ${ubicacionVM.ubicacionActual!.latitud.toStringAsFixed(4)}°',
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                  Text(
                    'Lon: ${ubicacionVM.ubicacionActual!.longitud.toStringAsFixed(4)}°',
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                  if (ubicacionVM.ubicacionActual!.precision != null)
                    Text(
                      'Precisión: ${ubicacionVM.ubicacionActual!.precision?.toStringAsFixed(1) ?? 'N/A'}m',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  const SizedBox(height: 8),
                  // Detectar si estás cerca de Cúcuta
                  if (_estaCercaDeCucuta(ubicacionVM.ubicacionActual!))
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.green, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            '📍 Estás en Cúcuta, Colombia',
                            style: TextStyle(
                              color: Colors.green[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info, color: Colors.orange, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            'Mostrando puntos de Cúcuta como referencia',
                            style: TextStyle(
                              color: Colors.orange[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
          
          // Lista de puntos de interés reales con distancias
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Puntos de interés en Cúcuta (${mapaVM.puntosFiltrados.length})',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: ColoresApp.primario,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  if (mapaVM.puntosFiltrados.isNotEmpty) ...[
                    Expanded(
                      child: ListView.builder(
                        itemCount: mapaVM.puntosFiltrados.length,
                        itemBuilder: (context, index) {
                          final punto = mapaVM.puntosFiltrados[index];
                          return _buildTarjetaPunto(context, punto, ubicacionVM, mapaVM);
                        },
                      ),
                    ),
                  ] else if (mapaVM.cargandoPuntos) ...[
                    const Center(
                      child: Column(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Cargando puntos de Cúcuta...'),
                        ],
                      ),
                    ),
                  ] else ...[
                    const Center(
                      child: Column(
                        children: [
                          Icon(Icons.search_off, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No hay puntos de interés disponibles',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanelBusqueda(MapaViewModel mapaVM) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingDefault),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Barra de búsqueda
          TextField(
            controller: _controladorBusqueda,
            decoration: InputDecoration(
              hintText: 'Buscar lugares en Cúcuta...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _controladorBusqueda.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _controladorBusqueda.clear();
                        mapaVM.limpiarBusqueda();
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.borderRadiusDefault),
              ),
            ),
            onSubmitted: (termino) {
              if (termino.isNotEmpty) {
                mapaVM.buscarPuntos(termino);
              } else {
                mapaVM.limpiarBusqueda();
              }
            },
          ),
          const SizedBox(height: 16),
          
          // Chips de categorías
          Wrap(
            spacing: 8,
            children: [
              ...mapaVM.categoriasDisponibles.map((categoria) {
                final isSelected = mapaVM.categoriaSeleccionada == categoria;
                return FilterChip(
                  label: Text(categoria.toUpperCase()),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected && !isSelected) {
                      mapaVM.filtrarPorCategoria(categoria);
                    } else {
                      mapaVM.limpiarFiltros();
                    }
                  },
                );
              }),
              ActionChip(
                label: const Text('LIMPIAR'),
                onPressed: () {
                  mapaVM.limpiarFiltros();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTarjetaPunto(BuildContext context, PuntoInteres punto, UbicacionViewModel ubicacionVM, MapaViewModel mapaVM) {
    // Calcular distancia si tenemos ubicación
    String textoDistancia = '';
    if (ubicacionVM.ubicacionActual != null) {
      final distancia = ubicacionVM.ubicacionActual!.calcularDistanciaHasta(
        punto.latitud, 
        punto.longitud
      );
      
      if (distancia < 1) {
        textoDistancia = '${(distancia * 1000).toStringAsFixed(0)}m';
      } else {
        textoDistancia = '${distancia.toStringAsFixed(1)}km';
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 3,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DetallePuntoScreen(punto: punto),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nombre y distancia
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      punto.nombre,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (textoDistancia.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: ColoresApp.primario.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        textoDistancia,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: ColoresApp.primario,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              
              const SizedBox(height: 8),
              
              // Categoría y descripción
              Row(
                children: [
                  Icon(
                    _obtenerIconoCategoria(punto.categoria),
                    size: 16,
                    color: _obtenerColorCategoria(punto.categoria),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    punto.categoria.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _obtenerColorCategoria(punto.categoria),
                    ),
                  ),
                ],
              ),
              
              if (punto.descripcion.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  punto.descripcion,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              
              // Dirección
              if (punto.direccion != null && punto.direccion!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.location_on, size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        punto.direccion!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              
              const SizedBox(height: 12),
              
              // Botones de acción
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Coordenadas
                  Expanded(
                    child: Text(
                      '${punto.latitud.toStringAsFixed(4)}, ${punto.longitud.toStringAsFixed(4)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[500],
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  
                  // Botones
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_mostrandoMapa)
                        IconButton(
                          icon: const Icon(Icons.zoom_in, size: 20),
                          onPressed: () => _centrarEnPunto(punto),
                          tooltip: 'Ver en mapa',
                          color: ColoresApp.primario,
                          padding: const EdgeInsets.all(8),
                          constraints: const BoxConstraints(),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFAB() {
    return Consumer2<MapaViewModel, UbicacionViewModel>(
      builder: (context, mapaVM, ubicacionVM, child) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // FAB para mostrar iconos disponibles
            FloatingActionButton.small(
              heroTag: "iconosMapbox",
              onPressed: () => _mostrarPantallaIconos(),
              backgroundColor: ColoresApp.secundario,
              child: const Icon(Icons.palette, color: Colors.white),
            ),
            const SizedBox(height: 8),
            // FAB para actualizar ubicación (centrar en mi ubicación)
            FloatingActionButton.small(
              heroTag: "actualizarUbicacion",
              onPressed: ubicacionVM.cargandoUbicacion 
                  ? null 
                  : () {
                      ubicacionVM.iniciarSeguimientoUbicacion();
                      // También centrar en la ubicación actual si existe
                      if (ubicacionVM.ubicacionActual != null) {
                        _centrarEnMiUbicacion(ubicacionVM);
                      }
                    },
              backgroundColor: ColoresApp.primario,
              child: ubicacionVM.cargandoUbicacion
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(Icons.my_location, color: Colors.white),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPopupPunto(PuntoInteres punto) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _modoOscuro ? Colors.grey[850] : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header con icono y nombre
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _obtenerColorCategoria(punto.categoria),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _obtenerIconoCategoria(punto.categoria),
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      punto.nombre,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _modoOscuro ? Colors.white : Colors.black,
                      ),
                    ),
                    Text(
                      punto.categoria.toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        color: _obtenerColorCategoria(punto.categoria),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.close,
                  color: _modoOscuro ? Colors.white70 : Colors.grey[600],
                ),
                onPressed: () {
                  setState(() {
                    _puntoSeleccionado = null;
                  });
                },
              ),
            ],
          ),
          
          const SizedBox(height: 12),
          
          // Descripción
          Text(
            punto.descripcion,
            style: TextStyle(
              fontSize: 14,
              color: _modoOscuro ? Colors.white70 : Colors.grey[700],
            ),
          ),
          
          if (punto.direccion?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.location_on,
                  size: 16,
                  color: _modoOscuro ? Colors.white70 : Colors.grey[600],
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    punto.direccion!,
                    style: TextStyle(
                      fontSize: 12,
                      color: _modoOscuro ? Colors.white70 : Colors.grey[600],
                    ),
                  ),
                ),
              ],
            ),
          ],
          
          const SizedBox(height: 12),
          
          // Botones de acción
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _centrarEnPunto(punto),
                  icon: const Icon(Icons.center_focus_strong, size: 16),
                  label: const Text('Centrar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ColoresApp.primario,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Métodos auxiliares para el mapa Mapbox con GeoJSON
  Future<void> _inicializarLayersGeoJson() async {
    if (_layerService == null || _mapboxMap == null) return;

    try {
      // Inicializar layers básicos
      await _layerService!.inicializarLayers();
      
      // Cargar automáticamente datos de MongoDB con iconos basados en categoría
      await _cargarDatosMongoDBConIconos();
      
    } catch (e) {
      print('Error inicializando layers GeoJSON: $e');
    }
  }

  /// Carga datos de MongoDB y configura layers automáticos con iconos por categoría
  Future<void> _cargarDatosMongoDBConIconos() async {
    if (_mapboxMap == null) return;
    
    try {
      // Obtener datos GeoJSON desde MongoDB
      final geoJsonFeatures = await _mongoAdapter.obtenerDatosGeoJson();
      
      if (geoJsonFeatures.isNotEmpty) {
        // Configurar layers automáticos con iconos basados en categoría
        await _mapboxService.configurarLayersAutomaticos(_mapboxMap!, geoJsonFeatures);
        
        print('✅ Layers cargados automáticamente: ${geoJsonFeatures.length} puntos');
        
        // Mostrar mensaje de confirmación
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🗺️ Mapa cargado: ${geoJsonFeatures.length} puntos con iconos automáticos'),
              duration: Duration(seconds: 3),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        print('⚠️ No se encontraron datos en MongoDB');
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('⚠️ No hay datos disponibles en la base de datos'),
              duration: Duration(seconds: 2),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Error cargando datos MongoDB: $e');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error conectando con base de datos'),
            duration: Duration(seconds: 3),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _actualizarDatosEnMapa(MapaViewModel mapaVM, UbicacionViewModel ubicacionVM) async {
    if (_layerService == null) return;

    try {
      // Actualizar puntos de interés
      await _layerService!.actualizarPuntos(mapaVM.puntosFiltrados);
      
      // Actualizar ubicación del usuario
      if (ubicacionVM.ubicacionActual != null) {
        await _layerService!.actualizarUbicacionUsuario(
          ubicacionVM.ubicacionActual!.latitud,
          ubicacionVM.ubicacionActual!.longitud,
        );
      }
      
      // Aplicar modo oscuro si está activado
      if (_modoOscuro) {
        await _layerService!.actualizarEstiloModoOscuro(_modoOscuro);
      }
    } catch (e) {
      print('Error actualizando datos en mapa: $e');
    }
  }

  Future<void> _manejarTapEnMapa(ScreenCoordinate punto, MapaViewModel mapaVM) async {
    if (_layerService == null) return;

    try {
      // Intentar obtener información del punto tocado
      final puntoInfo = await _layerService!.obtenerPuntoEnCoordenada(punto);
      
      if (puntoInfo != null) {
        // Buscar el punto completo en la lista
        final puntoEncontrado = mapaVM.puntosFiltrados.firstWhere(
          (p) => p.id == puntoInfo['id'],
          orElse: () => mapaVM.puntosFiltrados.first, // Fallback
        );
        
        setState(() {
          _puntoSeleccionado = puntoEncontrado;
        });
      } else {
        // Cerrar popup si se toca fuera de un marcador
        setState(() {
          _puntoSeleccionado = null;
        });
      }
    } catch (e) {
      print('Error manejando tap en mapa: $e');
      setState(() {
        _puntoSeleccionado = null;
      });
    }
  }

  void _toggleModoOscuro() async {
    setState(() {
      _modoOscuro = !_modoOscuro;
    });

    if (_mapboxMap != null) {
      try {
        // Cambiar estilo del mapa
        final estiloUrl = _modoOscuro 
            ? "mapbox://styles/mapbox/dark-v10"
            : _obtenerEstiloMapa(); // Usar el estilo personalizado por defecto
        
        await _mapboxMap!.loadStyleURI(estiloUrl);
        
        // Actualizar estilo de los layers después de cambiar el estilo
        Future.delayed(const Duration(milliseconds: 500), () async {
          if (_layerService != null) {
            await _inicializarLayersGeoJson();
            final mapaVM = Provider.of<MapaViewModel>(context, listen: false);
            final ubicacionVM = Provider.of<UbicacionViewModel>(context, listen: false);
            await _actualizarDatosEnMapa(mapaVM, ubicacionVM);
          }
        });
      } catch (e) {
        print('Error cambiando modo oscuro: $e');
      }
    }
  }

  void _mostrarListaPuntos(MapaViewModel mapaVM) {
    // Por ahora simplemente centrar en todos los puntos
    if (_layerService != null && mapaVM.puntosFiltrados.isNotEmpty) {
      _layerService!.ajustarVistaAPuntos(mapaVM.puntosFiltrados);
    }
  }

  void _centrarEnMiUbicacion(UbicacionViewModel ubicacionVM) {
    if (_mapboxMap != null && ubicacionVM.ubicacionActual != null) {
      _zoomActual = 16.0;
      _mapboxMap!.flyTo(
        CameraOptions(
          center: Point(coordinates: Position(
            ubicacionVM.ubicacionActual!.longitud,
            ubicacionVM.ubicacionActual!.latitud,
          )),
          zoom: _zoomActual,
        ),
        MapAnimationOptions(duration: 1000),
      );
    }
  }

  void _centrarEnPunto(PuntoInteres punto) {
    if (_mapboxMap != null) {
      _zoomActual = 18.0;
      _mapboxMap!.flyTo(
        CameraOptions(
          center: Point(coordinates: Position(punto.longitud, punto.latitud)),
          zoom: _zoomActual,
        ),
        MapAnimationOptions(duration: 1000),
      );
    }
  }

  // Métodos auxiliares generales
  bool _estaCercaDeCucuta(ubicacion) {
    // Centro de Cúcuta: 7.8939, -72.5078
    double distanciaKm = ubicacion.calcularDistanciaHasta(7.8939, -72.5078);
    return distanciaKm <= 50; // Dentro de 50km de Cúcuta
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: ColoresApp.error,
      ),
    );
  }

  Color _obtenerColorCategoria(String categoria) {
    final colores = PuntosInteresConstants.coloresCategorias;
    String colorHex = colores[categoria] ?? '#2196F3';
    return Color(int.parse(colorHex.substring(1, 7), radix: 16) + 0xFF000000);
  }

  /// Muestra la pantalla con información de iconos disponibles
  void _mostrarPantallaIconos() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PantallaIconosMapbox(),
      ),
    );
  }

  /// Muestra mensaje de confirmación del sistema de iconos
  void _mostrarMensajeIconosActivos() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.palette, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('🎨 Sistema de iconos activo! Puntos con símbolos por categoría'),
            ),
            TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                _mostrarPantallaIconos();
              },
              child: const Text(
                'VER',
                style: TextStyle(color: Colors.yellow, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        backgroundColor: ColoresApp.secundario,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'CERRAR',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  IconData _obtenerIconoCategoria(String categoria) {
    return _iconosPorCategoria[categoria.toLowerCase()] ?? Icons.place;
  }
}