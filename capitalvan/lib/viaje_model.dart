class Viaje {
  final String id;
  final String conductor;
  final String vuelo;
  final String cliente;
  final DateTime horaServicio;
  final String lugarInicio;
  final String lugarDestino;
  final String nombreGuia;
  final String estado;

  Viaje({
    required this.id,
    required this.conductor,
    required this.vuelo,
    required this.cliente,
    required this.horaServicio,
    required this.lugarInicio,
    required this.lugarDestino,
    required this.nombreGuia,
    required this.estado,
  });

  factory Viaje.fromMap(Map<String, dynamic> data, String documentId) {
    return Viaje(
      id: documentId,
      conductor: data['conductor'] ?? 'Sin Asignar',
      vuelo: data['vuelo'] ?? '',
      cliente: data['cliente'] ?? 'Cliente Desconocido',
      horaServicio: data['hora_servicio'] != null
          ? (data['hora_servicio'] as dynamic).toDate()
          : DateTime.now(),
      lugarInicio: data['inicio'] ?? '',
      lugarDestino: data['destino'] ?? '',
      nombreGuia: data['guia'] ?? '',
      estado: data['estado'] ?? 'Pendiente',
    );
  }
} // <--- Asegúrate de que esta llave de cierre exista