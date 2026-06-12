class SensorData {
  final double temperature;
  final double humidity;
  final int co2;
  final int tvoc;
  final bool radarDetected;
  final double radarDistance;
  final int wifiSignal;
  final bool isOwnerDetected;
  final String recognizedName;
  final double stationaryDistance;
  final int targetEnergy;
  final int battery;

  SensorData({
    required this.temperature,
    required this.humidity,
    required this.co2,
    required this.tvoc,
    required this.radarDetected,
    required this.radarDistance,
    required this.wifiSignal,
    required this.isOwnerDetected,
    required this.recognizedName,
    required this.stationaryDistance,
    required this.targetEnergy,
    required this.battery,
  });

  factory SensorData.fromJson(Map<String, dynamic> json) {
    return SensorData(
      temperature: (json["temperature"] ?? 0).toDouble(),
      humidity: (json["humidity"] ?? 0).toDouble(),
      co2: json["co2"] ?? 0,
      tvoc: json["tvoc"] ?? 0,
      radarDetected: json["radarDetected"] ?? false,
      radarDistance: (json["radarDistance"] ?? 0).toDouble(),
      wifiSignal: json["wifiSignal"] ?? -65,
      isOwnerDetected: json["isOwnerDetected"] ?? false,
      recognizedName: json["recognizedName"] ?? "Unknown",
      stationaryDistance: (json["stationaryDistance"] ?? 0).toDouble(),
      targetEnergy: json["targetEnergy"] ?? 0,
      battery: json["battery"] ?? 100,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "temperature": temperature,
      "humidity": humidity,
      "co2": co2,
      "tvoc": tvoc,
      "radarDetected": radarDetected,
      "radarDistance": radarDistance,
      "wifiSignal": wifiSignal,
      "isOwnerDetected": isOwnerDetected,
      "recognizedName": recognizedName,
      "stationaryDistance": stationaryDistance,
      "targetEnergy": targetEnergy,
      "battery": battery,
    };
  }
}
