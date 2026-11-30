class Disponibilidad {
  final bool correo;
  final bool curp;
  final bool rfc;
  const Disponibilidad({this.correo = true, this.curp = true, this.rfc = true});

  bool get todoLibre => correo && curp && rfc;
}
