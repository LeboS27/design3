import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/solar_engine.dart';

class SLDReportScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isViewOnly;

  const SLDReportScreen({super.key, required this.data, this.isViewOnly = false});

  Future<void> _generatePdf(BuildContext context) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text("SOLAR PRO MAX - ENGINEERING REPORT", style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 20),
              pw.Text("Standard Used: ${data['standard'] ?? 'IEC'}"),
              pw.Text("Total Array Power: ${data['power']}W"),
              pw.Text("Battery Voltage: ${data['battVolt']}V"),
              pw.Text("Calculated Local PSH: ${(data['psh'] ?? 5.5).toStringAsFixed(2)} hrs"),
              pw.Divider(),
              pw.Text("BILL OF MATERIALS", style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
              pw.Text("Total Cable Needed: ${data['distFuse'] + data['distMppt'] + data['distBatt']} meters"),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    String standard = data['standard'] ?? 'IEC';
    double psh = data['psh'] ?? 5.5;
    double battLoadIsc = data['power'] / data['battVolt'];

    int pvProtection = SolarEngine.getProtection(data['pvIsc'], standard, true);
    int battProtection = SolarEngine.getProtection(battLoadIsc, standard, false);

    double pvCable = SolarEngine.getCableArea(data['pvIsc'], data['distFuse'], data['mpptV'], data['tempDerating'], standard, true);
    double battCable = SolarEngine.getCableArea(battLoadIsc, data['distBatt'], data['battVolt'], data['tempDerating'], standard, false);

    double pvVd = SolarEngine.getActualVoltageDrop(data['pvIsc'], data['distFuse'], data['mpptV'], pvCable);
    double battVd = SolarEngine.getActualVoltageDrop(battLoadIsc, data['distBatt'], data['battVolt'], battCable);

    double totalDistance = data['distFuse'] + data['distMppt'] + data['distBatt'];
    double estCableCost = totalDistance * data['cableCost'];
    double estBreakerCost = 45.00;
    double totalBOM = estCableCost + estBreakerCost;

    double dailyYieldKwh = (data['power'] * psh) / 1000;
    double annualCo2OffsetKg = dailyYieldKwh * 365 * 0.4;

    return Scaffold(
      appBar: AppBar(
        title: const Text("SYSTEM ARCHITECTURE"),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
            onPressed: () => _generatePdf(context),
            tooltip: "Export PDF",
          ),
          if (!isViewOnly)
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: () {
                SolarEngine.saveProject("System - ${data['power']}W", data);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Project Saved!")));
                Navigator.pop(context);
              },
            )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("SINGLE LINE SCHEMATIC", style: TextStyle(color: Color(0xFF2DD4BF), fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.5)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFF38BDF8), borderRadius: BorderRadius.circular(10)),
                  child: Text(standard, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                )
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 10),
              decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white12)),
              child: Column(
                children: [
                  _buildNode(Icons.solar_power, "PV ARRAY", "${data['power']}W"),
                  _buildWire("${data['distFuse']}m • $pvCable mm²", pvProtection, pvVd),
                  _buildNode(Icons.developer_board, "MPPT INVERTER", "Charge Controller"),
                  _buildWire("${data['distBatt']}m • $battCable mm²", battProtection, battVd),
                  _buildNode(Icons.battery_charging_full, "BATTERY BANK", "${data['battVolt']}V System"),
                ],
              ),
            ),

            const SizedBox(height: 40),

            const Text("PERFORMANCE & IMPACT", style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.5)),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(child: _buildMetricCard(Icons.bolt, "Daily Yield", "${dailyYieldKwh.toStringAsFixed(1)} kWh", Colors.amber)),
                const SizedBox(width: 15),
                Expanded(child: _buildMetricCard(Icons.eco, "CO2 Offset", "${annualCo2OffsetKg.toStringAsFixed(0)} kg/yr", Colors.greenAccent)),
              ],
            ),

            const SizedBox(height: 40),

            const Text("BILL OF MATERIALS (EST)", style: TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.5)),
            const SizedBox(height: 15),
            Card(
              color: const Color(0xFF1E293B),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildCostRow("Total Cable Req.", "${totalDistance} meters", "\$${estCableCost.toStringAsFixed(2)}"),
                    const Divider(color: Colors.white24),
                    _buildCostRow("DC Breakers/Fuses", "2 Units", "\$${estBreakerCost.toStringAsFixed(2)}"),
                    const Divider(color: Colors.white24),
                    _buildCostRow("TOTAL ESTIMATE", "", "\$${totalBOM.toStringAsFixed(2)}", isTotal: true),
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(IconData icon, String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white12)),
      child: Column(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 5),
          Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildNode(IconData icon, String title, String subtitle) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(color: const Color(0xFF0F172A), border: Border.all(color: const Color(0xFF2DD4BF), width: 2), borderRadius: BorderRadius.circular(15)),
          child: Icon(icon, color: const Color(0xFF2DD4BF), size: 30),
        ),
        const SizedBox(width: 20),
        SizedBox(
          width: 150,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
        )
      ],
    );
  }

  Widget _buildWire(String wireDetails, int breakerDetails, double vd) {
    Color vdColor = vd < 1.5 ? Colors.green : (vd <= 3.0 ? Colors.amber : Colors.redAccent);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(width: 4, height: 60, color: const Color(0xFF38BDF8)),
          const SizedBox(width: 45),
          SizedBox(
            width: 155,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(wireDetails, style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 12, fontWeight: FontWeight.bold)),
                Text("Breaker: ${breakerDetails}A", style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    Icon(Icons.warning_rounded, color: vdColor, size: 14),
                    const SizedBox(width: 4),
                    Text("V.Drop: ${vd.toStringAsFixed(2)}%", style: TextStyle(color: vdColor, fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildCostRow(String item, String qty, String cost, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(item, style: TextStyle(fontWeight: isTotal ? FontWeight.bold : FontWeight.normal, color: isTotal ? const Color(0xFF38BDF8) : Colors.white, fontSize: isTotal ? 18 : 14))),
          Text(qty, style: const TextStyle(color: Colors.white54)),
          const SizedBox(width: 20),
          Text(cost, style: TextStyle(fontWeight: FontWeight.bold, fontSize: isTotal ? 18 : 14, color: isTotal ? const Color(0xFF38BDF8) : Colors.white)),
        ],
      ),
    );
  }
}