import 'package:flutter/material.dart';
import 'home_screen.dart';      // Tu pantalla actual (Central)
import 'conductor_screen.dart'; // La nueva pantalla que crearemos abajo

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _conductorController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200],
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.directions_bus, size: 100, color: Colors.blueAccent),
              const SizedBox(height: 20),
              const Text(
                "CapitalVan",
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 40),

              // --- TARJETA DE CONDUCTOR ---
              Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      const Text("Modo Conductor", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _conductorController,
                        decoration: const InputDecoration(
                            labelText: "Nombre del Conductor",
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.person),
                            hintText: "Ej: Juan Perez"
                        ),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 45),
                        ),
                        onPressed: () {
                          if (_conductorController.text.trim().isNotEmpty) {
                            // Navegar a pantalla de conductor enviando el nombre
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => ConductorScreen(
                                      nombreConductor: _conductorController.text.trim()
                                  )
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Ingresa tu nombre para continuar"))
                            );
                          }
                        },
                        child: const Text("Ingresar como Conductor"),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 30),
              const Divider(),
              const SizedBox(height: 20),

              // --- BOTÓN DE CENTRAL ---
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[800],
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                ),
                icon: const Icon(Icons.admin_panel_settings),
                label: const Text("Ingresar como Central (Admin)"),
                onPressed: () {
                  // Navegar a tu HomeScreen actual (que es la Central)
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HomeScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}