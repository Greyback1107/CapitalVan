import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

// Importar pantallas según el rol
import 'features/auth/screens/login_screen.dart';
import 'features/central/screens/dashboard_screen.dart';
import 'features/conductor/screens/home_screen.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        StreamProvider<User?>.value(
          value: FirebaseAuth.instance.authStateChanges(),
          initialData: null,
        ),
      ],
      child: MaterialApp(
        title: 'CapitalVan',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          visualDensity: VisualDensity.adaptivePlatformDensity,
          useMaterial3: true,
        ),
        home: const AuthWrapper(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<User?>(context);

    if (user == null) {
      return const LoginScreen();
    } else {
      // Aquí verificaremos el rol del usuario desde Firestore
      // Por ahora, mostraremos una pantalla temporal
      return FutureBuilder<String>(
        future: _getUserRole(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final role = snapshot.data ?? 'central';

          if (role == 'conductor') {
            return const ConductorHomeScreen();
          } else {
            return const CentralDashboardScreen();
          }
        },
      );
    }
  }

  Future<String> _getUserRole(String uid) async {
    // Aquí consultarías Firestore para obtener el rol
    // Por ahora devolvemos un valor por defecto
    return 'central'; // Cambiar por consulta real a Firestore
  }
}