import 'dart:js_interop';

import 'package:web/web.dart';

/// Saves [text] as a file of the user. The `download` of a link only works
/// for addresses of the same site, and the script is in another one.
bool saveFile(String name, String text) {
  final url = URL.createObjectURL(
    Blob([text.toJS].toJS, BlobPropertyBag(type: 'application/x-sh')),
  );
  HTMLAnchorElement()
    ..href = url
    ..download = name
    ..click();
  URL.revokeObjectURL(url);
  return true;
}
