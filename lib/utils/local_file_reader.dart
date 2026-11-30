import 'dart:typed_data';
import 'local_file_reader_stub.dart'
    if (dart.library.io) 'local_file_reader_io.dart';

Future<Uint8List?> readLocalFileBytes(String uriString) =>
    readLocalFileBytesImpl(uriString);
