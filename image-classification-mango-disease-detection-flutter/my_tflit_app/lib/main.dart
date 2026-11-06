import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'prediction.dart';
import 'classifier.dart';

void main() => runApp(const MyApp());
typedef PickPhoto = Future<XFile?> Function(ImageSource source);

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.classifier, this.pickPhoto});
  final LeafClassifier? classifier;
  final PickPhoto? pickPhoto;
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Mango Leaf Check',
        theme: ThemeData(
            colorScheme:
                ColorScheme.fromSeed(seedColor: const Color(0xff28633d)),
            useMaterial3: true),
        home: LeafCheckPage(
            classifier: classifier ?? TfliteLeafClassifier(),
            pickPhoto: pickPhoto),
      );
}

class LeafCheckPage extends StatefulWidget {
  const LeafCheckPage({super.key, required this.classifier, this.pickPhoto});
  final LeafClassifier classifier;
  final PickPhoto? pickPhoto;
  @override
  State<LeafCheckPage> createState() => _LeafCheckPageState();
}

class _LeafCheckPageState extends State<LeafCheckPage> {
  bool _ready = false;
  bool _busy = false;
  String? _error;
  Uint8List? _photo;
  Prediction? _prediction;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    setState(() {
      _busy = true;
      _error = null;
      _ready = false;
    });
    try {
      await widget.classifier.initialize();
      if (!mounted) return;
      setState(() => _ready = true);
      // Android can destroy the activity while the camera is open.
      if (widget.pickPhoto == null && Platform.isAndroid) {
        final recovered = await _picker.retrieveLostData();
        if (!mounted) return;
        if (recovered.exception != null) throw recovered.exception!;
        if (recovered.files?.isNotEmpty ?? false) {
          await _classify(recovered.files!.first);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = _ready
            ? 'Could not recover the photo. Please choose it again.'
            : 'The model could not load. Retry or restart the app.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choose(ImageSource source) async {
    if (!_ready || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _prediction = null;
      _photo = null;
    });
    try {
      final photo = await (widget.pickPhoto?.call(source) ??
          _picker.pickImage(source: source, requestFullMetadata: false));
      if (photo != null && mounted) await _classify(photo);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Could not process the photo. Check photo/camera permission and try a clear JPG or PNG.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _classify(XFile file) async {
    if (await file.length() > maxImageBytes) {
      throw const FormatException('Photo exceeds 20 MB');
    }
    final bytes = await file.readAsBytes();
    final prediction = await widget.classifier.predict(bytes);
    if (!mounted) return;
    setState(() {
      _photo = bytes;
      _prediction = prediction;
    });
  }

  @override
  Widget build(BuildContext context) {
    final result = _prediction;
    return Scaffold(
      appBar: AppBar(title: const Text('Mango Leaf Check')),
      body: Center(
          child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(padding: const EdgeInsets.all(24), children: [
          Text('Check a mango leaf',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          const Text(
              'Use a clear photo of one leaf in natural light. Keep the whole leaf visible.'),
          const SizedBox(height: 20),
          if (_photo != null)
            ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(_photo!, height: 260, fit: BoxFit.contain))
          else
            const SizedBox(
                height: 140, child: Icon(Icons.eco_outlined, size: 80)),
          if (_busy) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            Text(_ready ? 'Checking photo…' : 'Loading model…'),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
            if (!_ready)
              TextButton(
                  onPressed: _busy ? null : _initialize,
                  child: const Text('Retry model loading')),
          ],
          if (result != null) ...[
            const SizedBox(height: 20),
            Text(result.accepted ? result.label : 'Unable to classify reliably',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
                'Prediction confidence: ${(result.confidence * 100).toStringAsFixed(1)}%'),
            if (!result.accepted)
              const Text(
                  'Try a clearer photo. The model is uncertain about this image.'),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
              onPressed:
                  _ready && !_busy ? () => _choose(ImageSource.camera) : null,
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Take a photo')),
          const SizedBox(height: 8),
          OutlinedButton.icon(
              onPressed:
                  _ready && !_busy ? () => _choose(ImageSource.gallery) : null,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Choose from gallery')),
          const SizedBox(height: 24),
          const Text(
              'Accuracy has not been independently verified. Confidence is not accuracy. '
              'Supports Gall Midge, Healthy and Sooty Mould only. Other diseases or unrelated '
              'photos may receive an incorrect result, even with high confidence. '
              'Confirm suspected disease with an agricultural expert.'),
          const SizedBox(height: 12),
          const Text(
              'Photos are processed on your device. This app does not upload or save diagnosis history.'),
        ]),
      )),
    );
  }
}
