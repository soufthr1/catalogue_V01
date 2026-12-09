import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConfigService {
  static const String _keyDistributorCode = 'distributor_code';
  static const String _keyConfigurationType = 'configuration_type';
  static const String _keyFranchiseId = 'franchise_id';
  static const String _keyFranchiseName = 'franchise_name';

  static Future<List<FranchiseOption>> getFranchises() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('franchises')
        .get(const GetOptions(source: Source.server));
    return snapshot.docs
        .map(
          (document) => FranchiseOption(
            id: document.id,
            name: document.data()['name']?.toString() ?? document.id,
            imageUrl: document.data()['imageUrl']?.toString(),
          ),
        )
        .toList()
      ..sort((first, second) => first.name.compareTo(second.name));
  }

  static Future<bool> isDistributorRegistered(String code) async {
    final distributor = await FirebaseFirestore.instance
        .collection('distributors')
        .doc(code)
        .get(const GetOptions(source: Source.server));
    return distributor.exists;
  }

  static Future<FranchiseOption?> getFranchise(String id) async {
    final franchise = await FirebaseFirestore.instance
        .collection('franchises')
        .doc(id)
        .get(const GetOptions(source: Source.server));
    if (!franchise.exists) return null;
    return FranchiseOption(
      id: franchise.id,
      name: franchise.data()?['name']?.toString() ?? franchise.id,
      imageUrl: franchise.data()?['imageUrl']?.toString(),
    );
  }

  // Sauvegarder le code distributeur
  static Future<void> setDistributorCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDistributorCode, code);
    await prefs.setString(_keyConfigurationType, 'distributor');
    await prefs.remove(_keyFranchiseId);
    await prefs.remove(_keyFranchiseName);
  }

  static Future<void> setFranchise(FranchiseOption franchise) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyConfigurationType, 'franchise');
    await prefs.setString(_keyFranchiseId, franchise.id);
    await prefs.setString(_keyFranchiseName, franchise.name);
    await prefs.remove(_keyDistributorCode);
  }

  static Future<PdaConfiguration?> getConfiguration() async {
    final prefs = await SharedPreferences.getInstance();
    final type = prefs.getString(_keyConfigurationType);
    if (type == 'franchise') {
      final id = prefs.getString(_keyFranchiseId);
      if (id == null || id.isEmpty) return null;
      return PdaConfiguration.franchise(
        FranchiseOption(id: id, name: prefs.getString(_keyFranchiseName) ?? id),
      );
    }

    final code = prefs.getString(_keyDistributorCode);
    if (code == null || code.trim().isEmpty) return null;
    return PdaConfiguration.distributor(code.trim());
  }

  // Effacer la configuration (Menu Admin / Réinitialisation)
  static Future<void> clearConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyDistributorCode);
    await prefs.remove(_keyConfigurationType);
    await prefs.remove(_keyFranchiseId);
    await prefs.remove(_keyFranchiseName);
  }
}

class FranchiseOption {
  final String id;
  final String name;
  final String? imageUrl;

  const FranchiseOption({required this.id, required this.name, this.imageUrl});
}

class PdaConfiguration {
  final String type;
  final String id;
  final String name;

  const PdaConfiguration._({
    required this.type,
    required this.id,
    required this.name,
  });

  factory PdaConfiguration.distributor(String code) {
    return PdaConfiguration._(type: 'distributor', id: code, name: code);
  }

  factory PdaConfiguration.franchise(FranchiseOption franchise) {
    return PdaConfiguration._(
      type: 'franchise',
      id: franchise.id,
      name: franchise.name,
    );
  }

  bool get isFranchise => type == 'franchise';
}
