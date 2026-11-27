import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

bool isNetworkImageOrGif(String? str) {
  if (str == null || !str.startsWith('http')) return false;
  final lower = str.toLowerCase();
  return lower.contains('.gif') ||
      lower.contains('giphy.com') ||
      lower.contains('tenor.com') ||
      lower.contains('cloudinary.com') ||
      lower.contains('.png') ||
      lower.contains('.jpg') ||
      lower.contains('.jpeg') ||
      lower.contains('.webp');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Gboard GIF & Rich Content Support Validation', () {
    test('Image and GIF URL recognition for Gboard & Cloudinary & Tenor & Giphy', () {
      // Tenor URLs (Gboard default)
      expect(isNetworkImageOrGif('https://media.tenor.com/abc123/tenor.gif'), isTrue);
      expect(isNetworkImageOrGif('https://c.tenor.com/xyz789/tenor.gif'), isTrue);
      expect(isNetworkImageOrGif('https://tenor.com/view/funny-cat-gif-12345'), isTrue);

      // Giphy URLs
      expect(isNetworkImageOrGif('https://media.giphy.com/media/xyz/giphy.gif'), isTrue);

      // Cloudinary URLs
      expect(isNetworkImageOrGif('https://res.cloudinary.com/drtlqqzzk/image/upload/v123456/gboard_123.gif'), isTrue);
      expect(isNetworkImageOrGif('https://res.cloudinary.com/drtlqqzzk/image/upload/v123456/gboard_123.webp'), isTrue);

      // Standard web image URLs
      expect(isNetworkImageOrGif('https://example.com/animation.gif'), isTrue);
      expect(isNetworkImageOrGif('https://example.com/sticker.png'), isTrue);
      expect(isNetworkImageOrGif('https://example.com/photo.jpg'), isTrue);

      // Negative cases (plain messages, local assets)
      expect(isNetworkImageOrGif('Hello how are you?'), isFalse);
      expect(isNetworkImageOrGif('assets/sounds/laugh.mp3'), isFalse);
      expect(isNetworkImageOrGif(null), isFalse);
    });

    testWidgets('TextField configured with ContentInsertionConfiguration accepts image/gif for Gboard', (tester) async {
      KeyboardInsertedContent? receivedContent;

      final controller = TextEditingController();
      final widget = MaterialApp(
        home: Scaffold(
          body: TextField(
            controller: controller,
            contentInsertionConfiguration: ContentInsertionConfiguration(
              allowedMimeTypes: const <String>[
                'image/gif',
                'image/png',
                'image/jpeg',
                'image/webp',
              ],
              onContentInserted: (content) {
                receivedContent = content;
              },
            ),
          ),
        ),
      );

      await tester.pumpWidget(widget);
      await tester.pumpAndSettle();

      final textFieldFinder = find.byType(TextField);
      expect(textFieldFinder, findsOneWidget);

      final textField = tester.widget<TextField>(textFieldFinder);
      expect(textField.contentInsertionConfiguration, isNotNull);
      expect(
        textField.contentInsertionConfiguration!.allowedMimeTypes,
        contains('image/gif'),
      );
      expect(
        textField.contentInsertionConfiguration!.allowedMimeTypes,
        contains('image/png'),
      );

      // Simulate Gboard inserting a GIF
      const inserted = KeyboardInsertedContent(
        mimeType: 'image/gif',
        uri: 'content://com.google.android.inputmethod.latin.provider/input/gif1.gif',
        data: null,
      );

      textField.contentInsertionConfiguration!.onContentInserted(inserted);
      expect(receivedContent, isNotNull);
      expect(receivedContent!.mimeType, equals('image/gif'));
      expect(receivedContent!.uri, contains('input/gif1.gif'));
    });
  });
}
