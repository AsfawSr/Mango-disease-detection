import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:my_tflit_app/main.dart';
import 'package:my_tflit_app/classifier.dart';
import 'package:my_tflit_app/prediction.dart';

class FakeClassifier implements LeafClassifier {
  Future<void> Function()? onInitialize;
  Future<Prediction> Function()? onPredict;
  @override
  Future<void> initialize() async {
    await onInitialize?.call();
  }

  @override
  Future<Prediction> predict(Uint8List image) async => onPredict == null
      ? Prediction.fromScores([0.9, 0.05, 0.05])
      : await onPredict!();
}

XFile photo() => XFile.fromData(
    Uint8List.fromList(img.encodePng(img.Image(width: 2, height: 2))),
    name: 'leaf.png');

Future<void> tapGallery(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Choose from gallery'));
  await tester.tap(find.text('Choose from gallery'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('disables capture until model initialization completes',
      (tester) async {
    final loading = Completer<void>();
    await tester.pumpWidget(MyApp(
        classifier: FakeClassifier()..onInitialize = () => loading.future,
        pickPhoto: (_) async => null));
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    loading.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull);
  });
  testWidgets('shows confidence and a disease label after a prediction',
      (tester) async {
    await tester.pumpWidget(
        MyApp(classifier: FakeClassifier(), pickPhoto: (_) async => photo()));
    await tester.pumpAndSettle();
    await tapGallery(tester);
    expect(find.text('Gall Midge'), findsOneWidget);
    expect(find.text('Prediction confidence: 90.0%'), findsOneWidget);
    expect(find.textContaining('The Accuracy is'), findsNothing);
  });
  testWidgets('shows uncertainty for low confidence', (tester) async {
    final fake = FakeClassifier()
      ..onPredict = () async => Prediction.fromScores([0.4, 0.35, 0.25]);
    await tester
        .pumpWidget(MyApp(classifier: fake, pickPhoto: (_) async => photo()));
    await tester.pumpAndSettle();
    await tapGallery(tester);
    expect(find.text('Unable to classify reliably'), findsOneWidget);
  });
  testWidgets('allows retry after initialization fails', (tester) async {
    var attempts = 0;
    final fake = FakeClassifier()
      ..onInitialize = () async {
        if (attempts++ == 0) throw StateError('load failed');
      };
    await tester
        .pumpWidget(MyApp(classifier: fake, pickPhoto: (_) async => null));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Retry model loading'));
    await tester.tap(find.text('Retry model loading'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull);
  });
  testWidgets('cancellation and inference errors leave the app usable',
      (tester) async {
    var selections = 0;
    final fake = FakeClassifier()
      ..onPredict = () async => throw StateError('inference failed');
    await tester.pumpWidget(MyApp(
        classifier: fake,
        pickPhoto: (_) async => selections++ == 0 ? null : photo()));
    await tester.pumpAndSettle();
    await tapGallery(tester);
    expect(find.textContaining('Could not process'), findsNothing);
    await tapGallery(tester);
    expect(find.textContaining('Could not process'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull);
  });
  testWidgets(
      'finishing initialization after disposal does not update the screen',
      (tester) async {
    final loading = Completer<void>();
    await tester.pumpWidget(MyApp(
        classifier: FakeClassifier()..onInitialize = () => loading.future,
        pickPhoto: (_) async => null));
    await tester.pumpWidget(const SizedBox());
    loading.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
