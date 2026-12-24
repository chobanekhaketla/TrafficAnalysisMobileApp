import 'package:flutter/material.dart';
import '../config/app_config.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _baseUrlController = TextEditingController();
  final _apiKeyController = TextEditingController();
  final _cameraIdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _baseUrlController.text = AppConfig.baseUrl;
    _apiKeyController.text = AppConfig.apiKey;
    _cameraIdController.text = AppConfig.cameraId;
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _apiKeyController.dispose();
    _cameraIdController.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    await AppConfig.setBaseUrl(_baseUrlController.text);
    await AppConfig.setApiKey(_apiKeyController.text);
    await AppConfig.setCameraId(_cameraIdController.text);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings saved')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveSettings,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            TextField(
              controller: _baseUrlController,
              decoration: const InputDecoration(
                labelText: 'Base URL',
                helperText: 'e.g. http://192.168.1.50:5000',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _apiKeyController,
              decoration: const InputDecoration(
                labelText: 'API Key',
              ),
              obscureText: true,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _cameraIdController,
              decoration: const InputDecoration(
                labelText: 'Camera ID',
              ),
            ),
            const SizedBox(height: 32),
            ListTile(
              title: const Text('Producer ID'),
              subtitle: Text(AppConfig.producerId),
            ),
          ],
        ),
      ),
    );
  }
}
