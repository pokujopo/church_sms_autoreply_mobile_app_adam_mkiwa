import 'package:flutter/material.dart';
import '../core/security_service.dart';

class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key});

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  bool _loading = true;
  bool _pinEnabled = false;
  bool _fingerprintEnabled = false;
  String _deviceStatus = 'Checking...';

  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSecurityState();
  }

  @override
  void dispose() {
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _loadSecurityState() async {
    final pinEnabled = await SecurityService.isPinEnabled();
    final fingerprintEnabled = await SecurityService.isFingerprintEnabled();
    final availability = await SecurityService.checkAvailability();

    if (!mounted) return;
    setState(() {
      _pinEnabled = pinEnabled;
      _fingerprintEnabled = fingerprintEnabled;
      _deviceStatus = availability.message;
      _loading = false;
    });
  }

  Future<void> _savePin() async {
    final pin = _pinController.text.trim();
    final confirm = _confirmPinController.text.trim();

    if (pin.length < 4) {
      _showMessage('PIN lazima iwe angalau tarakimu 4.');
      return;
    }

    if (pin != confirm) {
      _showMessage('PIN hazifanani.');
      return;
    }

    await SecurityService.savePin(pin);
    await SecurityService.setPinEnabled(true);

    _pinController.clear();
    _confirmPinController.clear();

    await _loadSecurityState();
    _showMessage('PIN imehifadhiwa vizuri.');
  }

  Future<void> _disablePin() async {
    await SecurityService.clearPin();
    await _loadSecurityState();
    _showMessage('PIN imezimwa.');
  }

  Future<void> _toggleFingerprint(bool value) async {
    final availability = await SecurityService.checkAvailability();

    if (!availability.isSupported || !availability.hasAnyEnrollment) {
      _showMessage(availability.message);
      return;
    }

    final auth = await SecurityService.authenticate(
      reason: 'Thibitisha kuwezesha fingerprint',
      biometricOnly: false,
    );

    if (!auth.success) {
      _showMessage(auth.message);
      return;
    }

    await SecurityService.setFingerprintEnabled(value);
    await _loadSecurityState();

    _showMessage(value ? 'Fingerprint imewezeshwa.' : 'Fingerprint imezimwa.');
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  InputDecoration _input(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFF16263A),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      hintStyle: const TextStyle(color: Colors.white60),
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16263A),
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1E2D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B1E2D),
        elevation: 0,
        title: const Text('Security'),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.blueAccent),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _sectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Device Security Status',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _deviceStatus,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                _sectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'App PIN',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _pinController,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        style: const TextStyle(color: Colors.white),
                        decoration: _input('Weka PIN mpya'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _confirmPinController,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        style: const TextStyle(color: Colors.white),
                        decoration: _input('Rudia PIN'),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _savePin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                              child: const Text(
                                'Save PIN',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _pinEnabled ? _disablePin : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.redAccent,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                              child: const Text(
                                'Disable PIN',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _pinEnabled
                            ? 'PIN protection imewashwa.'
                            : 'PIN protection bado haijawashwa.',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                _sectionCard(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: Colors.blueAccent,
                    value: _fingerprintEnabled,
                    onChanged: _toggleFingerprint,
                    title: const Text(
                      'Use Fingerprint / Biometric',
                      style: TextStyle(color: Colors.white),
                    ),
                    subtitle: const Text(
                      'Tumia fingerprint au biometric kufungua app',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
