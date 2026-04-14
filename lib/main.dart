import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/wizard_screen.dart';
import 'screens/sld_report_screen.dart';
import 'core/solar_engine.dart';

void main() => runApp(const ProSizerApp());

class ProSizerApp extends StatelessWidget {
  const ProSizerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Solar Pro Max',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF2DD4BF),
          secondary: Color(0xFF38BDF8),
          surface: Color(0xFF1E293B),
        ),
        textTheme: GoogleFonts.rajdhaniTextTheme(ThemeData.dark().textTheme),
        useMaterial3: true,
      ),
      home: const DashboardScreen(),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Map<String, dynamic>> _projects = [];

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  Future<void> _loadProjects() async {
    final history = await SolarEngine.getHistory();
    setState(() {
      _projects = history;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("DASHBOARD", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: _projects.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_open, size: 80, color: Colors.white24),
            const SizedBox(height: 20),
            const Text("No Projects Found", style: TextStyle(color: Colors.white54, fontSize: 18)),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _projects.length,
        itemBuilder: (context, index) {
          final proj = _projects[index];
          return Card(
            color: Theme.of(context).colorScheme.surface,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: const BorderSide(color: Colors.white12)),
            child: ListTile(
              leading: const Icon(Icons.solar_power, color: Color(0xFF2DD4BF)),
              title: Text(proj['project_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text("Standard: ${proj['standard'] ?? 'IEC'} | ${proj['power']}W | PSH: ${(proj['psh'] ?? 5.5).toStringAsFixed(2)}"),
              trailing: const Icon(Icons.chevron_right, color: Colors.white54),
              onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => SLDReportScreen(data: proj, isViewOnly: true))
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const WizardScreen()));
          _loadProjects();
        },
        backgroundColor: const Color(0xFF2DD4BF),
        foregroundColor: const Color(0xFF0F172A),
        icon: const Icon(Icons.add),
        label: const Text("NEW PROJECT", style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}