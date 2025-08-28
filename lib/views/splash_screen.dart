import 'package:flutter/material.dart';
import '../utils/constantes.dart';
// import '../viewmodels/ubicacion_viewmodel.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoAnimationController;
  late AnimationController _textAnimationController;
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _logoOpacityAnimation;
  late Animation<double> _textOpacityAnimation;

  bool _inicializacionCompleta = false;
  String _estadoActual = 'Iniciando...';
  double _progreso = 0.0;

  @override
  void initState() {
    super.initState();
    _configurarAnimaciones();
    _iniciarAnimaciones();
    _inicializarApp();
  }

  void _configurarAnimaciones() {
    _logoAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _textAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _logoScaleAnimation = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _logoAnimationController,
      curve: Curves.elasticOut,
    ));

    _logoOpacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _logoAnimationController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
    ));

    _textOpacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _textAnimationController,
      curve: Curves.easeIn,
    ));
  }

  void _iniciarAnimaciones() {
    _logoAnimationController.forward();
    
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        _textAnimationController.forward();
      }
    });
  }

  Future<void> _inicializarApp() async {
    try {
      // Simular inicialización paso a paso
      await _ejecutarPasoInicializacion(
        'Configurando servicios...',
        0.2,
        Duration(milliseconds: 500),
      );

      await _ejecutarPasoInicializacion(
        'Verificando permisos...',
        0.4,
        Duration(milliseconds: 800),
      );

      await _ejecutarPasoInicializacion(
        'Conectando con Mapbox...',
        0.6,
        Duration(milliseconds: 600),
      );

      await _ejecutarPasoInicializacion(
        'Obteniendo ubicación...',
        0.8,
        Duration(milliseconds: 1000),
      );

      await _ejecutarPasoInicializacion(
        'Finalizando...',
        1.0,
        Duration(milliseconds: 400),
      );

      _inicializacionCompleta = true;

      // Esperar un poco más para que se vea la animación completa
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        _navegarAMapaPrincipal();
      }
    } catch (e) {
      if (mounted) {
        _mostrarErrorInicializacion(e.toString());
      }
    }
  }

  Future<void> _ejecutarPasoInicializacion(
    String mensaje,
    double progreso,
    Duration duracion,
  ) async {
    if (mounted) {
      setState(() {
        _estadoActual = mensaje;
        _progreso = progreso;
      });
    }
    await Future.delayed(duracion);
  }

  void _navegarAMapaPrincipal() {
    Navigator.pushReplacementNamed(context, RutasApp.mapa);
  }

  void _mostrarErrorInicializacion(String error) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 8),
              Text('Error de inicialización'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Se produjo un error al inicializar la aplicación:'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  error,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _reiniciarInicializacion();
              },
              child: const Text('Reintentar'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _navegarAMapaPrincipal(); // Intentar navegar de todas formas
              },
              child: const Text('Continuar'),
            ),
          ],
        );
      },
    );
  }

  void _reiniciarInicializacion() {
    setState(() {
      _inicializacionCompleta = false;
      _estadoActual = 'Reiniciando...';
      _progreso = 0.0;
    });
    _inicializarApp();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).primaryColor,
              Theme.of(context).primaryColor.withOpacity(0.8),
              Colors.white,
            ],
            stops: const [0.0, 0.6, 1.0],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 2),
                _buildLogo(),
                const SizedBox(height: 32),
                _buildAppName(),
                const SizedBox(height: 16),
                _buildSubtitle(),
                const Spacer(flex: 2),
                _buildProgressSection(),
                const SizedBox(height: 48),
                _buildVersionInfo(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return AnimatedBuilder(
      animation: _logoAnimationController,
      builder: (context, child) {
        return Transform.scale(
          scale: _logoScaleAnimation.value,
          child: Opacity(
            opacity: _logoOpacityAnimation.value,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.map,
                size: 60,
                color: Colors.blue,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAppName() {
    return AnimatedBuilder(
      animation: _textAnimationController,
      builder: (context, child) {
        return Opacity(
          opacity: _textOpacityAnimation.value,
          child: Column(
            children: [
              Text(
                AppConstants.nombreApp,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      color: Colors.black.withOpacity(0.3),
                      offset: const Offset(0, 2),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSubtitle() {
    return AnimatedBuilder(
      animation: _textAnimationController,
      builder: (context, child) {
        return Opacity(
          opacity: _textOpacityAnimation.value * 0.8,
          child: Text(
            'Encuentra lugares cercanos',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white70,
              fontWeight: FontWeight.w300,
            ),
          ),
        );
      },
    );
  }

  Widget _buildProgressSection() {
    return AnimatedBuilder(
      animation: _textAnimationController,
      builder: (context, child) {
        return Opacity(
          opacity: _textOpacityAnimation.value,
          child: Column(
            children: [
              Container(
                width: 280,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(AppConstants.borderRadiusDefault),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      _estadoActual,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    LinearProgressIndicator(
                      value: _progreso,
                      backgroundColor: Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Theme.of(context).primaryColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${(_progreso * 100).toInt()}%',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildVersionInfo() {
    return AnimatedBuilder(
      animation: _textAnimationController,
      builder: (context, child) {
        return Opacity(
          opacity: _textOpacityAnimation.value * 0.6,
          child: Text(
            'Versión ${AppConstants.versionApp}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white60,
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _logoAnimationController.dispose();
    _textAnimationController.dispose();
    super.dispose();
  }
}
