import 'package:flutter/material.dart';
import '../models/punto_interes.dart';
import '../utils/constantes.dart';

class DetallePuntoScreen extends StatelessWidget {
  final PuntoInteres punto;

  const DetallePuntoScreen({super.key, required this.punto});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(punto.nombre),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              punto.esFavorito ? Icons.favorite : Icons.favorite_border,
              color: Colors.white,
            ),
            onPressed: () {
              // TODO: Implementar toggle favorito
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    punto.esFavorito 
                        ? 'Eliminado de favoritos' 
                        : 'Agregado a favoritos',
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.paddingDefault),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderInfo(context),
            const SizedBox(height: 24),
            _buildDescripcion(context),
            const SizedBox(height: 24),
            _buildUbicacion(context),
            const SizedBox(height: 24),
            if (punto.telefono != null) ...[
              _buildContacto(context),
              const SizedBox(height: 24),
            ],
            if (punto.rating != null) ...[
              _buildRating(context),
              const SizedBox(height: 24),
            ],
            _buildAcciones(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderInfo(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusDefault),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingDefault),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Color(int.parse(
                      PuntosInteresConstants.coloresCategorias[punto.categoria]
                          ?.replaceAll('#', '0xFF') ?? '0xFFFF6B6B'
                    )),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Icon(
                    _getIconoPorCategoria(punto.categoria),
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        punto.nombre,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Color(int.parse(
                            PuntosInteresConstants.coloresCategorias[punto.categoria]
                                ?.replaceAll('#', '0xFF') ?? '0xFFFF6B6B'
                          )).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          punto.categoria.toUpperCase(),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: Color(int.parse(
                              PuntosInteresConstants.coloresCategorias[punto.categoria]
                                  ?.replaceAll('#', '0xFF') ?? '0xFFFF6B6B'
                            )),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDescripcion(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusDefault),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingDefault),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.info_outline, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Descripción',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              punto.descripcion,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUbicacion(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusDefault),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingDefault),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Ubicación',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (punto.direccion != null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.home, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      punto.direccion!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                const Icon(Icons.gps_fixed, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  'Lat: ${punto.latitud.toStringAsFixed(6)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.gps_fixed, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  'Lng: ${punto.longitud.toStringAsFixed(6)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContacto(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusDefault),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingDefault),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.contact_phone, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Contacto',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (punto.telefono != null)
              InkWell(
                onTap: () {
                  // TODO: Implementar llamada telefónica
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Llamar a ${punto.telefono}'),
                      action: SnackBarAction(
                        label: 'OK',
                        onPressed: () {},
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.phone, size: 16, color: Colors.green),
                      const SizedBox(width: 8),
                      Text(
                        punto.telefono!,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.blue,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRating(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusDefault),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingDefault),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.star, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Calificación',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                ...List.generate(5, (index) {
                  final rating = punto.rating ?? 0;
                  if (index < rating.floor()) {
                    return const Icon(Icons.star, color: Colors.amber, size: 20);
                  } else if (index < rating) {
                    return const Icon(Icons.star_half, color: Colors.amber, size: 20);
                  } else {
                    return const Icon(Icons.star_outline, color: Colors.grey, size: 20);
                  }
                }),
                const SizedBox(width: 8),
                Text(
                  '${punto.rating?.toStringAsFixed(1)} / 5.0',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAcciones(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusDefault),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingDefault),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.touch_app, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Acciones',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      // TODO: Implementar navegación (Google Maps/Waze)
                      _mostrarOpcionesNavegacion(context);
                    },
                    icon: const Icon(Icons.directions),
                    label: const Text('Cómo llegar'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.all(12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      // TODO: Implementar compartir ubicación
                      _compartirUbicacion(context);
                    },
                    icon: const Icon(Icons.share),
                    label: const Text('Compartir'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.all(12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  // TODO: Implementar ver en mapa
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.map),
                label: const Text('Ver en mapa'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIconoPorCategoria(String categoria) {
    switch (categoria.toLowerCase()) {
      case 'restaurante':
        return Icons.restaurant;
      case 'gasolinera':
      case 'combustible':
        return Icons.local_gas_station;
      case 'hospital':
      case 'salud':
        return Icons.local_hospital;
      case 'banco':
      case 'finanzas':
        return Icons.account_balance;
      case 'farmacia':
        return Icons.local_pharmacy;
      case 'supermercado':
      case 'compras':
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

  void _mostrarOpcionesNavegacion(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(AppConstants.paddingDefault),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '¿Cómo deseas navegar?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.map, color: Colors.blue),
                title: const Text('Google Maps'),
                onTap: () {
                  Navigator.pop(context);
                  // TODO: Abrir Google Maps
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Abriendo Google Maps...')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.navigation, color: Colors.orange),
                title: const Text('Waze'),
                onTap: () {
                  Navigator.pop(context);
                  // TODO: Abrir Waze
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Abriendo Waze...')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.directions_walk, color: Colors.green),
                title: const Text('Apple Maps'),
                onTap: () {
                  Navigator.pop(context);
                  // TODO: Abrir Apple Maps
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Abriendo Apple Maps...')),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _compartirUbicacion(BuildContext context) {
    final mensaje = '''
${punto.nombre}
${punto.descripcion}

📍 Ubicación: 
${punto.direccion ?? ''}
Coordenadas: ${punto.latitud.toStringAsFixed(6)}, ${punto.longitud.toStringAsFixed(6)}

🗺️ Ver en mapa: https://maps.google.com/?q=${punto.latitud},${punto.longitud}

#${punto.categoria} #GeoPoints
''';

    // TODO: Implementar share real
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Compartir ubicación'),
        content: SingleChildScrollView(
          child: Text(mensaje),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('¡Ubicación compartida!')),
              );
            },
            child: const Text('Compartir'),
          ),
        ],
      ),
    );
  }
}
