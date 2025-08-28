import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'utils/constantes.dart';
import 'viewmodels/ubicacion_viewmodel.dart';
import 'viewmodels/mapa_viewmodel.dart';
import 'views/splash_screen.dart';
import 'views/mapa_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inicializar Mapbox SDK
  MapboxOptions.setAccessToken(MapboxConstants.accessToken);
  
  // Configurar la orientación de la app
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  // Configurar la barra de estado
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const GeoPointsApp());
}

class GeoPointsApp extends StatelessWidget {
  const GeoPointsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UbicacionViewModel()),
        ChangeNotifierProvider(
          create: (context) => MapaViewModel(
            Provider.of<UbicacionViewModel>(context, listen: false),
          ),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.nombreApp,
        debugShowCheckedModeBanner: false,
        theme: _buildTheme(),
        initialRoute: RutasApp.inicio,
        routes: _buildRoutes(),
      ),
    );
  }

  ThemeData _buildTheme() {
    return ThemeData(
      primarySwatch: Colors.blue,
      primaryColor: Colors.blue.shade600,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.blue.shade600,
        brightness: Brightness.light,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.blue.shade600,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue.shade600,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusDefault),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.blue.shade600,
          side: BorderSide(color: Colors.blue.shade600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusDefault),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusDefault),
        ),
        margin: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingDefault,
          vertical: AppConstants.paddingPequeno,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: Colors.blue.shade600,
        foregroundColor: Colors.white,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.grey.shade200,
        selectedColor: Colors.blue.shade100,
        secondarySelectedColor: Colors.blue.shade600,
        labelStyle: const TextStyle(color: Colors.black87),
        secondaryLabelStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusDefault),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusDefault),
          borderSide: BorderSide(color: Colors.blue.shade600, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  Map<String, WidgetBuilder> _buildRoutes() {
    return {
      RutasApp.inicio: (context) => const SplashScreen(),
      RutasApp.mapa: (context) => const MapaScreen(),
      // RutasApp.favoritos: (context) => const FavoritosScreen(),
      // RutasApp.configuracion: (context) => const ConfiguracionScreen(),
      // RutasApp.acercaDe: (context) => const AcercaDeScreen(),
    };
  }
}
