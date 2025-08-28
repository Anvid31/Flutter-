import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/punto_interes.dart';
import '../models/ubicacion.dart';
import '../services/mapbox_service.dart';
import '../services/puntos_interes_service.dart';
import '../utils/constantes.dart';
import 'ubicacion_viewmodel.dart';

class MapaViewModel extends ChangeNotifier {
  final MapboxService _mapboxService = MapboxService();
  final PuntosInteresService _puntosService = PuntosInteresService();
  final UbicacionViewModel _ubicacionViewModel;

  // Estado del mapa
  List<PuntoInteres> _puntosInteres = [];
  List<PuntoInteres> _puntosFiltrados = [];
  PuntoInteres? _puntoSeleccionado;
  String _categoriaFiltro = '';
  double _radioFiltro = PuntosInteresConstants.radioDefaultBusqueda;
  TipoVistaMapa _tipoVista = TipoVistaMapa.calles;
  bool _cargandoPuntos = false;
  String? _errorMapa;

  // Control de mapa
  double _zoom = 15.0;
  Ubicacion? _centroMapa;
  bool _siguiendoUsuario = false;

  MapaViewModel(this._ubicacionViewModel) {
    _inicializar();
  }

  // Getters públicos
  List<PuntoInteres> get puntosInteres => _puntosFiltrados;
  List<PuntoInteres> get puntosFiltrados => _puntosFiltrados;
  PuntoInteres? get puntoSeleccionado => _puntoSeleccionado;
  String get categoriaFiltro => _categoriaFiltro;
  String get categoriaSeleccionada => _categoriaFiltro;
  double get radioFiltro => _radioFiltro;
  TipoVistaMapa get tipoVista => _tipoVista;
  bool get cargandoPuntos => _cargandoPuntos;
  String? get errorMapa => _errorMapa;
  double get zoom => _zoom;
  Ubicacion? get centroMapa => _centroMapa;
  bool get siguiendoUsuario => _siguiendoUsuario;

  bool get hayPuntos => _puntosInteres.isNotEmpty;
  int get cantidadPuntos => _puntosFiltrados.length;
  List<String> get categoriasDisponibles => _puntosService.obtenerCategorias();

  /// Inicializa el ViewModel
  void _inicializar() {
    // Configurar token de Mapbox
    _mapboxService.configurarToken(MapboxConstants.accessToken);
    
    // Escuchar cambios en la ubicación del usuario
    _ubicacionViewModel.addListener(_onUbicacionUsuarioCambio);
    
    // Si ya hay una ubicación, cargar puntos iniciales
    if (_ubicacionViewModel.tieneUbicacion) {
      _actualizarCentroMapa(_ubicacionViewModel.ubicacionActual!);
      cargarPuntosInteresCercanos();
    }
  }

  /// Carga puntos de interés cercanos a la ubicación actual
  Future<void> cargarPuntosInteresCercanos() async {
    if (!_ubicacionViewModel.tieneUbicacion) {
      _setError('No se puede cargar puntos sin ubicación');
      return;
    }

    _setCargandoPuntos(true);
    _setError(null);

    try {
      List<PuntoInteres> puntos = await _puntosService.obtenerPuntosCercanos(
        _ubicacionViewModel.ubicacionActual!,
        categoria: _categoriaFiltro.isEmpty ? null : _categoriaFiltro,
        radioKm: _radioFiltro,
      );

      _puntosInteres = puntos;
      _aplicarFiltros();
      
    } catch (e) {
      _setError('Error al cargar puntos: $e');
    } finally {
      _setCargandoPuntos(false);
    }
  }

  /// Busca puntos por término de búsqueda
  Future<void> buscarPuntos(String termino) async {
    if (!_ubicacionViewModel.tieneUbicacion) {
      _setError('No se puede buscar sin ubicación');
      return;
    }

    _setCargandoPuntos(true);
    _setError(null);

    try {
      List<PuntoInteres> resultados = await _puntosService.buscarPuntos(
        termino,
        ubicacionReferencia: _ubicacionViewModel.ubicacionActual!,
        radioKm: _radioFiltro,
      );

      _puntosInteres = resultados;
      _aplicarFiltros();
      
    } catch (e) {
      _setError('Error en búsqueda: $e');
    } finally {
      _setCargandoPuntos(false);
    }
  }

