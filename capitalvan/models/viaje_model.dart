class Viaje {
  final String id;
  final String conductor;
  final String vuelo;
  final String cliente;
  final DateTime horaServicio;
  final String lugarInicio;
  final String lugarDestino;
  final DateTime? horaTermino; // Puede ser nulo si no ha terminado
  final String nombreGuia;

  Viaje({
    required this.id,
    required this.conductor,
    required this.vuelo,
    required this.cliente,
    required this.horaServicio,
    required this.lugarInicio,
    required this.lugarDestino,
    this.horaTermino,
    required this.nombreGuia,
  });

  // Convertir de formato Firebase (Map) a objeto Dart
  factory Viaje.fromMap(Map<String, dynamic> data, String documentId) {
    return Viaje(
      id: documentId,
      conductor: data['conductor'] ?? '',
      vuelo: data['vuelo'] ?? '',
      cliente: data['cliente'] ?? '',
      horaServicio: DateTime.parse(data['hora_servicio']), // Guardar como String ISO8601
      lugarInicio: data['inicio'] ?? '',
      lugarDestino: data['destino'] ?? '',
      horaTermino: data['hora_termino'] != null ? DateTime.parse(data['hora_termino']) : null,
      nombreGuia: data['guia'] ?? '',
    );
  }

  // Convertir de objeto Dart a formato Firebase para guardar
  Map<String, dynamic> toMap() {
    return {
      'conductor': conductor,
      'vuelo': vuelo,
      'cliente': cliente,
      'hora_servicio': horaServicio.toIso8601String(),
      'inicio': lugarInicio,
      'destino': lugarDestino,
      'hora_termino': horaTermino?.toIso8601String(),
      'guia': nombreGuia,
    };
  }
}