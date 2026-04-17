import 'package:flutter/material.dart';
import 'core/security_service.dart';
import 'pages/home_screen.dart';

class ChurchSmsApp extends StatelessWidget {
  const ChurchSmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Church SMS AutoReply',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B1E2D),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0B1E2D),
          elevation: 0,
        ),
      ),
      home: const AppLockGate(child: HomeScreen()),
    );
  }
}

class AppLockGate extends StatefulWidget {
  final Widget child;

  const AppLockGate({super.key, required this.child});

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  bool _loading = true;
  bool _unlocked = false;
  bool _needsPin = false;

  final TextEditingController _pinController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkLockFlow();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pinController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkLockFlow();
    }
  }

  Future<void> _checkLockFlow() async {
    setState(() {
      _loading = true;
      _unlocked = false;
      _needsPin = false;
    });

    final pinEnabled = await SecurityService.isPinEnabled();
    final fingerprintEnabled = await SecurityService.isFingerprintEnabled();

    if (fingerprintEnabled) {
      final auth = await SecurityService.authenticate(
        reason: 'Fungua Church SMS AutoReply',
        biometricOnly: false,
      );

      if (auth.success) {
        if (!mounted) return;
        setState(() {
          _unlocked = true;
          _loading = false;
        });
        return;
      }
    }

    if (pinEnabled) {
      if (!mounted) return;
      setState(() {
        _needsPin = true;
        _loading = false;
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _unlocked = true;
      _loading = false;
    });
  }

  Future<void> _submitPin() async {
    final pin = _pinController.text.trim();

    if (pin.isEmpty) return;

    final valid = await SecurityService.verifyPin(pin);

    if (!mounted) return;

    if (valid) {
      setState(() {
        _unlocked = true;
        _needsPin = false;
      });
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('PIN si sahihi')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Colors.blueAccent),
        ),
      );
    }

    if (_unlocked) {
      return widget.child;
    }

    if (_needsPin) {
      return Scaffold(
        backgroundColor: const Color(0xFF0B1E2D),
        body: Center(
          child: Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF16263A),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock, color: Colors.white, size: 50),
                const SizedBox(height: 14),
                const Text(
                  'Weka PIN kufungua app',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _pinController,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'PIN',
                    hintStyle: const TextStyle(color: Colors.white60),
                    filled: true,
                    fillColor: const Color(0xFF0B1E2D),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onSubmitted: (_) => _submitPin(),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submitPin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Unlock',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return const Scaffold(body: Center(child: Text('Something went wrong')));
  }
}
