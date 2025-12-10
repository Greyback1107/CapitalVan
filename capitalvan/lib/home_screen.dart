import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart';
import 'package:csv/csv.dart';
import 'viaje_model.dart';
import 'agregar_viaje_screen.dart';
import 'informes_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isUploading = false;

  // 1. VARIABLE PARA EL FILTRO DE ESTADOS
  String _filtroEstadoActivo = 'Todos';

  // Lista de opciones para el desplegable
  final List<String> _opcionesFiltro = [
    'Todos',
    'Pendiente',
    'En Preparación',
    'Saliendo a Servicio',
    'Esperando Pax',
    'En Servicio'
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --- LÓGICA ELIMINAR ---
  void _eliminarViaje(String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirmar eliminación"),
        content: const Text("¿Estás seguro de borrar este servicio?"),
        actions: [
          TextButton(child: const Text("Cancelar"), onPressed: () => Navigator.of(ctx).pop()),
          TextButton(
            child: const Text("ELIMINAR", style: TextStyle(color: Colors.red)),
            onPressed: () {
              FirebaseFirestore.instance.collection('viajes').doc(id).delete();
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }

  // --- LÓGICA IMPORTAR (Resumida) ---
  Future<void> _importarArchivo() async {
    // ... (Tu lógica de importación se mantiene igual que antes) ...
    // Copio el inicio para mantener el contexto
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'xlsx'],
        allowMultiple: false,
      );
      if (result == null) return;
      setState(() => _isUploading = true);

      PlatformFile file = result.files.first;
      List<Map<String, dynamic>> viajesAImportar = [];

      // ... (LÓGICA CSV / EXCEL VA AQUÍ, MANTÉN LA QUE YA TIENES) ...
      // ... Solo para que el código sea funcional en el ejemplo completo ...
      if (file.extension == 'csv') {
        final input = File(file.path!).openRead();
        final fields = await input.transform(utf8.decoder).transform(const CsvToListConverter()).toList();
        for (var i = 1; i < fields.length; i++) {
          var row = fields[i];
          if (row.length < 6) continue;
          String nombreGuia = row.length > 6 ? row[6].toString() : '';
          String conductorRaw = row[0].toString();
          viajesAImportar.add({
            'conductor': conductorRaw,
            'conductor_search': conductorRaw.toLowerCase().trim(),
            'vuelo': row[1].toString(),
            'cliente': row[2].toString(),
            'hora_servicio': DateTime.tryParse(row[3].toString()) ?? DateTime.now(),
            'inicio': row[4].toString(),
            'destino': row[5].toString(),
            'estado': 'Pendiente',
            'guia': nombreGuia,
          });
        }
      } else if (file.extension == 'xlsx') {
        var bytes = File(file.path!).readAsBytesSync();
        var excel = Excel.decodeBytes(bytes);
        for (var table in excel.tables.keys) {
          var sheet = excel.tables[table];
          if (sheet == null) continue;
          for (int i = 1; i < sheet.maxRows; i++) {
            var row = sheet.rows[i];
            if (row.isEmpty) continue;
            String getVal(int index) => row.length > index ? row[index]?.value?.toString() ?? '' : '';
            String conductorRaw = getVal(0);
            viajesAImportar.add({
              'conductor': conductorRaw,
              'conductor_search': conductorRaw.toLowerCase().trim(),
              'vuelo': getVal(1),
              'cliente': getVal(2),
              'hora_servicio': DateTime.tryParse(getVal(3)) ?? DateTime.now(),
              'inicio': getVal(4),
              'destino': getVal(5),
              'estado': 'Pendiente',
              'guia': getVal(6),
            });
          }
          break;
        }
      }

      if (viajesAImportar.isNotEmpty) {
        final batch = FirebaseFirestore.instance.batch();
        final collection = FirebaseFirestore.instance.collection('viajes');
        for (var viaje in viajesAImportar) {
          batch.set(collection.doc(), viaje);
        }
        await batch.commit();
        if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Se importaron ${viajesAImportar.length} viajes.")));
      }
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => _isUploading = false);
    }
  }

  // --- WIDGET LISTA DE VIAJES INTELIGENTE ---
  Widget _construirListaViajes({required bool mostrarFinalizados}) {
    Query query = FirebaseFirestore.instance.collection('viajes');

    // 2. LÓGICA DE FILTRADO ACTUALIZADA
    if (mostrarFinalizados) {
      // Pestaña 2: Solo Finalizados
      query = query.where('estado', isEqualTo: 'Finalizado');
    } else {
      // Pestaña 1: Activos
      if (_filtroEstadoActivo == 'Todos') {
        // Muestra todos los que NO son Finalizado
        query = query.where('estado', whereIn: [
          'Pendiente', 'En Preparación', 'Saliendo a Servicio', 'Esperando Pax', 'En Servicio'
        ]);
      } else {
        // Muestra solo el estado específico seleccionado en el filtro
        query = query.where('estado', isEqualTo: _filtroEstadoActivo);
      }
    }

    // Ordenar siempre por hora
    query = query.orderBy('hora_servicio');

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(child: Text(mostrarFinalizados ? "No hay historial." : "No hay viajes para este filtro."));
        }

        final documentos = snapshot.data!.docs;

        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 80, top: 10),
          itemCount: documentos.length,
          itemBuilder: (context, index) {
            final data = documentos[index].data() as Map<String, dynamic>;
            final viaje = Viaje.fromMap(data, documentos[index].id);

            return Card(
              elevation: 2,
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              shape: RoundedRectangleBorder(
                side: BorderSide(
                    color: viaje.estado == 'Finalizado' ? Colors.green.withOpacity(0.5) : Colors.blue.withOpacity(0.5),
                    width: 1
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                title: Text("${viaje.cliente} (${viaje.vuelo})", style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("${viaje.lugarInicio} -> ${viaje.lugarDestino}"),
                    Text("Conductor: ${viaje.conductor}", style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.w500)),
                    Text(DateFormat('dd/MM HH:mm').format(viaje.horaServicio), style: const TextStyle(color: Colors.blueGrey)),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        // Colores según estado (copia visual del conductor)
                          color: () {
                            switch(viaje.estado) {
                              case 'Pendiente': return Colors.orange[100];
                              case 'En Preparación': return Colors.amber[100];
                              case 'Saliendo a Servicio': return Colors.blue[100];
                              case 'Esperando Pax': return Colors.purple[100];
                              case 'En Servicio': return Colors.indigo[100];
                              case 'Finalizado': return Colors.green[100];
                              default: return Colors.grey[200];
                            }
                          }(),
                          borderRadius: BorderRadius.circular(12)
                      ),
                      child: Text(viaje.estado, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                      onPressed: () => _eliminarViaje(viaje.id),
                    ),
                  ],
                ),
              ),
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
        title: const Text("Monitor Central"),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: "ACTIVOS", icon: Icon(Icons.directions_car)),
            Tab(text: "FINALIZADOS", icon: Icon(Icons.history)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics_outlined),
            tooltip: "Ver Informes",
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InformesScreen())),
          ),
          if (_isUploading)
            const Padding(
              padding: EdgeInsets.all(15.0),
              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
            )
        ],
      ),

      body: TabBarView(
        controller: _tabController,
        children: [
          // --- PESTAÑA 1: ACTIVOS (CON FILTRO) ---
          Column(
            children: [
              // 3. BARRA DE FILTRO
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: Colors.grey[100],
                child: Row(
                  children: [
                    const Icon(Icons.filter_list, color: Colors.grey),
                    const SizedBox(width: 10),
                    const Text("Filtrar por:", style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _filtroEstadoActivo,
                          isExpanded: true,
                          items: _opcionesFiltro.map((String opcion) {
                            return DropdownMenuItem<String>(
                              value: opcion,
                              child: Text(opcion),
                            );
                          }).toList(),
                          onChanged: (String? nuevoValor) {
                            if (nuevoValor != null) {
                              setState(() {
                                _filtroEstadoActivo = nuevoValor;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // LISTA
              Expanded(
                child: _construirListaViajes(mostrarFinalizados: false),
              ),
            ],
          ),

          // --- PESTAÑA 2: FINALIZADOS (SIN FILTRO) ---
          _construirListaViajes(mostrarFinalizados: true),
        ],
      ),

      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "btnExcel",
            backgroundColor: Colors.green,
            onPressed: _isUploading ? null : _importarArchivo,
            child: const Icon(Icons.file_upload),
          ),
          const SizedBox(height: 10),
          FloatingActionButton.extended(
            heroTag: "btnManual",
            label: const Text("Nuevo Viaje"),
            icon: const Icon(Icons.add),
            backgroundColor: Colors.blueAccent,
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AgregarViajeScreen())),
          ),
        ],
      ),
    );
  }
}