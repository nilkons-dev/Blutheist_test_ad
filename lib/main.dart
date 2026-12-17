import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'food_classifier.dart';
import 'nutrition.dart';

void main() => runApp(const NutriScanApp());

class NutriScanApp extends StatelessWidget {
  const NutriScanApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NutriScan AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF8CE0B0), brightness: Brightness.dark),
        scaffoldBackgroundColor: const Color(0xFF0B1010),
        useMaterial3: true,
        cardTheme: CardThemeData(color: const Color(0xFF151E1D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
      ),
      home: const ScannerPage(),
    );
  }
}

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});
  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  final _picker = ImagePicker();
  final _classifier = FoodClassifier();
  File? _image;
  List<FoodPrediction> _predictions = [];
  bool _loading = false;
  String? _error;
  double _grams = 150;

  Future<void> _choose(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 90, maxWidth: 1600);
      if (picked == null) return;
      setState(() { _image = File(picked.path); _predictions = []; _error = null; _loading = true; });
      final results = await _classifier.classify(_image!);
      if (!mounted) return;
      setState(() { _predictions = results; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _error = 'Could not analyze image: $e'; });
    }
  }

  @override
  void dispose() {
    _classifier.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final best = _predictions.isEmpty ? null : _predictions.first;
    final nutrition = best == null ? null : Nutrition.lookup(best.label);
    final factor = _grams / 100;
    return Scaffold(
      appBar: AppBar(title: const Text('NutriScan AI', style: TextStyle(fontWeight: FontWeight.w800)), centerTitle: false,
        actions: [IconButton(onPressed: () => showAboutDialog(context: context, applicationName: 'NutriScan AI', applicationVersion: '1.0.0', children: const [Text('Offline food recognition MVP. Nutrition and portion values are estimates.')]), icon: const Icon(Icons.info_outline))]),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 28), children: [
        const Text('Your food, understood.', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('Scan a meal and get an on-device food prediction.', style: TextStyle(color: Colors.white.withValues(alpha: .65))),
        const SizedBox(height: 20),
        GestureDetector(
          onTap: () => _choose(ImageSource.gallery),
          child: Container(height: 245, decoration: BoxDecoration(color: const Color(0xFF172321), borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFF29443A))),
            clipBehavior: Clip.antiAlias,
            child: _image == null
              ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.restaurant_rounded, size: 54, color: Color(0xFF8CE0B0)), SizedBox(height: 12), Text('Choose a food photo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), SizedBox(height: 5), Text('Camera or gallery', style: TextStyle(color: Colors.white60))])
              : Image.file(_image!, fit: BoxFit.cover, width: double.infinity),
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: FilledButton.icon(onPressed: _loading ? null : () => _choose(ImageSource.camera), icon: const Icon(Icons.camera_alt), label: const Text('Take photo'))),
          const SizedBox(width: 10),
          Expanded(child: OutlinedButton.icon(onPressed: _loading ? null : () => _choose(ImageSource.gallery), icon: const Icon(Icons.photo_library_outlined), label: const Text('Gallery'))),
        ]),
        if (_loading) const Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator())),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 16), child: Text(_error!, style: const TextStyle(color: Colors.redAccent))),
        if (best != null) ...[
          const SizedBox(height: 24),
          const Text('AI prediction', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_pretty(best.label), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text('Model confidence: ${(best.confidence * 100).toStringAsFixed(1)}%', style: const TextStyle(color: Color(0xFF8CE0B0))),
            const SizedBox(height: 12),
            const Text('Other predictions', style: TextStyle(fontWeight: FontWeight.w700)),
            ..._predictions.skip(1).take(4).map((p) => Padding(padding: const EdgeInsets.only(top: 7), child: Row(children: [Expanded(child: Text(_pretty(p.label))), Text('${(p.confidence * 100).toStringAsFixed(1)}%')]))),
          ]))),
          const SizedBox(height: 18),
          const Text('Portion estimate', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          Text('${_grams.round()} g', style: const TextStyle(fontSize: 18, color: Color(0xFF8CE0B0), fontWeight: FontWeight.w700)),
          Slider(value: _grams, min: 50, max: 500, divisions: 45, label: '${_grams.round()} g', onChanged: (v) => setState(() => _grams = v)),
          if (nutrition != null) ...[
            const SizedBox(height: 8),
            const Text('Estimated nutrition', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            Text('Based on ${nutrition.name} per 100 g. Actual values vary by recipe and preparation.', style: TextStyle(color: Colors.white.withValues(alpha: .58), fontSize: 12)),
            const SizedBox(height: 10),
            GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.9,
              children: [
                _metric('Calories', '${(nutrition.kcal * factor).round()} kcal', Icons.local_fire_department_outlined),
                _metric('Protein', '${(nutrition.protein * factor).toStringAsFixed(1)} g', Icons.fitness_center),
                _metric('Carbs', '${(nutrition.carbs * factor).toStringAsFixed(1)} g', Icons.grain),
                _metric('Fat', '${(nutrition.fat * factor).toStringAsFixed(1)} g', Icons.opacity),
                _metric('Fiber', '${(nutrition.fiber * factor).toStringAsFixed(1)} g', Icons.eco_outlined),
                _metric('Sugar', '${(nutrition.sugar * factor).toStringAsFixed(1)} g', Icons.spa_outlined),
              ]),
          ] else
            const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No verified local nutrition entry for this prediction yet. Add or correct the food in the nutrition database before using macro estimates.'))),
        ],
        const SizedBox(height: 20),
        Text('Offline mode • No photo uploads • No API keys', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: .45), fontSize: 12)),
      ]),
    );
  }

  Widget _metric(String title, String value, IconData icon) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [Icon(icon, color: const Color(0xFF8CE0B0)), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(title, style: const TextStyle(color: Colors.white60, fontSize: 12)), Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))]))])));
  String _pretty(String value) => value.replaceAll('_', ' ').replaceAll('-', ' ').split(' ').map((s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}').join(' ');
}