  /// Selecciona un punto de interés
  void seleccionarPunto(PuntoInteres punto) {
    _puntoSeleccionado = punto;
    
    // Centrar mapa en el punto seleccionado
    _actualizarCentroMapa(Ubicacion(
      latitud: punto.latitud,
      longitud: punto.longitud,
      timestamp: DateTime.now(),
    ));
    
    // Detener seguimiento del usuario si estaba activo
    _setSiguiendoUsuario(false);
    
    notifyListeners();
  }

  /// Deselecciona el punto actual
  void deseleccionarPunto() {
    _puntoSeleccionado = null;
    notifyListeners();
  }

  /// Cambia el filtro de categoría
  void cambiarCategoriaFiltro(String categoria) {
    _categoriaFiltro = categoria;
    _aplicarFiltros();
    notifyListeners();
  }

  /// Cambia el radio de búsqueda
  void cambiarRadioFiltro(double radio) {
    _radioFiltro = radio.clamp(0.5, PuntosInteresConstants.radioMaximoBusqueda);
    cargarPuntosInteresCercanos(); // Recargar con nuevo radio
  }

  /// Cambia el tipo de vista del mapa
  void cambiarTipoVista(TipoVistaMapa tipo) {
    _tipoVista = tipo;
    notifyListeners();
  }

  /// Activa/desactiva el seguimiento del usuario
  void toggleSeguimientoUsuario() {
    _setSiguiendoUsuario(!_siguiendoUsuario);
    
    if (_siguiendoUsuario && _ubicacionViewModel.tieneUbicacion) {
      _actualizarCentroMapa(_ubicacionViewModel.ubicacionActual!);
    }
  }

  /// Centra el mapa en la ubicación del usuario
  void centrarEnUsuario() {
    if (_ubicacionViewModel.tieneUbicacion) {
      _actualizarCentroMapa(_ubicacionViewModel.ubicacionActual!);
      _setSiguiendoUsuario(true);
    }
  }

  /// Centra el mapa en un punto específico
  void centrarEnPunto(PuntoInteres punto) {
    _actualizarCentroMapa(Ubicacion(
      latitud: punto.latitud,
      longitud: punto.longitud,
      timestamp: DateTime.now(),
    ));
    _setSiguiendoUsuario(false);
  }

  /// Cambia el nivel de zoom
  void cambiarZoom(double nuevoZoom) {
    _zoom = nuevoZoom.clamp(MapboxConstants.minZoom.toDouble(), MapboxConstants.maxZoom.toDouble());
    notifyListeners();
  }

  /// Gestión de favoritos
  void toggleFavorito(PuntoInteres punto) {
    _puntosService.toggleFavorito(punto.id);
    notifyListeners();
  }

  bool esFavorito(PuntoInteres punto) {
    return _puntosService.esFavorito(punto.id);
  }

  /// Obtiene solo los puntos favoritos
  List<PuntoInteres> obtenerFavoritos() {
    return _puntosService.obtenerFavoritos();
  }

  /// Refresca los datos del mapa
  Future<void> refrescar() async {
    await cargarPuntosInteresCercanos();
  }

  /// Obtiene la URL del estilo de mapa actual
  String obtenerUrlEstiloMapa() {
    String estiloId = _obtenerIdEstilo(_tipoVista);
    return _mapboxService.obtenerUrlTiles(estilo: estiloId);
  }

  /// Obtiene estadísticas de los puntos actuales
  Map<String, dynamic> obtenerEstadisticas() {
    Map<String, int> estadisticasCategorias = {};
    for (var punto in _puntosFiltrados) {
      estadisticasCategorias[punto.categoria] = 
          (estadisticasCategorias[punto.categoria] ?? 0) + 1;
    }

    return {
      'total_puntos': _puntosFiltrados.length,
      'puntos_favoritos': _puntosService.favoritos.length,
      'categorias': estadisticasCategorias,
      'radio_actual': _radioFiltro,
      'categoria_filtro': _categoriaFiltro,
    };
  }

