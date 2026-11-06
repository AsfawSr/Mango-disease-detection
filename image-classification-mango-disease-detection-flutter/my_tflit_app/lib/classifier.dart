import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'prediction.dart';
import 'preprocessing.dart';
export 'preprocessing.dart' show maxImageBytes;

const modelAsset = 'assets/model_unquant.tflite';
const modelSha256 =
    '99d5028cdae5bf3281e560397b04007cb33801e7feca1f9e551a4fc527c89ece';
const pipelineId = 'rgb-exif-bilinear-mean0-std255-v1';

abstract class LeafClassifier {
  Future<void> initialize();
  Future<Prediction> predict(Uint8List image);
}

class TfliteLeafClassifier implements LeafClassifier {
  Uint8List? _model;
  bool _running = false;
  List<int>? inputShape;
  @override
  Future<void> initialize() async {
    if (_model != null) return;
    final data = await rootBundle.load(modelAsset);
    final bytes =
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    if (sha256.convert(bytes).toString() != modelSha256) {
      throw const FormatException(
          'Model checksum differs from the recorded model');
    }
    final labels = (await rootBundle.loadString('assets/labels.txt'))
        .split(RegExp(r'\r?\n'))
        .where((s) => s.trim().isNotEmpty)
        .map((s) => s.trim())
        .toList();
    if (!listEquals(labels, leafLabels)) {
      throw const FormatException(
          'Class label order does not match the application');
    }
    inputShape = await compute(_inspect, bytes);
    _model = bytes;
  }

  @override
  Future<Prediction> predict(Uint8List image) async {
    if (_model == null) throw StateError('Model has not loaded');
    if (_running) throw StateError('Another prediction is running');
    if (image.isEmpty || image.length > maxImageBytes) {
      throw const FormatException('Empty image or image exceeds 20 MB');
    }
    _running = true;
    try {
      return Prediction.fromScores(await compute(_infer, (_model!, image)));
    } finally {
      _running = false;
    }
  }
}

void _checkTensors(Interpreter interpreter) {
  final inputs = interpreter.getInputTensors();
  final outputs = interpreter.getOutputTensors();
  if (inputs.length != 1 || outputs.length != 1) {
    throw const FormatException('Expected a single input and output');
  }
  final shape = inputs.single.shape;
  if (inputs.single.type != TensorType.float32 ||
      shape.length != 4 ||
      shape[0] != 1 ||
      shape[3] != 3 ||
      shape[1] <= 0 ||
      shape[2] <= 0 ||
      shape[1] > 1024 ||
      shape[2] > 1024 ||
      outputs.single.type != TensorType.float32 ||
      !listEquals(outputs.single.shape, [1, leafLabels.length])) {
    throw const FormatException('Unsupported model tensor contract');
  }
}

List<int> _inspect(Uint8List bytes) {
  final interpreter = Interpreter.fromBuffer(bytes);
  try {
    _checkTensors(interpreter);
    return interpreter.getInputTensor(0).shape;
  } finally {
    interpreter.close();
  }
}

List<double> _infer((Uint8List, Uint8List) request) {
  // Each worker owns and closes its interpreter; failures return to the caller.
  final interpreter = Interpreter.fromBuffer(request.$1);
  try {
    _checkTensors(interpreter);
    final shape = interpreter.getInputTensor(0).shape;
    final input = prepareImage(request.$2, width: shape[2], height: shape[1]);
    final output = [List<double>.filled(leafLabels.length, 0)];
    interpreter.run([input], output);
    return output.single;
  } finally {
    interpreter.close();
  }
}
