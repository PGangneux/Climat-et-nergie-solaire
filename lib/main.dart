import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
 
import 'package:climat_et_energie_solaire/main/app_shell.dart';
import 'package:climat_et_energie_solaire/main/theme.dart';
 
Future<void> main() async {
  // Nécessaire pour utiliser `SharedPreferences` avant `runApp()`.
  WidgetsFlutterBinding.ensureInitialized();
 
  // Chargement des variables d'environnement depuis le fichier assets/env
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
      theme: ClimatEnergieTheme.themeData,
      debugShowCheckedModeBanner: false,
      home: const AppShell(),
    );
  }
}
 