  /// Limpia la búsqueda actual y muestra todos los puntos
  void limpiarBusqueda() {
    _aplicarFiltros();
    notifyListeners();
  }

  /// Filtra puntos por categoría específica
  void filtrarPorCategoria(String categoria) {
    cambiarCategoriaFiltro(categoria);
  }

  /// Limpia todos los filtros aplicados
  void limpiarFiltros() {
    _categoriaFiltro = '';
    _aplicarFiltros();
    notifyListeners();
  }

  /// Aplica filtros a los puntos de interés
  void _aplicarFiltros() {
    List<PuntoInteres> puntosFiltrados = List.from(_puntosInteres);

    // Filtrar por categoría si está seleccionada
    if (_categoriaFiltro.isNotEmpty) {
      puntosFiltrados = puntosFiltrados.where(
        (punto) => punto.categoria.toLowerCase().contains(_categoriaFiltro.toLowerCase())
      ).toList();
    }

    // Ordenar por distancia si hay ubicación del usuario
    if (_ubicacionViewModel.tieneUbicacion) {
      puntosFiltrados = _puntosService.ordenarPorDistancia(
        puntosFiltrados,
        _ubicacionViewModel.ubicacionActual!,
      );
    }

    // Limitar cantidad para optimizar rendimiento
    if (puntosFiltrados.length > RendimientoConstants.maxPuntosEnMapa) {
      puntosFiltrados = puntosFiltrados.take(RendimientoConstants.maxPuntosEnMapa).toList();
    }

    _puntosFiltrados = puntosFiltrados;
  }

  /// Maneja cambios en la ubicación del usuario
  void _onUbicacionUsuarioCambio() {
    if (_ubicacionViewModel.tieneUbicacion) {
      // Si estamos siguiendo al usuario, actualizar centro del mapa
      if (_siguiendoUsuario) {
        _actualizarCentroMapa(_ubicacionViewModel.ubicacionActual!);
      }
      
      // Recargar puntos si es necesario
      if (_puntosInteres.isEmpty) {
        cargarPuntosInteresCercanos();
      }
    }
  }

  /// Actualiza el centro del mapa
  void _actualizarCentroMapa(Ubicacion ubicacion) {
    _centroMapa = ubicacion;
    notifyListeners();
  }

  /// Establece el estado de carga
  void _setCargandoPuntos(bool cargando) {
    _cargandoPuntos = cargando;
    notifyListeners();
  }

  /// Establece el seguimiento del usuario
  void _setSiguiendoUsuario(bool siguiendo) {
    _siguiendoUsuario = siguiendo;
    notifyListeners();
  }

  /// Establece el error actual
  void _setError(String? error) {
    _errorMapa = error;
    if (error != null) {
      debugPrint('MapaViewModel Error: $error');
    }
    notifyListeners();
  }

  /// Obtiene el ID del estilo según el tipo de vista
  String _obtenerIdEstilo(TipoVistaMapa tipo) {
    switch (tipo) {
      case TipoVistaMapa.calles:
        return 'streets-v11';
      case TipoVistaMapa.satelite:
        return 'satellite-v9';
      case TipoVistaMapa.terreno:
        return 'outdoors-v11';
      case TipoVistaMapa.hibrido:
        return 'satellite-streets-v11';
    }
  }

  /// Limpia los datos del mapa
  void limpiar() {
    _puntosInteres.clear();
    _puntosFiltrados.clear();
    _puntoSeleccionado = null;
    _setError(null);
    notifyListeners();
  }

  /// Limpia el error actual
  void limpiarError() {
    _setError(null);
  }

  @override
  void dispose() {
    _ubicacionViewModel.removeListener(_onUbicacionUsuarioCambio);
    super.dispose();
  }
}
