# flutter_geolocalization

# GeoPoints - Aplicación de Geolocalización con Flutter

Una aplicación móvil desarrollada con Flutter que utiliza geolocalización para mostrar puntos de interés cercanos usando la API de Mapbox, implementada con arquitectura MVVM.

## Características

- 🗺️ Integración con Mapbox para mapas interactivos
- 📍 Geolocalización en tiempo real
- 🎯 Búsqueda de puntos de interés cercanos
- ⭐ Sistema de favoritos
- 🔍 Búsqueda y filtrado de lugares
- 📱 Arquitectura MVVM limpia y escalable
- 🎨 Interfaz de usuario moderna y responsiva

## Estructura del Proyecto

```
lib/
├── main.dart                    # Punto de entrada de la aplicación
├── models/                      # Modelos de datos
│   ├── punto_interes.dart      # Modelo para puntos de interés
│   └── ubicacion.dart          # Modelo para ubicaciones
├── services/                    # Servicios de datos
│   ├── geolocalizacion_service.dart    # Servicio de geolocalización
│   ├── mapbox_service.dart            # Servicio de Mapbox API
│   └── puntos_interes_service.dart    # Servicio de puntos de interés
├── viewmodels/                  # ViewModels (lógica de presentación)
│   ├── ubicacion_viewmodel.dart       # ViewModel de ubicación
│   └── mapa_viewmodel.dart           # ViewModel del mapa
├── views/                       # Pantallas de la aplicación
│   ├── splash_screen.dart            # Pantalla de carga
│   ├── mapa_screen.dart              # Pantalla principal del mapa
│   └── detalle_punto_screen.dart     # Pantalla de detalles
└── utils/
    └── constantes.dart          # Constantes y configuración
```

## Configuración

### 1. Dependencias

Agrega las siguientes dependencias a tu archivo `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # Estado y arquitectura
  provider: ^6.1.1
  
  # Geolocalización
  geolocator: ^10.1.0
  permission_handler: ^11.1.0
  
  # Mapas (elige uno)
  mapbox_gl: ^0.15.0  # Para Mapbox
  # google_maps_flutter: ^2.5.0  # Alternativa con Google Maps
  
  # HTTP y JSON
  http: ^1.1.0
  
  # Utilidades
  url_launcher: ^6.2.1
  share_plus: ^7.2.1

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.1
```

### 2. Token de Mapbox

