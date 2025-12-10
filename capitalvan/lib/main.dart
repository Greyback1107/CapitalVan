import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart'; // IMPORTANTE

import 'home_screen.dart';
import 'conductor_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await initializeDateFormatting('es', null);

  // CHEQUEO DE SESIÓN AL INICIAR
  final prefs = await SharedPreferences.getInstance();
  final String? conductorGuardado = prefs.getString('nombre_conductor');

  runApp(MyApp(conductorInicial: conductorGuardado));
}

class MyApp extends StatelessWidget {
  final String? conductorInicial;

  const MyApp({super.key, this.conductorInicial});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Transporte App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      // SI HAY CONDUCTOR GUARDADO, VAMOS DIRECTO A SU PANTALLA
      // SI NO, VAMOS A LA SELECCIÓN
      home: conductorInicial != null
          ? ConductorScreen(nombreConductor: conductorInicial!)
          : const SeleccionScreen(),
    );
  }
}

// --- PANTALLA DE SELECCIÓN (CON LÓGICA DE GUARDAR) ---
class SeleccionScreen extends StatefulWidget {
  const SeleccionScreen({super.key});

  @override
  State<SeleccionScreen> createState() => _SeleccionScreenState();
}

class _SeleccionScreenState extends State<SeleccionScreen> {

  void _ingresarComoCentral() {
    final TextEditingController passCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Acceso Restringido"),
        content: TextField(
          controller: passCtrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: "Contraseña"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancelar")),
          ElevatedButton(
            onPressed: () {
              if (passCtrl.text == "123") {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error")));
              }
            },
            child: const Text("ENTRAR"),
          ),
        ],
      ),
    );
  }

  void _ingresarComoConductor() {
    final TextEditingController nombreCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Modo Conductor"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Escribe tu nombre (Se guardará en este dispositivo):"),
            const SizedBox(height: 10),
            TextField(
              controller: nombreCtrl,
              decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: "Nombre y Apellido",
                  hintText: "Ej: Juan Perez"
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancelar")),
          ElevatedButton(
            onPressed: () async {
              if (nombreCtrl.text.trim().isNotEmpty) {
                String nombre = nombreCtrl.text.trim();

                // --- GUARDAR SESIÓN ---
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('nombre_conductor', nombre);

                if (mounted) {
                  Navigator.pop(ctx);
                  // Usamos pushReplacement para que no pueda volver atrás con el botón del celular
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => ConductorScreen(nombreConductor: nombre)),
                  );
                }
              }
            },
            child: const Text("GUARDAR Y ENTRAR"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // ... (Tu diseño visual de SeleccionScreen se mantiene igual) ...
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.directions_bus, size: 80, color: Colors.indigo),
              const SizedBox(height: 20),
              const Text("Gestor CapitalVan", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 50),
              SizedBox(
                width: double.infinity, height: 60,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.admin_panel_settings),
                  label: const Text("MONITOR CENTRAL"),
                  onPressed: _ingresarComoCentral,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity, height: 60,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                  icon: const Icon(Icons.drive_eta),
                  label: const Text("SOY CONDUCTOR"),
                  onPressed: _ingresarComoConductor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}