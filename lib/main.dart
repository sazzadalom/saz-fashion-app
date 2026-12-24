import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';

import 'api/api_client.dart';
import 'api/api_services.dart';
import 'screens/auth_screen.dart';
import 'screens/main_shell.dart';
import 'state/session.dart';

void main() {
  final api = ApiClient();
  final services = Services(api);
  final session = Session(
    api: api,
    auth: services.auth,
    storage: const FlutterSecureStorage(),
  );

  // A 401 from the server means the token expired or was revoked, so sign the user out.
  api.onUnauthorized = () => session.logout();
  session.restore();

  runApp(
    MultiProvider(
      providers: [
        Provider<Services>.value(value: services),
        ChangeNotifierProvider<Session>.value(value: session),
      ],
      child: const SazFashionApp(),
    ),
  );
}

class SazFashionApp extends StatelessWidget {
  const SazFashionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SAZ Fashion',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1F3A5F),
        useMaterial3: true,
      ),
      home: Consumer<Session>(
        builder: (context, session, _) {
          if (!session.isRestored) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          return session.isLoggedIn ? const MainShell() : const AuthScreen();
        },
      ),
    );
  }
}
