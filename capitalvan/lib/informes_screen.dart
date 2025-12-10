import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart'; // Usaremos SHARE PLUS para asegurar que el archivo llegue

class InformesScreen extends StatefulWidget {
  const InformesScreen({super.key});

  @override
  State<InformesScreen> createState() => _InformesScreenState();
}

class _InformesScreenState extends State<InformesScreen> {
  // --- FUNCIONES AUXILIARES ---
  String _formatoHora(Timestamp? timestamp) {
    if (timestamp == null) return "--:--";
    return DateFormat('HH:mm:ss').format(timestamp.toDate());
  }

  String _formatoFecha(Timestamp? timestamp) {
    if (timestamp == null) return "--/--";
    return DateFormat('dd/MM/yyyy').format(timestamp.toDate());
  }

  String _calcularDuracion(Timestamp? inicio, Timestamp? fin) {
    if (inicio == null || fin == null) return "--";
    final diferencia = fin.toDate().difference(inicio.toDate());
    final horas = diferencia.inHours;
    final minutos = diferencia.inMinutes % 60;
    return "${horas}h ${minutos}m";
  }

  // --- GENERAR DATOS PARA LA TABLA Y CSV ---
  List<List<String>> _prepararDatos(List<QueryDocumentSnapshot> docs) {
    List<List<String>> filas = [];

    // Encabezados
    filas.add([
      "Fecha", "Cliente", "Conductor", "Vuelo",
      "H. Prog", "H. Inicio", "H. Fin", "Duración"
    ]);

    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      Timestamp? tsInicio = data['ts_saliendo'];
      Timestamp? tsFin = data['ts_finalizado'] ?? data['hora_fin_real'];

      filas.add([
        _formatoFecha(data['hora_servicio']),
        data['cliente']?.toString() ?? "",
        data['conductor']?.toString() ?? "",
        data['vuelo']?.toString() ?? "",
        _formatoHora(data['hora_servicio']),
        _formatoHora(tsInicio),
        _formatoHora(tsFin),
        _calcularDuracion(tsInicio, tsFin)
      ]);
    }
    return filas;
  }

  // --- COMPARTIR CSV (MÉTODO INFALIBLE) ---
  Future<void> _compartirCSV(List<QueryDocumentSnapshot> docs) async {
    try {
      // 1. Preparamos TODOS los datos detallados para el CSV (más columnas que la vista previa)
      List<List<dynamic>> filasCSV = [];
      filasCSV.add([
        "Fecha", "Cliente", "Vuelo", "Conductor", "Origen", "Destino",
        "Hora Prog.", "H. Preparación", "H. Saliendo", "H. Esperando", "H. Pax A Bordo", "H. Finalizado",
        "Duración Trayecto"
      ]);

      for (var doc in docs) {
        final data = doc.data() as Map<String, dynamic>;
        Timestamp? tsSal = data['ts_saliendo'];
        Timestamp? tsFin = data['ts_finalizado'] ?? data['hora_fin_real'];

        String duracion = "";
        if (tsSal != null && tsFin != null) {
          final diff = tsFin.toDate().difference(tsSal.toDate());
          duracion = "${diff.inHours}:${(diff.inMinutes % 60).toString().padLeft(2, '0')}";
        }

        filasCSV.add([
          _formatoFecha(data['hora_servicio']),
          data['cliente'] ?? "",
          data['vuelo'] ?? "",
          data['conductor'] ?? "",
          data['inicio'] ?? "",
          data['destino'] ?? "",
          _formatoHora(data['hora_servicio']),
          _formatoHora(data['ts_preparacion']),
          _formatoHora(data['ts_saliendo']),
          _formatoHora(data['ts_esperando']),
          _formatoHora(data['ts_en_servicio']),
          _formatoHora(tsFin),
          duracion
        ]);
      }

      // 2. Convertir a CSV
      String csvData = const ListToCsvConverter().convert(filasCSV);

      // 3. Guardar en temporal
      final directory = await getTemporaryDirectory();
      final path = "${directory.path}/Reporte_Servicios_${DateFormat('ddMM_HHmm').format(DateTime.now())}.csv";
      final file = File(path);
      await file.writeAsString(csvData, encoding: utf8);

      // 4. Compartir (Esto abre el menú para enviar por WhatsApp, Email o Guardar en Archivos)
      if (mounted) {
        await Share.shareXFiles([XFile(path)], text: 'Adjunto reporte de servicios.');
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error al generar archivo: $e")));
      }
    }
  }

  // --- PANTALLA DE VISTA PREVIA (VISUALIZADOR) ---
  void _mostrarVistaPrevia(BuildContext context, List<QueryDocumentSnapshot> docs) {
    final datosTabla = _prepararDatos(docs);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.9, // Ocupa el 90% de la pantalla
          builder: (_, controller) {
            return Column(
              children: [
                // Cabecera del Modal
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Vista Previa del Reporte", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                ),
                // Tabla Scrollable
                Expanded(
                  child: SingleChildScrollView(
                    controller: controller, // Importante para el scroll del modal
                    scrollDirection: Axis.vertical,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: MaterialStateProperty.all(Colors.indigo.shade50),
                        columns: datosTabla.first.map((header) => DataColumn(
                            label: Text(header, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo))
                        )).toList(),
                        rows: datosTabla.skip(1).map((fila) {
                          return DataRow(cells: fila.map((celda) => DataCell(Text(celda))).toList());
                        }).toList(),
                      ),
                    ),
                  ),
                ),
                // Botón Final de Exportar
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.share),
                      label: const Text("COMPARTIR / GUARDAR CSV"),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white
                      ),
                      onPressed: () {
                        Navigator.pop(ctx); // Cierra la vista previa
                        _compartirCSV(docs); // Exporta
                      },
                    ),
                  ),
                )
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Historial de Servicios"),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('viajes')
            .where('estado', isEqualTo: 'Finalizado')
            .orderBy('hora_servicio', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) return const Center(child: Text("No hay historial de viajes finalizados."));

          return Column(
            children: [
              // --- BOTÓN DE ACCIÓN PRINCIPAL ---
              Padding(
                padding: const EdgeInsets.all(15.0),
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.table_view),
                  label: const Text("VER REPORTE Y EXPORTAR"),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 55),
                      elevation: 4,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                  ),
                  onPressed: () => _mostrarVistaPrevia(context, docs),
                ),
              ),

              const Divider(height: 1),

              // --- LISTA RÁPIDA (Lo que ya tenías) ---
              Expanded(
                child: ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    Timestamp? horaProg = data['hora_servicio'];

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.grey.shade200,
                        child: const Icon(Icons.check, color: Colors.green),
                      ),
                      title: Text(data['cliente'] ?? "Sin Cliente", style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("${_formatoFecha(horaProg)} - ${data['conductor']}"),
                      trailing: Text(_formatoHora(horaProg)),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}