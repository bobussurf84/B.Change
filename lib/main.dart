import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// Remplacé automatiquement par le workflow GitHub (USER/REPO).
const ratesUrl =
    'https://raw.githubusercontent.com/USER/REPO/main/data/rates.json';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext c) => MaterialApp(
        title: 'DZ Change',
        theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
        home: const Home(),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  Map<String, dynamic>? data;
  String? error;
  bool loading = false;
  String query = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    final prefs = await SharedPreferences.getInstance();
    try {
      final r = await http.get(Uri.parse(ratesUrl)).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      await prefs.setString('cache', r.body);
      data = jsonDecode(r.body);
      error = null;
    } catch (e) {
      final cached = prefs.getString('cache');
      if (cached != null) {
        data = jsonDecode(cached);
        error = 'Hors ligne - dernières données en cache';
      } else {
        error = 'Impossible de charger les taux: $e';
      }
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final official = (data?['official'] ?? {}) as Map<String, dynamic>;
    final parallel = (data?['parallel'] ?? {}) as Map<String, dynamic>;
    final codes = {...official.keys, ...parallel.keys}
        .where((k) => k.contains(query.toUpperCase()))
        .toList()
      ..sort();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Taux DZD'),
        actions: [IconButton(onPressed: load, icon: const Icon(Icons.refresh))],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: TextField(
            decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search), hintText: 'Devise (USD, EUR...)', border: OutlineInputBorder()),
            onChanged: (v) => setState(() => query = v),
          ),
        ),
        if (data != null)
          Text('Mise à jour : ${data!['updated']}', style: Theme.of(context).textTheme.bodySmall),
        if (error != null)
          Padding(padding: const EdgeInsets.all(8), child: Text(error!, style: const TextStyle(color: Colors.orange))),
        if (loading) const LinearProgressIndicator(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: load,
            child: ListView.builder(
              itemCount: codes.length,
              itemBuilder: (_, i) {
                final k = codes[i];
                final o = official[k];
                final p = parallel[k];
                final ov = o?['sell'], pv = p?['sell'];
                double? spread;
                if (ov is num && pv is num && ov > 0) spread = (pv - ov) / ov * 100;
                return Card(
                  child: ListTile(
                    title: Text(k, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        'Officiel: ${_f(o)}\nParallèle: ${_f(p)}'
                        '${spread != null ? "\nÉcart: ${spread.toStringAsFixed(1)} %" : ""}'),
                    isThreeLine: true,
                  ),
                );
              },
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(6),
          child: Text('Taux indicatifs, non contractuels.', style: TextStyle(fontSize: 11)),
        ),
      ]),
    );
  }

  String _f(dynamic m) {
    if (m == null) return '—';
    final b = m['buy'], s = m['sell'];
    return '${b ?? "—"} / ${s ?? "—"} DZD';
  }
}
