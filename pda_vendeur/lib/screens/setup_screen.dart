import 'package:flutter/material.dart';
import '../services/config_service.dart';

class SetupScreen extends StatefulWidget {
  final ValueChanged<PdaConfiguration> onConfigComplete;
  final String? initialMessage;

  const SetupScreen({
    super.key,
    required this.onConfigComplete,
    this.initialMessage,
  });

  @override
  _SetupScreenState createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final TextEditingController _codeController = TextEditingController();
  bool _isSaving = false;
  String? _errorMessage;
  String _configurationType = 'distributor';
  String? _selectedFranchiseId;
  List<FranchiseOption> _franchises = [];
  bool _isLoadingFranchises = true;

  @override
  void initState() {
    super.initState();
    _errorMessage = widget.initialMessage;
    _loadFranchises();
  }

  Future<void> _loadFranchises() async {
    try {
      final franchises = await ConfigService.getFranchises();
      if (!mounted) return;
      setState(() {
        _franchises = franchises;
        _selectedFranchiseId = franchises.isNotEmpty
            ? franchises.first.id
            : null;
        _isLoadingFranchises = false;
      });
    } catch (error) {
      debugPrint('Erreur de chargement des franchises : $error');
      if (!mounted) return;
      setState(() {
        _isLoadingFranchises = false;
        _errorMessage =
            'Impossible de charger les franchises. Vérifiez la connexion et réessayez.';
      });
    }
  }

