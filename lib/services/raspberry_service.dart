import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/device.dart';

class RaspberryService {
  static const String baseUrl = 'http://raspberry.local:8080';

  Future<List<Device>?> getSensorData() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/readings'),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);

        final aht21b = data['aht21b'] as Map<String, dynamic>?;
        if (aht21b != null && aht21b['ok'] as bool) {
          final temperature = (aht21b['temperature_c'] as num).toDouble();
          final humidity = (aht21b['humidity_pct'] as num).toDouble();

          return [
            Device(
              id: 'raspberry_sensors',
              name: 'Sensores Raspberry Pi',
              type: DeviceType.temperature,
              isOn: aht21b['ok'] as bool,
              value: temperature,
              minValue: -40,
              maxValue: 80,
              unit: '°C',
              city: '',
              customTopic: '',
            ),
            Device(
              id: 'raspberry_sensors',
              name: 'Sensores Raspberry Pi',
              type: DeviceType.humidity,
              isOn: aht21b['ok'] as bool,
              value: humidity,
              minValue: 0,
              maxValue: 100,
              unit: '%',
              city: '',
              customTopic: '',
            ),
          ];
        }
      }
      return null;
    } catch (e) {
      print('Error fetching Raspberry Pi data: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getRawReadings() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/readings'),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error fetching raw Raspberry Pi data: $e');
      return null;
    }
  }

  Future<bool> checkHealth() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/health'),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Error checking Raspberry Pi health: $e');
      return false;
    }
  }
}
