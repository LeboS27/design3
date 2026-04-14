import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class SolarEngine {
  static const double copperResistivity = 0.0183;
  static const List<double> standardCables = [1.5, 2.5, 4.0, 6.0, 10.0, 16.0, 25.0, 35.0, 50.0, 70.0, 95.0, 120.0];
  static const List<int> standardProtection = [10, 15, 20, 25, 32, 40, 50, 63, 80, 100, 125, 150, 200, 250];

  static const Map<String, Map<String, double>> panelDatabase = {
    'Jinko Solar 550W Tiger Pro': {'power': 550.0, 'isc': 14.0},
    'Canadian Solar 450W HiKu': {'power': 450.0, 'isc': 11.6},
    'JA Solar 330W Poly': {'power': 330.0, 'isc': 9.3},
    'Custom Manual Entry': {'power': 0.0, 'isc': 0.0},
  };

  // Adjust multiplier based on Standard
  static double getMultiplier(String standard, bool isPV) {
    if (standard == 'NEC' && isPV) return 1.56; // NEC requires 1.56x for PV
    return 1.25; // IEC standard continuous load
  }

  static int getProtection(double current, String standard, bool isPV) {
    double designCurrent = current * getMultiplier(standard, isPV);
    return standardProtection.firstWhere((rating) => rating >= designCurrent, orElse: () => standardProtection.last);
  }

  static double getCableArea(double current, double distance, double voltage, double tempDerating, String standard, bool isPV) {
    double designCurrent = (current * getMultiplier(standard, isPV)) / tempDerating;
    double maxVdAllowed = voltage * 0.03; // Max 3% drop
    double requiredArea = (2 * distance * designCurrent * copperResistivity) / maxVdAllowed;
    return standardCables.firstWhere((size) => size >= requiredArea, orElse: () => standardCables.last);
  }

  // Calculate actual percentage voltage drop
  static double getActualVoltageDrop(double current, double distance, double voltage, double cableArea) {
    if (cableArea <= 0) return 0.0;
    double vd = (2 * distance * current * copperResistivity) / cableArea;
    return (vd / voltage) * 100;
  }

  static Future<void> saveProject(String projectName, Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList('project_history') ?? [];
    data['project_name'] = projectName;
    data['date'] = DateTime.now().toIso8601String();
    history.insert(0, jsonEncode(data));
    await prefs.setStringList('project_history', history);
  }

  static Future<List<Map<String, dynamic>>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList('project_history') ?? [];
    return history.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
  }
}