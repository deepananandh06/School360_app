import 'dart:io';
import 'dart:typed_data';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

/// Saves bytes from a PDF download response to a temp file and opens it
/// with whatever viewer the device has installed. Returns an error
/// message on failure, or null on success.
Future<String?> openDownloadedBytes(Uint8List bytes, String fileName) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$fileName');
  await file.writeAsBytes(bytes, flush: true);
  final result = await OpenFilex.open(file.path);
  return result.type == ResultType.done ? null : result.message;
}