  Future<void> _saveConfiguration() async {
    if (_isSaving) return;

    final code = _codeController.text.trim();
    if (_configurationType == 'distributor' && code.isEmpty) {
      setState(() => _errorMessage = 'Veuillez saisir un code distributeur.');
      return;
    }
    if (_configurationType == 'franchise' && _selectedFranchiseId == null) {
      setState(() => _errorMessage = 'Aucune franchise disponible.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      if (_configurationType == 'distributor') {
        final isRegistered = await ConfigService.isDistributorRegistered(code);
        if (!isRegistered) {
          if (mounted) {
            setState(() {
              _errorMessage =
                  'Ce code distributeur n’existe pas. Merci de contacter un administrateur.';
            });
          }
          return;
        }
        await ConfigService.setDistributorCode(code);
        if (mounted) {
          widget.onConfigComplete(PdaConfiguration.distributor(code));
        }
      } else {
        final franchise = await ConfigService.getFranchise(
          _selectedFranchiseId!,
        );
        if (franchise == null) {
          if (mounted) {
            setState(
              () => _errorMessage =
                  'Cette franchise n’existe plus. Actualisez la liste et réessayez.',
            );
          }
          return;
        }
        await ConfigService.setFranchise(franchise);
        if (mounted) {
          widget.onConfigComplete(PdaConfiguration.franchise(franchise));
        }
      }
    } catch (error) {
      debugPrint('Erreur de vérification du code distributeur : $error');
      if (mounted) {
        setState(() {
          _errorMessage =
              'Impossible de vérifier le code. Vérifiez la connexion et réessayez.';
        });
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF00256C), // Pepsi Dark Blue
              Color(0xFF0051BA), // Pepsi Bright Blue
              Color(0xFFC8102E), // Pepsi Red Accent
            ],
            stops: [0.0, 0.6, 1.0],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 16.0,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // --- ILLUSTRATION CANETTE PEPSI (Flutter Native) ---
                  const PepsiCanWidget(),
                  const SizedBox(height: 24),

                  // --- CARTE FORMULAIRE ---
                  Card(
                    elevation: 12,
                    shadowColor: Colors.black45,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    color: Colors.white.withOpacity(0.95),
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Titre principal
                          Text(
                            'Configuration Dépôt PDA',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF00256C),
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Choisissez un distributeur ou une franchise GMS',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.black54,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 24),

                          DropdownButtonFormField<String>(
                            initialValue: _configurationType,
                            decoration: const InputDecoration(
                              labelText: 'Type de configuration',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'distributor',
                                child: Text('Distributeur'),
                              ),
                              DropdownMenuItem(
                                value: 'franchise',
                                child: Text('GMS — Franchise'),
                              ),
                            ],
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    if (value == null) return;
                                    setState(() {
                                      _configurationType = value;
                                      _errorMessage = null;
                                    });
                                  },
                          ),
                          const SizedBox(height: 12),
                          if (_configurationType == 'distributor')
                            TextField(
                              controller: _codeController,
                              keyboardType: TextInputType.number,
                              onChanged: (_) {
                                if (_errorMessage != null) {
                                  setState(() => _errorMessage = null);
                                }
                              },
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF00256C),
                              ),
                              decoration: InputDecoration(
                                labelText: 'Code Distributeur',
                                prefixIcon: const Icon(
                                  Icons.qr_code_scanner,
                                  color: Color(0xFF0051BA),
                                ),
                                filled: true,
                                fillColor: Colors.grey.shade100,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF0051BA),
                                    width: 2,
                                  ),
                                ),
                              ),
                            )
                          else
                            DropdownButtonFormField<String>(
                              initialValue: _selectedFranchiseId,
                              decoration: const InputDecoration(
                                labelText: 'Franchise',
                                border: OutlineInputBorder(),
                              ),
                              items: _franchises
                                  .map(
                                    (franchise) => DropdownMenuItem(
                                      value: franchise.id,
                                      child: Text(franchise.name),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _isSaving || _isLoadingFranchises
                                  ? null
                                  : (value) {
                                      setState(() {
                                        _selectedFranchiseId = value;
                                        _errorMessage = null;
                                      });
                                    },
                            ),
                          if (_configurationType == 'franchise' &&
                              _franchises.any(
                                (franchise) =>
                                    franchise.id == _selectedFranchiseId &&
                                    (franchise.imageUrl?.isNotEmpty ?? false),
                              )) ...[
                            const SizedBox(height: 12),
                            Center(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  _franchises
                                      .firstWhere(
                                        (franchise) =>
                                            franchise.id ==
                                            _selectedFranchiseId,
                                      )
                                      .imageUrl!,
                                  height: 96,
                                  width: 160,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          ],
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 12,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                          const SizedBox(height: 24),

                          // Bouton de validation
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed:
                                  _isSaving ||
                                      (_configurationType == 'franchise' &&
                                          _isLoadingFranchises)
                                  ? null
                                  : _saveConfiguration,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0051BA),
                                overlayColor: const Color(0xFF00256C),
                                elevation: 4,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isSaving
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: const [
                                        Icon(
                                          Icons.check_circle_outline,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'VALIDER ET ENREGISTRER',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  const Text(
                    'Varun Beverages Morocco • Enterprise Mobility',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Widget dessinant la canette Pepsi en Pure Flutter
class PepsiCanWidget extends StatelessWidget {
  const PepsiCanWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      height: 180,
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Couvercle métallique du haut
          Container(
            height: 12,
            width: 82,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFE0E0E0),
                  Color(0xFF9E9E9E),
                  Color(0xFFF5F5F5),
                ],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(8),
              ),
              border: Border.all(color: Colors.grey.shade400, width: 0.5),
            ),
          ),
          // Corps de la canette
          Expanded(
            child: Container(
              width: 92,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4),
                  bottom: Radius.circular(10),
                ),
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0xFF001A4D),
                    Color(0xFF0051BA),
                    Color(0xFF00256C),
                  ],
                ),
                border: Border.all(color: Colors.white24, width: 0.5),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo Globe Pepsi
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    padding: const EdgeInsets.all(2),
                    child: ClipOval(
                      child: Column(
                        children: [
                          Expanded(
                            child: Container(
                              color: const Color(0xFFC8102E),
                            ), // Partie rouge
                          ),
                          Container(
                            height: 8,
                            color: Colors.white, // Vague blanche
                          ),
                          Expanded(
                            child: Container(
                              color: const Color(0xFF0051BA),
                            ), // Partie bleue
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Inscription Pepsi
                  Text(
                    'PEPSI',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      letterSpacing: 2.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Ring métallique du bas
          Container(
            height: 6,
            width: 80,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF9E9E9E),
                  Color(0xFFE0E0E0),
                  Color(0xFF757575),
                ],
              ),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