1. Regístrate en [Mapbox](https://www.mapbox.com/)
2. Obtén tu token de acceso público
3. Reemplaza `TU_TOKEN_DE_MAPBOX_AQUI` en `lib/utils/constantes.dart`:

```dart
class MapboxConstants {
  static const String accessToken = 'pk.eyJ1IjoieW91cnVzZXJuYW1lIiwiYSI6InlvdXJhY2Nlc3N0b2tlbiJ9.example';
  // ... resto de constantes
}
```

### 3. Permisos de Android

Agrega los siguientes permisos en `android/app/src/main/AndroidManifest.xml`:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- Permisos de ubicación -->
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
    
    <application
        android:label="GeoPoints"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">
        
        <!-- Configuración de Mapbox (si usas mapbox_gl) -->
        <meta-data 
            android:name="com.mapbox.token" 
            android:value="TU_TOKEN_DE_MAPBOX_AQUI" />
        
        <!-- ... resto de la configuración -->
    </application>
</manifest>
```

### 4. Permisos de iOS

Agrega las siguientes entradas en `ios/Runner/Info.plist`:

```xml
<dict>
    <!-- Otros entries -->
    
    <!-- Permisos de ubicación -->
    <key>NSLocationWhenInUseUsageDescription</key>
    <string>Esta app necesita acceso a tu ubicación para mostrar puntos de interés cercanos.</string>
    
    <key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
    <string>Esta app necesita acceso a tu ubicación para mostrar puntos de interés cercanos.</string>
    
    <!-- Token de Mapbox (si usas mapbox_gl) -->
    <key>MGLMapboxAccessToken</key>
    <string>TU_TOKEN_DE_MAPBOX_AQUI</string>
</dict>
```

## Instalación y Ejecución

1. Clona el repositorio:
```bash
git clone <tu-repositorio>
cd flutter_geolocalization
```

2. Instala las dependencias:
```bash
flutter pub get
```

3. Configura tu token de Mapbox (ver sección anterior)

4. Ejecuta la aplicación:
```bash
flutter run
```

## Uso

### Funcionalidades Principales

1. **Vista del Mapa**: Pantalla principal que muestra tu ubicación y puntos de interés cercanos
2. **Búsqueda**: Busca lugares específicos usando la barra de búsqueda
3. **Filtros**: Filtra puntos por categoría y distancia
4. **Favoritos**: Marca lugares como favoritos para acceso rápido
5. **Detalles**: Ve información detallada de cada punto de interés
6. **Navegación**: Obtén direcciones usando apps de mapas externas

### Arquitectura MVVM

La aplicación utiliza el patrón MVVM (Model-View-ViewModel):

- **Models**: Representan los datos (Ubicacion, PuntoInteres)
- **Views**: Pantallas de la interfaz de usuario
- **ViewModels**: Lógica de presentación y estado de la UI
- **Services**: Servicios para acceder a datos externos (APIs, GPS)

## Personalización

### Agregar Nuevas Categorías

Modifica el array `categorias` en `lib/utils/constantes.dart`:

```dart
static const List<String> categorias = [
  'restaurante',
  'gasolinera',
  'hospital',
  'tu_nueva_categoria', // Agregar aquí
  // ...
];
```

### Cambiar Estilos de Mapa

Modifica el enum `TipoVistaMapa` y el método `_obtenerIdEstilo` en `MapaViewModel` para agregar nuevos estilos.

### Personalizar UI

Los colores, espaciados y otros elementos de UI se pueden modificar en:
- `lib/utils/constantes.dart` - Constantes de diseño
- `lib/main.dart` - Tema principal de la aplicación

## Evaluación de Rendimiento

La aplicación incluye optimizaciones para diferentes entornos:

### Urbano
- Cache inteligente de puntos cercanos
- Límite de marcadores mostrados simultáneamente
- Actualización eficiente de ubicación

### Rural
- Aumento automático del radio de búsqueda
- Manejo de conexiones lentas
- Cache offline básico

### Interiores
- Configuración de timeout apropiada
- Fallback a última ubicación conocida
- Indicadores de precisión de GPS

## Limitaciones Conocidas

1. **Token de Mapbox**: Requiere configuración manual del token
2. **Datos Simulados**: Los puntos de interés son generados para demo
3. **Mapas sin Provider**: La implementación actual no usa el patrón Provider (comentado para evitar errores sin dependencias)

## Próximos Pasos

Para completar la implementación:

1. **Instalar dependencias**: Agregar las dependencias listadas en pubspec.yaml
2. **Configurar Mapbox**: Implementar widgets de mapa reales
3. **API Real**: Conectar con APIs reales de puntos de interés
4. **Provider**: Descomentar el código de Provider para manejo de estado
5. **Testing**: Agregar pruebas unitarias e de integración
6. **CI/CD**: Configurar pipeline de despliegue

## Contribución

1. Fork el proyecto
2. Crea una rama para tu feature (`git checkout -b feature/AmazingFeature`)
3. Commit tus cambios (`git commit -m 'Add some AmazingFeature'`)
4. Push a la rama (`git push origin feature/AmazingFeature`)
5. Abre un Pull Request

## Licencia

Este proyecto está bajo la Licencia MIT - ve el archivo [LICENSE](LICENSE) para más detalles.

## Contacto

- **Desarrollador**: Tu Nombre
- **Email**: tu.email@ejemplo.com
- **Proyecto**: [https://github.com/tuusuario/flutter_geolocalization](https://github.com/tuusuario/flutter_geolocalization)

---

**Nota**: Esta es una aplicación de demostración para propósitos educativos. Para uso en producción, asegúrate de implementar las medidas de seguridad apropiadas y usar APIs de producción.
