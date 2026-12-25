import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/config.dart';
import 'google_web_stub.dart' if (dart.library.js_interop) 'google_web.dart';

/// `initialize` hanya boleh dipanggil sekali selama aplikasi hidup.
Future<void>? _ready;

Future<void> _initialize() => _ready ??= GoogleSignIn.instance.initialize(
  clientId: kIsWeb ? googleClientId : null,
  serverClientId: kIsWeb ? null : googleClientId,
);

/// Bisa diganti di tes, karena login Google asli butuh perangkat.
final googleButtonProvider = Provider<Widget Function(ValueChanged<String>)>(
  (ref) =>
      (onIdToken) => GoogleLoginButton(onIdToken: onIdToken),
);

/// Tombol "Masuk dengan Google". Di web tombolnya digambar oleh Google.
class GoogleLoginButton extends StatefulWidget {
  const GoogleLoginButton({super.key, required this.onIdToken});

  final ValueChanged<String> onIdToken;

  @override
  State<GoogleLoginButton> createState() => _GoogleLoginButtonState();
}

class _GoogleLoginButtonState extends State<GoogleLoginButton> {
  StreamSubscription<GoogleSignInAuthenticationEvent>? _events;
  bool _initialized = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      await _initialize();
      if (!mounted) return;
      _events = GoogleSignIn.instance.authenticationEvents.listen((event) {
        if (event is! GoogleSignInAuthenticationEventSignIn) return;
        final token = event.user.authentication.idToken;
        if (token != null) widget.onIdToken(token);
      }, onError: (Object _) => _fail());
      setState(() => _initialized = true);
    } catch (_) {
      _fail('Login Google tidak tersedia di perangkat ini.');
    }
  }

  void _fail([String message = 'Login Google gagal. Coba lagi.']) {
    if (mounted) setState(() => _error = message);
  }

  Future<void> _authenticate() async {
    setState(() => _error = null);
    try {
      await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignInExceptionCode.canceled) _fail();
    }
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (kIsWeb && _initialized)
        Center(child: googleWebButton())
      else
        OutlinedButton.icon(
          onPressed: _initialized ? _authenticate : null,
          icon: const Icon(Icons.account_circle),
          label: const Text('Masuk dengan Google'),
        ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: redup, fontSize: 12),
          ),
        ),
    ],
  );
}
