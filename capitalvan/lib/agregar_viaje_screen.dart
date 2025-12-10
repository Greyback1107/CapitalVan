import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AgregarViajeScreen extends StatefulWidget {
  const AgregarViajeScreen({super.key});

  @override
  State<AgregarViajeScreen> createState() => _AgregarViajeScreenState();
}

class _AgregarViajeScreenState extends State<AgregarViajeScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _conductorController = TextEditingController();
  final TextEditingController _vueloController = TextEditingController();
  final TextEditingController _clienteController = TextEditingController();
  final TextEditingController _origenController = TextEditingController();
  final TextEditingController _destinoController = TextEditingController();
  final TextEditingController _guiaController = TextEditingController(); // Agregado para el guía

  DateTime _fechaSeleccionada = DateTime.now();
  bool _cargando = false;

  Future<void> _guardarViaje() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      // Capturamos el nombre
      String nombreConductor = _conductorController.text.trim();

      await FirebaseFirestore.instance.collection('viajes').add({
        'conductor': nombreConductor, // Se ve bonito (Juan Perez)
        'conductor_search': nombreConductor.toLowerCase(), // <--- NUEVO CAMPO PARA BÚSQUEDA (juan perez)
        'vuelo': _vueloController.text.trim(),
        'cliente': _clienteController.text.trim(),
        // ... el resto de tus campos siguen igual ...
        'inicio': _origenController.text.trim(),
        'destino': _destinoController.text.trim(),
        'hora_servicio': _fechaSeleccionada,
        'estado': 'Pendiente',
        'guia': _guiaController.text.trim(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Viaje creado exitosamente")));
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      setState(() => _cargando = false);
    }
  }

  Future<void> _seleccionarFecha() async {
    final fecha = await showDatePicker(
        context: context, initialDate: _fechaSeleccionada,
        firstDate: DateTime.now(), lastDate: DateTime(2030));
    if (fecha == null) return;
    if (!mounted) return;
    final hora = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_fechaSeleccionada));
    if (hora == null) return;
    setState(() {
      _fechaSeleccionada = DateTime(fecha.year, fecha.month, fecha.day, hora.hour, hora.minute);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Nuevo Servicio")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(children: [
            TextFormField(controller: _conductorController, decoration: const InputDecoration(labelText: "Conductor"), validator: (v) => v!.isEmpty ? "Requerido" : null),
            const SizedBox(height: 10),
            TextFormField(controller: _clienteController, decoration: const InputDecoration(labelText: "Cliente"), validator: (v) => v!.isEmpty ? "Requerido" : null),
            const SizedBox(height: 10),
            TextFormField(controller: _vueloController, decoration: const InputDecoration(labelText: "Vuelo")),
            const SizedBox(height: 10),
            TextFormField(controller: _guiaController, decoration: const InputDecoration(labelText: "Nombre Guía")),
            const SizedBox(height: 10),
            ListTile(title: Text("Fecha: ${DateFormat('dd/MM HH:mm').format(_fechaSeleccionada)}"), trailing: const Icon(Icons.calendar_today), onTap: _seleccionarFecha),
            TextFormField(controller: _origenController, decoration: const InputDecoration(labelText: "Origen"), validator: (v) => v!.isEmpty ? "Requerido" : null),
            const SizedBox(height: 10),
            TextFormField(controller: _destinoController, decoration: const InputDecoration(labelText: "Destino"), validator: (v) => v!.isEmpty ? "Requerido" : null),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: _cargando ? null : _guardarViaje, child: const Text("GUARDAR"))
          ]),
        ),
      ),
    );
  }
}