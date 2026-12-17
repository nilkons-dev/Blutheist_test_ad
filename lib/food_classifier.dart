import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class FoodPrediction {
  final String label;
  final double confidence;
  const FoodPrediction(this.label, this.confidence);
}

class FoodClassifier {
  Interpreter? _interpreter;
  List<String> _labels = [];

  Future<void> _load() async {
    if (_interpreter != null) return;
    _interpreter = await Interpreter.fromAsset('assets/ml/food_model.tflite');
    final raw = await rootBundle.loadString('assets/ml/labels.txt');
    _labels = raw.split(RegExp(r'\r?\n')).where((e) => e.trim().isNotEmpty).toList();
    final input = _interpreter!.getInputTensor(0);
    final shape = input.shape;
    if (shape.length != 4 || shape[1] != 224 || shape[2] != 224 || shape[3] != 3) {
      throw StateError('Unexpected model input shape: $shape. Expected [1,224,224,3].');
    }
  }

  Future<List<FoodPrediction>> classify(File file) async {
    await _load();
    final decoded = img.decodeImage(await file.readAsBytes());
    if (decoded == null) throw StateError('Image could not be decoded.');
    final resized = img.copyResize(decoded, width: 224, height: 224);
    final tensor = _interpreter!.getInputTensor(0);
    final input = _makeInput(resized, tensor.type.toString());
    final outputTensor = _interpreter!.getOutputTensor(0);
    final outputShape = outputTensor.shape;
    final count = outputShape.reduce((a, b) => a * b);
    final output = _makeOutput(outputTensor.type.toString(), count);
    _interpreter!.run(input, output);
    final rawScores = _flatten(output).map((e) => e.toDouble()).toList();
    if (rawScores.isEmpty) throw StateError('Model returned no predictions.');
    // The upstream quantized classifier emits byte scores. Normalize them for
    // display; this is a relative score, not a calibrated probability.
    final total = rawScores.fold<double>(0, (a, b) => a + (b > 0 ? b : 0));
    final scores = total > 0
        ? rawScores.map((v) => (v > 0 ? v : 0) / total).toList()
        : rawScores;
    final ranked = List<int>.generate(scores.length, (i) => i)
      ..sort((a, b) => scores[b].compareTo(scores[a]));
    return ranked.take(5).where((i) => i < _labels.length).map((i) {
      return FoodPrediction(_labels[i].trim(), scores[i].clamp(0.0, 1.0));
    }).toList();
  }


  Object _makeInput(img.Image image, String type) {
    final bytes = Uint8List(224 * 224 * 3);
    var k = 0;
    for (var y = 0; y < 224; y++) {
      for (var x = 0; x < 224; x++) {
        final pixel = image.getPixel(x, y);
        bytes[k++] = pixel.r.toInt();
        bytes[k++] = pixel.g.toInt();
        bytes[k++] = pixel.b.toInt();
      }
    }
    final normalizedType = type.toLowerCase();
    if (normalizedType.contains('uint8') || normalizedType.contains('int8')) {
      final rows = <List<List<int>>>[];
      var i = 0;
      for (var y = 0; y < 224; y++) {
        final row = <List<int>>[];
        for (var x = 0; x < 224; x++) {
          row.add([bytes[i++], bytes[i++], bytes[i++]]);
        }
        rows.add(row);
      }
      return [rows];
    }
    if (normalizedType.contains('float32')) {
      final rows = <List<List<double>>>[];
      var i = 0;
      for (var y = 0; y < 224; y++) {
        final row = <List<double>>[];
        for (var x = 0; x < 224; x++) {
          row.add([bytes[i++] / 255.0, bytes[i++] / 255.0, bytes[i++] / 255.0]);
        }
        rows.add(row);
      }
      return [rows];
    }
    throw StateError('Unsupported input tensor type: $type');
  }

  Object _makeOutput(String type, int count) {
    final normalizedType = type.toLowerCase();
    if (normalizedType.contains('uint8') || normalizedType.contains('int8') ||
        normalizedType.contains('int32') || normalizedType.contains('int64')) {
      return [List<int>.filled(count, 0)];
    }
    if (normalizedType.contains('float32')) return [List<double>.filled(count, 0)];
    throw StateError('Unsupported output tensor type: $type');
  }

  List<num> _flatten(Object value) {
    final result = <num>[];
    void visit(dynamic item) {
      if (item is num) {
        result.add(item);
      } else if (item is Iterable) {
        for (final child in item) {
          visit(child);
        }
      }
    }
    visit(value);
    return result;
  }

  void close() { _interpreter?.close(); _interpreter = null; }
}

extension _Reshape on Uint8List {
  List<List<List<List<int>>>> reshape(List<int> s) {
    final out = <List<List<List<int>>>>[];
    var i = 0;
    for (var b = 0; b < s[0]; b++) {
      final rows = <List<List<int>>>[];
      for (var y = 0; y < s[1]; y++) {
        final cols = <List<int>>[];
        for (var x = 0; x < s[2]; x++) {
          cols.add([this[i++], this[i++], this[i++]]);
        }
        rows.add(cols);
      }
      out.add(rows);
    }
    return out;
  }
}
extension _FloatReshape on Float32List {
  List<List<List<List<double>>>> reshape(List<int> s) {
    final out = <List<List<List<double>>>>[];
    var i = 0;
    for (var b = 0; b < s[0]; b++) {
      final rows = <List<List<double>>>[];
      for (var y = 0; y < s[1]; y++) {
        final cols = <List<double>>[];
        for (var x = 0; x < s[2]; x++) { cols.add([this[i++], this[i++], this[i++]]); }
        rows.add(cols);
      }
      out.add(rows);
    }
    return out;
  }
}
extension _OutputReshape on Uint8List {
  List<List<int>> reshape(List<int> s) => [List<int>.from(take(s.last))];
}
extension _Int8Reshape on Int8List {
  List<List<int>> reshape(List<int> s) => [List<int>.from(take(s.last))];
}
extension _FloatOutputReshape on Float32List {
  List<List<double>> reshape(List<int> s) => [List<double>.from(take(s.last))];
}
