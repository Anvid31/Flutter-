import 'package:flutter/material.dart';
// import 'package:flutter_map/flutter_map.dart';
// import 'package:latlong2/latlong.dart';
import '../models/ubicacion.dart';
import '../models/punto_interes.dart';
import '../utils/constantes.dart';

class MapaWidget extends StatelessWidget {
  final Ubicacion? ubicacionUsuario;
  final List<PuntoInteres> puntos;
  final PuntoInteres? puntoSeleccionado;
  final Function(PuntoInteres)? onPuntoTapped;
  final double zoom;
  // final LatLng? centro;

  const MapaWidget({
    super.key,
    this.ubicacionUsuario,
    this.puntos = const [],
    this.puntoSeleccionado,
    this.onPuntoTapped,
    this.zoom = 15.0,
    // this.centro,
  });

  @override
  Widget build(BuildContext context) {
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
      child: Stack(
        children: [
          // Placeholder para el mapa real
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.map_outlined,
                  size: 120,
                  color: Colors.blue[300],
                ),
                const SizedBox(height: 16),
                Text(
                  'Vista de Mapa Interactivo',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: ColoresApp.primario,
                  ),
                ),
                const SizedBox(height: 8),
                if (ubicacionUsuario != null) ...[
                  Text(
                    'Tu ubicación:',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                  Text(
                    '${ubicacionUsuario!.latitud.toStringAsFixed(4)}°, ${ubicacionUsuario!.longitud.toStringAsFixed(4)}°',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: ColoresApp.primario,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Puntos cercanos: ${puntos.length}',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),
          
          // Overlay con información de puntos
          if (puntos.isNotEmpty)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      color: ColoresApp.primario,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${puntos.length} puntos de interés disponibles',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: ColoresApp.primario,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
          // Simulador de marcadores en una cuadrícula
          if (puntos.isNotEmpty)
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: Container(
                height: 80,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: puntos.length > 5 ? 5 : puntos.length,
                  itemBuilder: (context, index) {
                    final punto = puntos[index];
                    final isSelected = puntoSeleccionado?.id == punto.id;
                    return GestureDetector(
                      onTap: () => onPuntoTapped?.call(punto),
                      child: Container(
                        width: 60,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: isSelected 
                              ? ColoresApp.primario 
                              : _obtenerColorCategoria(punto.categoria),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected ? Colors.orange : Colors.white,
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _obtenerIconoCategoria(punto.categoria),
                              color: Colors.white,
                              size: 24,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              punto.nombre.length > 8 
                                  ? '${punto.nombre.substring(0, 8)}...'
                                  : punto.nombre,
                              style: const TextStyle(
                                fontSize: 8,
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _obtenerColorCategoria(String categoria) {
    final colores = PuntosInteresConstants.coloresCategorias;
    String colorHex = colores[categoria] ?? '#2196F3';
    
    // Convertir color hex a Color
    return Color(int.parse(colorHex.substring(1, 7), radix: 16) + 0xFF000000);
  }

  IconData _obtenerIconoCategoria(String categoria) {
    switch (categoria.toLowerCase()) {
      case 'restaurante':
        return Icons.restaurant;
      case 'gasolinera':
        return Icons.local_gas_station;
      case 'hospital':
        return Icons.local_hospital;
      case 'banco':
        return Icons.account_balance;
      case 'farmacia':
        return Icons.local_pharmacy;
      case 'supermercado':
        return Icons.shopping_cart;
      case 'hotel':
        return Icons.hotel;
      case 'escuela':
        return Icons.school;
      case 'parque':
        return Icons.park;
      case 'museo':
        return Icons.museum;
      default:
        return Icons.place;
    }
  }
}
