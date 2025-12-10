import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart'; // Para poder volver al menú de selección
import 'viaje_model.dart'; // Asegúrate de tener tu modelo aquí

class ConductorScreen extends StatelessWidget {
  final String nombreConductor;

  const ConductorScreen({super.key, required this.nombreConductor});

  // --- 1. LÓGICA DE SESIÓN (SALIR) ---
  Future<void> _cerrarSesion(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('nombre_conductor');

    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const SeleccionScreen()),
            (Route<dynamic> route) => false,
      );
    }
  }

  // --- 2. LÓGICA DE ESTADOS CON TIMESTAMPS (PARA EL INFORME) ---
  void _cambiarEstado(BuildContext context, String viajeId, String estadoActual) {
    String nuevoEstado = '';
    Map<String, dynamic> datosActualizar = {};
    FieldValue ahora = FieldValue.serverTimestamp();

    if (estadoActual == 'Pendiente') {
      nuevoEstado = 'En Preparación';
      datosActualizar['ts_preparacion'] = ahora;
    } else if (estadoActual == 'En Preparación') {
      nuevoEstado = 'Saliendo a Servicio';
      datosActualizar['ts_saliendo'] = ahora;
      datosActualizar['hora_inicio_real'] = ahora;
    } else if (estadoActual == 'Saliendo a Servicio') {
      nuevoEstado = 'Esperando Pax';
      datosActualizar['ts_esperando'] = ahora;
    } else if (estadoActual == 'Esperando Pax') {
      nuevoEstado = 'En Servicio';
      datosActualizar['ts_en_servicio'] = ahora;
    } else if (estadoActual == 'En Servicio') {
      nuevoEstado = 'Finalizado';
      datosActualizar['ts_finalizado'] = ahora;
      datosActualizar['hora_fin_real'] = ahora;
    } else {
      return;
    }

    datosActualizar['estado'] = nuevoEstado;
    FirebaseFirestore.instance.collection('viajes').doc(viajeId).update(datosActualizar);
  }

  // --- 3. ABRIR FLIGHTAWARE ---
  Future<void> _abrirFlightAware(String numeroVuelo) async {
    if (numeroVuelo.isEmpty || numeroVuelo == 'Sin Vuelo') return;
    final vueloLimpio = numeroVuelo.replaceAll(' ', '');
    final url = Uri.parse('https://es.flightaware.com/live/flight/$vueloLimpio');
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        debugPrint("No se pudo abrir la URL");
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  // --- AYUDAS VISUALES (Colores y Textos) ---
  Color _getColorEstado(String estado) {
    switch (estado) {
      case 'Pendiente': return Colors.orange.shade800;
      case 'En Preparación': return Colors.amber.shade700;
      case 'Saliendo a Servicio': return Colors.blue.shade700;
      case 'Esperando Pax': return Colors.purple.shade600;
      case 'En Servicio': return Colors.indigo;
      case 'Finalizado': return Colors.green;
      default: return Colors.grey;
    }
  }

  String _getTextoSiguienteAccion(String estadoActual) {
    switch (estadoActual) {
      case 'Pendiente': return "INICIAR PREPARACIÓN";
      case 'En Preparación': return "SALIR A SERVICIO";
      case 'Saliendo a Servicio': return "LLEGUÉ (ESPERANDO PAX)";
      case 'Esperando Pax': return "PASAJERO A BORDO";
      case 'En Servicio': return "FINALIZAR VIAJE";
      default: return "COMPLETADO";
    }
  }

  String _capitalizarNombre(String texto) {
    if (texto.isEmpty) return "";
    return texto.split(" ").map((palabra) {
      if (palabra.isEmpty) return "";
      return palabra[0].toUpperCase() + palabra.substring(1).toLowerCase();
    }).join(" ");
  }

  @override
  Widget build(BuildContext context) {
    final String terminoBusqueda = nombreConductor.toLowerCase().trim();

    return Scaffold(
      appBar: AppBar(
        title: Text("Hola, ${_capitalizarNombre(nombreConductor)}"),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: "Cerrar Sesión",
            onPressed: () => _cerrarSesion(context),
          )
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('viajes')
            .where('conductor_search', isEqualTo: terminoBusqueda)
            .where('estado', whereIn: [
          'Pendiente', 'En Preparación', 'Saliendo a Servicio', 'Esperando Pax', 'En Servicio'
        ])
            .orderBy('hora_servicio', descending: false)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final documentos = snapshot.data!.docs;
          if (documentos.isEmpty) return const Center(child: Text("No tienes servicios activos."));

          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: documentos.length,
            itemBuilder: (context, index) {
              final data = documentos[index].data() as Map<String, dynamic>;
              final viaje = Viaje.fromMap(data, documentos[index].id);
              final colorEstado = _getColorEstado(viaje.estado);

              // --- AQUÍ ESTÁ EL DISEÑO "TICKET" RESTAURADO ---
              return Card(
                elevation: 8,
                margin: const EdgeInsets.only(bottom: 25),
                clipBehavior: Clip.antiAlias, // Importante para que la cabecera no se salga
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    // 1. CABECERA DE COLOR (La franja superior)
                    Container(
                      color: colorEstado,
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Estado a la izquierda
                          Row(
                            children: [
                              const Icon(Icons.local_shipping, color: Colors.white, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                viaje.estado.toUpperCase(),
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1),
                              ),
                            ],
                          ),
                          // Botón Vuelo a la derecha (Píldora blanca)
                          InkWell(
                            onTap: () => _abrirFlightAware(viaje.vuelo),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 2, offset: Offset(0, 1))]
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.flight, size: 16, color: Colors.black87),
                                  const SizedBox(width: 6),
                                  Text(
                                    viaje.vuelo.isNotEmpty ? viaje.vuelo : "SIN VUELO",
                                    style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.black87, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 2. CUERPO DE LA TARJETA
                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        children: [
                          // Nombre del Cliente (Grande)
                          Column(
                            children: [
                              Text("CLIENTE", style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold, letterSpacing: 2)),
                              const SizedBox(height: 4),
                              Text(
                                viaje.cliente,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
                              ),
                              const SizedBox(height: 5),
                              // Fecha y Hora
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.calendar_today, size: 14, color: Colors.grey.shade600),
                                  const SizedBox(width: 5),
                                  Text(
                                    DateFormat('EEEE d, HH:mm', 'es').format(viaje.horaServicio).toUpperCase(),
                                    style: TextStyle(fontSize: 13, color: Colors.grey.shade800, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ],
                          ),

                          const Divider(height: 30, thickness: 1),

                          // Ruta Visual (Línea vertical)
                          _buildRutaVisual(viaje.lugarInicio, viaje.lugarDestino),

                          // Guía (Si existe)
                          if(viaje.nombreGuia.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                  color: Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.orange.shade200)
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.record_voice_over, color: Colors.orange, size: 20),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text("GUÍA ACOMPAÑANTE", style: TextStyle(fontSize: 10, color: Colors.orange.shade800, fontWeight: FontWeight.bold)),
                                      Text(viaje.nombreGuia, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                                    ],
                                  ),
                                ],
                              ),
                            )
                          ],

                          const SizedBox(height: 25),

                          // Botón de Acción (Grande)
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: colorEstado,
                                foregroundColor: Colors.white,
                                elevation: 4,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => _cambiarEstado(context, viaje.id, viaje.estado),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                      _getTextoSiguienteAccion(viaje.estado),
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
                                  ),
                                  const SizedBox(width: 10),
                                  const Icon(Icons.arrow_forward_rounded, size: 20),
                                ],
                              ),
                            ),
                          )
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  // --- WIDGET AUXILIAR PARA LA RUTA VISUAL ---
  Widget _buildRutaVisual(String inicio, String destino) {
    return IntrinsicHeight(
      child: Row(
        children: [
          Column(
            children: [
              const Icon(Icons.circle, size: 12, color: Colors.green),
              Expanded(
                child: Container(
                  width: 2,
                  color: Colors.grey.shade300,
                  margin: const EdgeInsets.symmetric(vertical: 2),
                ),
              ),
              const Icon(Icons.location_on, size: 12, color: Colors.red),
            ],
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(inicio, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                const SizedBox(height: 20), // Espacio vertical para separar origen/destino
                Text(destino, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}