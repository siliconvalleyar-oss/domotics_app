import 'dart:async';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../app_theme.dart';
import '../models/device.dart';
import '../services/mqtt_service.dart';
import '../services/raspberry_service.dart';

class RaspberryScreen extends StatefulWidget {
  final MqttService mqttService;

  const RaspberryScreen({super.key, required this.mqttService});

  @override
  State<RaspberryScreen> createState() => _RaspberryScreenState();
}

class _RaspberryScreenState extends State<RaspberryScreen>
    with SingleTickerProviderStateMixin {
  late List<Device> _devices;
  late RaspberryService _raspberryService;
  bool _isConnected = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _devices = [];
    _raspberryService = RaspberryService();

    widget.mqttService.connectionStream.listen((connected) {
      if (mounted) setState(() => _isConnected = connected);
    });

    _fetchAndUpdate();

    Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) _fetchAndUpdate();
    });
  }

  Future<void> _fetchAndUpdate() async {
    final device = await _raspberryService.getSensorData();
    if (mounted) {
      setState(() {
        _devices = device != null ? [device] : [];
        _loaded = true;
      });
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Raspberry Pi Sensors',
          style: TextStyle(
            fontFamily: AppTheme.fontName,
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: AppTheme.darkText,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: _isConnected ? AppTheme.success : AppTheme.error,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (_isConnected ? AppTheme.success : AppTheme.error).withValues(alpha: 0.4),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: _loaded
          ? RefreshIndicator(
              onRefresh: _fetchAndUpdate,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatusCard(),
                    const SizedBox(height: 24),
                    _buildTemperatureCard(),
                    const SizedBox(height: 24),
                    _buildHumidityCard(),
                    const SizedBox(height: 24),
                    _buildHealthRow(),
                  ],
                ),
              ),
            )
          : const Center(child: CircularProgressIndicator()),
      floatingActionButton: FloatingActionButton(
        onPressed: _fetchAndUpdate,
        tooltip: 'Actualizar datos',
        child: const Icon(Icons.refresh),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Estado del Servidor',
              style: TextStyle(
                fontFamily: AppTheme.fontName,
                fontWeight: FontWeight.w600,
                fontSize: 16,
                color: AppTheme.darkText,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _isConnected ? AppTheme.success.withValues(alpha: 0.1) : AppTheme.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: FaIcon(
                    _isConnected ? FontAwesomeIcons.wifi : FontAwesomeIcons.wifi,
                    size: 20,
                    color: _isConnected ? AppTheme.success : AppTheme.error,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _isConnected ? 'Conectado a raspberry.local:8080' : 'Desconectado',
                    style: const TextStyle(
                      fontFamily: AppTheme.fontName,
                      fontSize: 14,
                      color: AppTheme.darkText,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTemperatureCard() {
    if (_devices.isEmpty) return const SizedBox.shrink();

    final device = _devices.first;
    final isTempValid = device.value > -50 && device.value < 100;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Temperatura',
                  style: TextStyle(
                    fontFamily: AppTheme.fontName,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: AppTheme.darkText,
                  ),
                ),
                FaIcon(
                  FontAwesomeIcons.temperatureHigh,
                  size: 18,
                  color: isTempValid ? AppTheme.success : AppTheme.error,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                AnimatedBuilder(
                  animation: AlwaysStoppedAnimation(1.0),
                  builder: (context, child) {
                    final progress = (device.value + 40) / 120;
                    return CircularProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      strokeWidth: 8,
                      backgroundColor: AppTheme.cardBackground,
                    );
                  },
                ),
                const SizedBox(width: 16),
                Text(
                  device.valueDisplay,
                  style: TextStyle(
                    fontFamily: AppTheme.fontName,
                    fontWeight: FontWeight.w700,
                    fontSize: 48,
color: isTempValid ? AppTheme.success : AppTheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              device.statusText,
              style: TextStyle(
                fontFamily: AppTheme.fontName,
                fontSize: 14,
                color: device.isConnected ? AppTheme.lightText : AppTheme.deactivatedText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHumidityCard() {
    if (_devices.isEmpty) return const SizedBox.shrink();

    final device = _devices.first;
    final isHumValid = device.value >= 0 && device.value <= 100;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Humedad',
                  style: TextStyle(
                    fontFamily: AppTheme.fontName,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: AppTheme.darkText,
                  ),
                ),
                FaIcon(
                  FontAwesomeIcons.leaf,
                  size: 18,
                  color: isHumValid ? AppTheme.success : AppTheme.error,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                AnimatedBuilder(
                  animation: AlwaysStoppedAnimation(1.0),
                  builder: (context, child) {
final progress = device.value / 100;
                    return CircularProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      strokeWidth: 8,
                      backgroundColor: AppTheme.cardBackground,
                    );
                  },
                ),
                const SizedBox(width: 16),
                Text(
                  '${device.value.toInt()}%',
                  style: TextStyle(
                    fontFamily: AppTheme.fontName,
                    fontWeight: FontWeight.w700,
                    fontSize: 48,
                    color: isHumValid ? AppTheme.success : AppTheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              device.statusText,
              style: TextStyle(
                fontFamily: AppTheme.fontName,
                fontSize: 14,
                color: device.isConnected ? AppTheme.lightText : AppTheme.deactivatedText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHealthRow() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Text(
              'Estado API',
              style: TextStyle(
                fontFamily: AppTheme.fontName,
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: AppTheme.darkText,
              ),
            ),
            const Spacer(),
            StreamBuilder<bool>(
              stream: widget.mqttService.connectionStream,
              builder: (context, snapshot) {
                final mqttOk = snapshot.data ?? false;
                return ElevatedButton(
                  onPressed: () async {
                    final httpOk = await _raspberryService.checkHealth();
                    if (mounted) {
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            httpOk
                                ? 'API Raspberry Pi OK'
                                : 'API Raspberry Pi no responde',
                          ),
                          backgroundColor: httpOk ? AppTheme.success : AppTheme.error,
                        ),
                      );
                    }
                  },
                  child: Text(
                    mqttOk ? 'Verificar' : 'Sin conexión',
                    style: const TextStyle(
                      fontFamily: AppTheme.fontName,
                      color: Colors.white,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}