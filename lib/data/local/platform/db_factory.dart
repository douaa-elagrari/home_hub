// Picks the SQLite implementation for the current platform at compile time:
// native/FFI on phones and desktops, WebAssembly + IndexedDB in browsers.
export 'db_factory_io.dart' if (dart.library.js_interop) 'db_factory_web.dart';
