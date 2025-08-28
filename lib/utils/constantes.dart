import 'package:flutter/material.dart';

class MapboxConstants {
  // Token de acceso de Mapbox (debe configurarse con tu token real)
  static const String accessToken = 'pk.eyJ1IjoiZGF2aWQzMTA3IiwiYSI6ImNtZWJ0M2U1dzFhYXAyaW9jcnN2bDRqdGoifQ.uGaZrTGlq2wRX2wnz5vSTA';
  
  // URLs base de la API
  static const String baseUrl = 'https://api.mapbox.com';
  static const String stylesBaseUrl = 'https://api.mapbox.com/styles/v1';
  static const String geocodingBaseUrl = 'https://api.mapbox.com/geocoding/v5';
  static const String directionsBaseUrl = 'https://api.mapbox.com/directions/v5';
  
  // Estilos de mapa disponibles
  static const Map<String, String> estilosMapa = {
    'streets': 'mapbox/streets-v11',
    'satellite': 'mapbox/satellite-v9',
    'outdoors': 'mapbox/outdoors-v11',
    'light': 'mapbox/light-v10',
    'dark': 'mapbox/dark-v10',
  };
  
  // Configuración de tiles
  static const int tileSize = 256;
  static const int maxZoom = 18;
  static const int minZoom = 1;
}

// Configuración de geolocalización
class GeolocalizacionConstants {
  // Tiempos de timeout
  static const Duration timeoutUbicacion = Duration(seconds: 15);
  static const Duration timeoutSeguimiento = Duration(seconds: 30);
  
  // Configuración de precisión
  static const double distanciaMinimaCambio = 10.0; // metros
  static const Duration intervaloActualizacion = Duration(seconds: 5);
  
  // Límites geográficos
  static const double latitudMin = -85.0511;
  static const double latitudMax = 85.0511;
  static const double longitudMin = -180.0;
  static const double longitudMax = 180.0;
}

// Configuración de puntos de interés
class PuntosInteresConstants {
  // Cache
  static const Duration tiempoExpiracionCache = Duration(minutes: 30);
  static const int limitePuntosPorConsulta = 100;
  
  // Búsqueda
  static const double radioDefaultBusqueda = 5.0; // km
  static const double radioMaximoBusqueda = 50.0; // km
  
  // Categorías predefinidas
  static const List<String> categorias = [
    'restaurante',
    'gasolinera',
    'hospital',
    'banco',
    'farmacia',
    'supermercado',
    'hotel',
    'escuela',
    'parque',
    'museo',
  ];
  
  // Colores para categorías (para usar en el mapa)
  static const Map<String, String> coloresCategorias = {
    'restaurante': '#FF6B6B',
    'gasolinera': '#4ECDC4',
    'hospital': '#45B7D1',
    'banco': '#96CEB4',
    'farmacia': '#FFEAA7',
    'supermercado': '#DDA0DD',
    'hotel': '#98D8C8',
    'escuela': '#F7DC6F',
    'parque': '#82E0AA',
    'museo': '#F1948A',
  };
}

// Configuración de la aplicación
class AppConstants {
  // Información de la app
  static const String nombreApp = 'GeoPoints';
  static const String versionApp = '1.0.0';
  
  // Configuración de UI
  static const double paddingDefault = 16.0;
  static const double paddingPequeno = 8.0;
  static const double paddingGrande = 24.0;
  
  static const double borderRadiusDefault = 12.0;
  static const double borderRadiusPequeno = 6.0;
  static const double borderRadiusGrande = 20.0;
  
  // Duraciones de animaciones
  static const Duration animacionRapida = Duration(milliseconds: 200);
  static const Duration animacionNormal = Duration(milliseconds: 300);
  static const Duration animacionLenta = Duration(milliseconds: 500);
  
  // Mensajes de error comunes
  static const String errorConexion = 'Error de conexión. Verifica tu internet.';
  static const String errorUbicacion = 'No se pudo obtener la ubicación.';
  static const String errorPermisos = 'Permisos de ubicación requeridos.';
  static const String errorTokenMapbox = 'Token de Mapbox no configurado.';
}

// Colores de la aplicación
class ColoresApp {
  static const Color primario = Color(0xFF2196F3);
  static const Color secundario = Color(0xFF03DAC6);
  static const Color error = Color(0xFFB00020);
  static const Color exito = Color(0xFF4CAF50);
  static const Color advertencia = Color(0xFFFF9800);
  static const Color info = Color(0xFF2196F3);
  
  static const Color fondoPrimario = Color(0xFFFFFFFF);
  static const Color fondoSecundario = Color(0xFFF5F5F5);
  static const Color textoEscuro = Color(0xFF212121);
  static const Color textoClaro = Color(0xFF757575);
}

// Rutas de navegación
class RutasApp {
  static const String inicio = '/';
  static const String mapa = '/mapa';
  static const String detallePunto = '/detalle';
  static const String favoritos = '/favoritos';
  static const String configuracion = '/configuracion';
  static const String acercaDe = '/acerca-de';
}

// Configuración de rendimiento
class RendimientoConstants {
  // Límites para optimizar rendimiento
  static const int maxPuntosEnMapa = 50;
  static const int maxPuntosEnCache = 500;
  
  // Configuración de imágenes
  static const int calidadImagenMapa = 85;
  static const int maxTamanoImagenKB = 500;
  
  // Configuración de red
  static const Duration timeoutHttp = Duration(seconds: 10);
  static const int maxReintentos = 3;
}

// Tipos de marcadores para el mapa
enum TipoMarcador {
  ubicacionUsuario,
  puntoInteres,
  favorito,
  seleccionado,
}

// Estados de la aplicación
enum EstadoApp {
  cargando,
  listo,
  error,
  sinPermisos,
  sinConexion,
}

// Tipos de vista del mapa
enum TipoVistaMapa {
  calles,
  satelite,
  terreno,
  hibrido,
}

// Niveles de precisión de ubicación
enum PrecisionUbicacion {
  baja,
  media,
  alta,
  mejorDisponible,
}

// Utilidades para convertir enums a strings y viceversa
extension TipoMarcadorExtension on TipoMarcador {
  String get nombre {
    switch (this) {
      case TipoMarcador.ubicacionUsuario:
        return 'Ubicación del usuario';
      case TipoMarcador.puntoInteres:
        return 'Punto de interés';
      case TipoMarcador.favorito:
        return 'Favorito';
      case TipoMarcador.seleccionado:
        return 'Seleccionado';
    }
  }
}

extension EstadoAppExtension on EstadoApp {
  String get mensaje {
    switch (this) {
      case EstadoApp.cargando:
        return 'Cargando...';
      case EstadoApp.listo:
        return 'Listo';
      case EstadoApp.error:
        return 'Error';
      case EstadoApp.sinPermisos:
        return 'Sin permisos de ubicación';
      case EstadoApp.sinConexion:
        return 'Sin conexión a internet';
    }
  }
}
