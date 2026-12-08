import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart'; // 1. Importer firebase_core
import 'package:pda_vendeur_flutter/screens/catalogue_screen.dart';
import 'package:pda_vendeur_flutter/screens/setup_screen.dart';
import 'package:pda_vendeur_flutter/services/config_service.dart';

void main() async {
  // 2. Assurer la liaison des widgets Flutter avant tout appel asynchrone
  WidgetsFlutterBinding.ensureInitialized();

  // 3. Initialiser Firebase
  await Firebase.initializeApp();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  String? _distributorCode;
  String? _setupNotice;
  String? _startupError;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    if (mounted && !_isLoading) {
      setState(() {
        _isLoading = true;
        _startupError = null;
      });
    }

    try {
      final savedCode = await ConfigService.getDistributorCode();
      String? registeredCode;

      if (savedCode != null && savedCode.trim().isNotEmpty) {
        final code = savedCode.trim();
        if (await ConfigService.isDistributorRegistered(code)) {
          registeredCode = code;
        } else {
          await ConfigService.clearConfig();
        }
      }

      if (!mounted) return;
      setState(() {
        _distributorCode = registeredCode;
        _setupNotice = savedCode != null && registeredCode == null
            ? 'Le code enregistré n’existe plus dans Firebase. Saisissez un code valide.'
            : null;
        _isLoading = false;
      });
    } catch (error) {
      debugPrint('Erreur de vérification du dépôt configuré : $error');
      if (!mounted) return;
      setState(() {
        _startupError =
            'Impossible de vérifier le code distributeur. Vérifiez la connexion et réessayez.';
        _isLoading = false;
      });
    }
  }

  void _onConfigComplete(String code) {
    setState(() {
      _distributorCode = code;
      _setupNotice = null;
      _startupError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const MaterialApp(
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    if (_startupError != null) {
      return MaterialApp(
        title: 'Catalogue Mobile PDA',
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_startupError!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadConfig,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return MaterialApp(
      title: 'Catalogue Mobile PDA',
      debugShowCheckedModeBanner: false,
      home: _distributorCode == null
          ? SetupScreen(
              onConfigComplete: _onConfigComplete,
              initialMessage: _setupNotice,
            )
          : CatalogueScreen(distributorCode: _distributorCode!),
    );
  }
}
