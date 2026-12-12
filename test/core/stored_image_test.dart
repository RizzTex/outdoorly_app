import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:outdoorly_app/core/services/file_storage_service.dart';
import 'package:outdoorly_app/core/widgets/stored_image.dart';

void main() {
  // Valid 1x1 transparent PNG bytes.
  const String samplePngBase64 =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';
  const String sampleDataUri = 'data:image/png;base64,$samplePngBase64';

  group('FileStorageService cross-device image encoding', () {
    test('encodeForDatabase converts local file to base64 data URI', () async {
      final Directory dir = await Directory.systemTemp.createTemp('out_img_');
      addTearDown(() => dir.delete(recursive: true));

      final File file = File('${dir.path}/sample.png');
      await file.writeAsBytes(base64Decode(samplePngBase64));

      final String? encoded =
          await FileStorageService.instance.encodeForDatabase(file.path);

      expect(encoded, sampleDataUri);
      expect(FileStorageService.instance.hasImage(encoded), isTrue);
      expect(
        FileStorageService.instance.decodeDataUri(encoded),
        base64Decode(samplePngBase64),
      );
    });

    test('encodeForDatabase throws FormatException when exceeding maxBytes',
        () async {
      final Directory dir = await Directory.systemTemp.createTemp('out_big_');
      addTearDown(() => dir.delete(recursive: true));

      final File file = File('${dir.path}/big.jpg');
      await file.writeAsBytes(List<int>.filled(1024, 7));

      expect(
        () => FileStorageService.instance.encodeForDatabase(
          file.path,
          maxBytes: 512,
        ),
        throwsFormatException,
      );
    });
  });

  group('StoredImage', () {
    testWidgets('renders Image.memory for base64 data URI and fallback otherwise',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                StoredImage(
                  source: sampleDataUri,
                  width: 40,
                  height: 40,
                  fallback: Icon(Icons.broken_image),
                ),
                StoredImage(
                  source: '/nonexistent/device/only/path.jpg',
                  width: 40,
                  height: 40,
                  fallback: Icon(Icons.landscape),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(Image), findsOneWidget);
      expect(find.byIcon(Icons.landscape), findsOneWidget);
    });
  });
}
