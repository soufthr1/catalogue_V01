import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConfigService {
  static const String _keyDistributorCode = 'distributor_code';

  static Future<bool> isDistributorRegistered(String code) async {
    final distributor = await FirebaseFirestore.instance
        .collection('distributors')
        .doc(code)
        .get(const GetOptions(source: Source.server));
    return distributor.exists;
  }

  // Sauvegarder le code distributeur
  static Future<void> setDistributorCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDistributorCode, code);
  }

  // Récupérer le code distributeur conservé localement
  static Future<String?> getDistributorCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyDistributorCode);
  }

  // Effacer la configuration (Menu Admin / Réinitialisation)
  static Future<void> clearConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyDistributorCode);
  }
}
