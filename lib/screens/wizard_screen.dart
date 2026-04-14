import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../core/solar_engine.dart';
import 'sld_report_screen.dart';

class WizardScreen extends StatefulWidget {
  const WizardScreen({super.key});

  @override
  State<WizardScreen> createState() => _WizardScreenState();
}

class _WizardScreenState extends State<WizardScreen> {
  final _formKey = GlobalKey<FormState>();

  String _selectedPanel = 'Jinko Solar 550W Tiger Pro';
  int _panelCount = 4;
  String _selectedStandard = 'IEC'; // Toggle State
  double _peakSunHours = 5.5; // Default PSH
  bool _isLoadingLocation = false;

  final _battVoltCtrl = TextEditingController(text: "48");
  final _distFuseCtrl = TextEditingController(text: "10");
  final _distMpptCtrl = TextEditingController(text: "2");
  final _distBattCtrl = TextEditingController(text: "1");
  final _cableCostCtrl = TextEditingController(text: "2.50");

  final _customPowerCtrl = TextEditingController(text: "300");
  final _customIscCtrl = TextEditingController(text: "9.5");

  Future<void> _fetchLocalSolarData() async {
    setState(() => _isLoadingLocation = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw Exception("Location denied");
      }
      Position pos = await Geolocator.getCurrentPosition();

      final url = Uri.parse('https://api.open-meteo.com/v1/forecast?latitude=${pos.latitude}&longitude=${pos.longitude}&daily=shortwave_radiation_sum&timezone=auto');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> radiation = data['daily']['shortwave_radiation_sum'];
        double sum = radiation.fold(0.0, (prev, element) => prev + (element ?? 0.0));
        double avg = (sum / radiation.length) / 3.6; // Convert MJ/m2 to kWh/m2 (PSH)

        setState(() {
          _peakSunHours = avg;
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Location verified. Local PSH set to ${_peakSunHours.toStringAsFixed(2)} hrs")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to fetch location. Using default 5.5 hrs.")));
    } finally {
      setState(() => _isLoadingLocation = false);
    }
  }

  void _calculate() {
    if (_formKey.currentState!.validate()) {
      double panelPower = _selectedPanel == 'Custom Manual Entry'
          ? double.parse(_customPowerCtrl.text) : SolarEngine.panelDatabase[_selectedPanel]!['power']!;
      double panelIsc = _selectedPanel == 'Custom Manual Entry'
          ? double.parse(_customIscCtrl.text) : SolarEngine.panelDatabase[_selectedPanel]!['isc']!;

      Map<String, dynamic> data = {
        'power': panelPower * _panelCount,
        'pvIsc': panelIsc * (_panelCount / 2),
        'battVolt': double.parse(_battVoltCtrl.text),
        'mpptV': 150.0,
        'distFuse': double.parse(_distFuseCtrl.text),
        'distMppt': double.parse(_distMpptCtrl.text),
        'distBatt': double.parse(_distBattCtrl.text),
        'tempDerating': 0.9,
        'cableCost': double.parse(_cableCostCtrl.text),
        'standard': _selectedStandard,
        'psh': _peakSunHours,
      };

      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => SLDReportScreen(data: data, isViewOnly: false)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("SYSTEM CONFIGURATOR")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("0. COMPLIANCE STANDARD", style: TextStyle(color: Color(0xFF2DD4BF), fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Center(
                child: ToggleButtons(
                  isSelected: [_selectedStandard == 'IEC', _selectedStandard == 'NEC'],
                  onPressed: (index) => setState(() => _selectedStandard = index == 0 ? 'IEC' : 'NEC'),
                  borderRadius: BorderRadius.circular(10),
                  selectedColor: Colors.black,
                  fillColor: const Color(0xFF2DD4BF),
                  color: Colors.white,
                  children: const [
                    Padding(padding: EdgeInsets.symmetric(horizontal: 30), child: Text("IEC")),
                    Padding(padding: EdgeInsets.symmetric(horizontal: 30), child: Text("NEC")),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(10)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Solar Irradiance (PSH)", style: TextStyle(color: Colors.white70)),
                        Text("${_peakSunHours.toStringAsFixed(2)} Hours/Day", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: _isLoadingLocation ? null : _fetchLocalSolarData,
                      icon: _isLoadingLocation ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.location_on),
                      label: const Text("GPS Auto"),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF38BDF8), foregroundColor: Colors.black),
                    )
                  ],
                ),
              ),

              const SizedBox(height: 30),
              const Text("1. COMPONENT DATABASE", style: TextStyle(color: Color(0xFF2DD4BF), fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _selectedPanel,
                dropdownColor: Theme.of(context).colorScheme.surface,
                decoration: InputDecoration(filled: true, fillColor: Colors.white10, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                items: SolarEngine.panelDatabase.keys.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
                onChanged: (val) => setState(() => _selectedPanel = val!),
              ),
              const SizedBox(height: 10),

              if (_selectedPanel == 'Custom Manual Entry') ...[
                _buildInput(_customPowerCtrl, "Custom Single Panel Power (W)"),
                _buildInput(_customIscCtrl, "Custom Single Panel Isc (A)"),
              ],

              TextFormField(
                initialValue: _panelCount.toString(),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Number of Panels", filled: true, fillColor: Colors.white10),
                onChanged: (val) => setState(() => _panelCount = int.tryParse(val) ?? 1),
              ),

              const SizedBox(height: 30),
              const Text("2. SYSTEM VOLTAGES & ROUTING", style: TextStyle(color: Color(0xFF2DD4BF), fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              _buildInput(_battVoltCtrl, "Battery Voltage (V)"),
              _buildInput(_distFuseCtrl, "Panels to Fuse Box Distance (m)"),
              _buildInput(_distMpptCtrl, "Fuse Box to MPPT Distance (m)"),
              _buildInput(_distBattCtrl, "MPPT to Battery Distance (m)"),

              const SizedBox(height: 30),
              const Text("3. BILL OF MATERIALS ESTIMATE", style: TextStyle(color: Color(0xFF2DD4BF), fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              _buildInput(_cableCostCtrl, "Average Cable Cost per meter (\$)"),

              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  onPressed: _calculate,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2DD4BF), foregroundColor: Colors.black),
                  child: const Text("GENERATE ENGINEERING REPORT", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInput(TextEditingController ctrl, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: ctrl,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: label, filled: true, fillColor: Colors.white10, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
      ),
    );
  }
}