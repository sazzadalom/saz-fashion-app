/// Base URL of the SAZ Fashion backend.
///
/// Android emulator: 10.0.2.2 maps to localhost on your Mac.
/// Physical phone: use your Mac's LAN address, for example http://192.168.1.20:8080.
const String apiBaseUrl = 'http://10.0.2.2:8080';

/// Maximum time to wait for one API response.
const Duration apiTimeout = Duration(seconds: 20);
