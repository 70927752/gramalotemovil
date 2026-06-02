enum Environment { casa, oficina, vps }

class AppConfig {
  // CAMBIA ESTA VARIABLE SEGÚN DONDE ESTÉS TRABAJANDO:
  static const Environment currentEnv = Environment.vps;

  static String get baseUrl {
    switch (currentEnv) {
      case Environment.casa:
        return "http://192.168.26.138:8080/api";
      case Environment.oficina:
        return "http://192.168.25.153:8080/api";
      case Environment.vps:
        // ¡OJO! En VPS usamos el DOMINIO y HTTPS (Sin puerto 8080)
        // Esto pasa por Nginx y arregla el bloqueo de firewall.
        return "https://logisticaytransporte.online/api";
    }
  }

  static String get socketUrl {
    switch (currentEnv) {
      case Environment.casa:
        return "http://192.168.26.138:8080/ws";
      case Environment.oficina:
        return "http://192.168.25.153:8080/ws";
      case Environment.vps:
        // En Producción usamos el dominio seguro
        return "https://logisticaytransporte.online/ws";
    }
  }
}
