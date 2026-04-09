import 'package:client/ApiConfig.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

final storage = const FlutterSecureStorage();

final apiConfigProvider =
StateNotifierProvider<ApiConfigNotifier, ApiConfig>((ref) {
  return ApiConfigNotifier();
});

void main() {
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Bake Track',
      theme: ThemeData(
        primarySwatch: Colors.orange,
      ),
      home: const HomePage(),
    );
  }

}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("BakeTrack"),
      ),

      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(
                color: Colors.orange,
              ),
              child: Text(
                "Menu",
                style: TextStyle(color: Colors.white, fontSize: 24),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text("Home"),
              onTap: () {
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.bar_chart),
              title: const Text("Dashboard"),
              onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DashboardPage(),
                    )
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text("Settings"),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SettingsPage(),
                  ),
                );
              },
            )
          ],
        ),
      ),
      body: const Center(
        child: Text("Home"),
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: const Center(child: Text('Statistics')),
    );
  }
}

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _SettingsPage();
}

class _SettingsPage extends ConsumerState<SettingsPage> {

  final hostController = TextEditingController();
  final portController = TextEditingController();
  final apiKeyController = TextEditingController();

  String? scheme;
  bool isLoading = false;
  ApiConfig? lastConfig;

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(apiConfigProvider);

    if (lastConfig != config) {
      scheme = config.scheme;
      hostController.text = config.host;
      portController.text = config.port.toString();
      apiKeyController.text = config.apiKey;
      lastConfig = config;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: config.scheme,
              decoration: const InputDecoration(
                labelText: "Protocol",
              ),
              items: const [
                DropdownMenuItem(value: "http", child: Text("http")),
                DropdownMenuItem(value: "https", child: Text("https")),
              ],
              onChanged: (v) {
                setState(() {
                  scheme = v!;
                });
              },
            ),
            TextField(
              controller: hostController,
              decoration: const InputDecoration(
                labelText: "IP / Domain",
                hintText: '192.168.0.10 or example.com'
              ),
            ),
            TextField(
              controller: portController,
              decoration: const InputDecoration(
                labelText: "Port (1-65535)",
                hintText: "3000",
              ),
            ),
            TextField(
              controller: apiKeyController,
              decoration: const InputDecoration(
                labelText: "Api Key",
              ),
            ),
            const SizedBox(height: 20),
            
            ElevatedButton(
                onPressed: () async {
                  final port = int.tryParse(portController.text);

                  if (port == null || port < 1 || port > 65535) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Port is invalid")),
                    );
                    return;
                  }

                  final newConfig = ApiConfig(
                      scheme: scheme!,
                      host: hostController.text,
                      port: port,
                      apiKey: apiKeyController.text
                  );
                  await ref.read(apiConfigProvider.notifier).save(newConfig);

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Saved"))
                  );
                },
                child: const Text("Save")
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: isLoading ? null
                  : () async {
                setState(() => isLoading = true);
                try {
                  final res = await Http.get(ref, "/ping");

                  if (res.statusCode == 200) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Connected Successfully"))
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Error: ${res.statusCode}"))
                    );
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Failed: $e"))
                  );
                }
                setState(() => isLoading = false);
              },
                child: isLoading ? const CircularProgressIndicator() : Text("Connection test"),
            ),
          ],
        ),
      ),
    );
  }
}

class ApiConfigNotifier extends StateNotifier<ApiConfig> {
  ApiConfigNotifier()
      : super(ApiConfig(
    scheme: 'http',
    host: '127.0.0.1',
    port: 3000,
    apiKey: '',
  )) {
    load();
  }

  Future<void> load() async {
    final scheme = await storage.read(key: 'scheme') ?? 'http';
    final host = await storage.read(key: 'host') ?? '127.0.0.1';
    final port = int.tryParse(await storage.read(key: 'port') ?? '') ?? 3000;
    final apiKey = await storage.read(key: 'apiKey') ?? '';

    state = ApiConfig(
      scheme: scheme,
      host: host,
      port: port,
      apiKey: apiKey,
    );
  }

  Future<void> save(ApiConfig config) async {
    state = config;

    await storage.write(key: 'scheme', value: config.scheme);
    await storage.write(key: 'host', value: config.host);
    await storage.write(key: 'port', value: config.port.toString());
    await storage.write(key: 'apiKey', value: config.apiKey);
  }
}

class Http {
  static Future<http.Response> get(
      WidgetRef ref,
      String path,
      ) async {
    final config = ref.read(apiConfigProvider);

    final uri = Uri.parse('${config.baseURL}$path');

    final response = await http.get(
      uri,
      headers: {
        'x-api-key': config.apiKey,
      },
    );

    return response;
  }
}