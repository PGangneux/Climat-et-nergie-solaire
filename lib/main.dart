import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:climat_et_energie_solaire/barre_recherche.dart';
import 'package:climat_et_energie_solaire/climat.dart';
import 'package:climat_et_energie_solaire/temperatures_ville.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: 'assets/env');
    debugPrint('DOTENV : initialisation réussie');
  } catch (e) {
    debugPrint('DOTENV : ERREUR : $e');
    dotenv.loadFromString(envString: '');
  }

  runApp(const ClimatApp());
}

class ClimatApp extends StatelessWidget {
  const ClimatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Climat et énergie solaire',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  String? localisationRecherchee;

  void rechercher(String localisation) {
    setState(() {
      localisationRecherchee = localisation;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Climat et énergie solaire')),
      body: Column(
        children: [
          ElevatedButton(
            onPressed: () {
              rechercher("");
            },
            child: const Text("Ma position"),
          ),
          BarreRecherche(onSearch: rechercher),
          Expanded(
            child:
                localisationRecherchee == null ||
                    localisationRecherchee!.isEmpty
                ? const Center(
                    child: Text(
                      "Recherchez une ville pour voir sa température",
                    ),
                  )
                : TemperaturesVille(ville: localisationRecherchee!),
          ),
        ],
      ),
    );
  }
}
