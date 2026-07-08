import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../providers/app_provider.dart';

<<<<<<< HEAD

=======
>>>>>>> 9128773348796dbe532b620ddf1d498ea7529198
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
<<<<<<< HEAD
  int _step = 0; // 0 = phone entry, 1 = OTP entry
  String _generatedOtp = '';
=======
  String _countryCode = '+91';
  bool _otpSent = false;
  bool _isLoading = false;
  String? _verificationId;
>>>>>>> 9128773348796dbe532b620ddf1d498ea7529198

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

<<<<<<< HEAD
=======
  Future<void> _sendOtp() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.isEmpty) {
      _snack('Please enter your phone number');
      return;
    }
    if (!RegExp(r'^\d+$').hasMatch(phone) ||
        (_countryCode == '+91' && phone.length != 10)) {
      _snack('Enter the correct number');
      return;
    }
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: '$_countryCode$phone',
        verificationCompleted: (PhoneAuthCredential credential) async {
          await _signInWithCredential(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;
          setState(() => _isLoading = false);
          _snack(e.code == 'invalid-phone-number'
              ? 'Invalid phone number format'
              : 'Failed to send OTP. Please try again.');
        },
        codeSent: (String verificationId, int? resendToken) async {
          if (!mounted) return;
          setState(() {
            _verificationId = verificationId;
            _isLoading = false;
          });
          await showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: AppAdaptive.cardBg(context),
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.primary, size: 28),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'An OTP has been sent to the phone number you entered',
                      style: TextStyle(color: AppAdaptive.isDark(context) ? Colors.white : Colors.black87),
                    ),
                  ),
                ],
              ),
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
          if (!mounted) return;
          setState(() => _otpSent = true);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          if (!mounted) return;
          setState(() => _verificationId = verificationId);
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _snack('Failed to send OTP. Please try again.');
    }
  }

  Future<void> _verifyOtp() async {
    final otp = _otpCtrl.text.trim();
    if (otp.isEmpty) {
      _snack('Please enter the OTP');
      return;
    }
    if (otp.length != 6) {
      _snack('OTP must be 6 digits');
      return;
    }
    if (_verificationId == null) {
      _snack('Please send OTP first');
      return;
    }
    setState(() => _isLoading = true);
    final credential = PhoneAuthProvider.credential(
      verificationId: _verificationId!,
      smsCode: otp,
    );
    await _signInWithCredential(credential);
  }

  Future<void> _signInWithCredential(PhoneAuthCredential credential) async {
    try {
      await FirebaseAuth.instance.signInWithCredential(credential);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);
      if (!mounted) return;
      await Provider.of<AppProvider>(context, listen: false)
          .loginWithCredentials('$_countryCode${_phoneCtrl.text.trim()}');
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/home');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _snack(e.code == 'invalid-verification-code'
          ? 'Invalid OTP. Please try again.'
          : 'Sign in failed. Please try again.');
    }
  }

>>>>>>> 9128773348796dbe532b620ddf1d498ea7529198
  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

<<<<<<< HEAD
  void _handleSendOtp() {
    final phone = _phoneCtrl.text.trim();
    if (phone.isEmpty || phone.length != 10) {
      _snack('Please enter a valid 10-digit phone number');
      return;
    }
    setState(() {
      _generatedOtp = '123456';
      _step = 1;
      _otpCtrl.clear();
    });
  }

  Future<void> _handleVerifyOtp() async {
    if (_otpCtrl.text.trim() != _generatedOtp) {
      _snack('Incorrect OTP. Please try again.');
      return;
    }
    final phone = _phoneCtrl.text.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    if (!mounted) return;
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final isNew = appProvider.userName == 'Guest User';
    await appProvider.updateProfile(
      name: isNew ? 'User' : appProvider.userName,
      email: appProvider.userEmail,
      handle: isNew ? '@user' : appProvider.userHandle,
      phone: phone,
      address: appProvider.userAddress,
    );
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/home');
=======
  void _showCountryCodePicker() {
    const codes = [
      ('+91', 'India'),
      ('+1', 'USA / Canada'),
      ('+44', 'UK'),
      ('+61', 'Australia'),
      ('+971', 'UAE'),
      ('+65', 'Singapore'),
      ('+60', 'Malaysia'),
      ('+49', 'Germany'),
      ('+33', 'France'),
      ('+81', 'Japan'),
    ];
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppAdaptive.cardBg(context),
        title: Text(
          'Select Country Code',
          style: TextStyle(
            color: AppAdaptive.isDark(context) ? Colors.white : Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: codes.map((entry) {
              final code = entry.$1;
              final name = entry.$2;
              return ListTile(
                leading: Text(code, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                title: Text(name, style: TextStyle(color: AppAdaptive.isDark(context) ? Colors.white : Colors.black87)),
                trailing: _countryCode == code ? const Icon(Icons.check, color: AppColors.primary) : null,
                onTap: () {
                  setState(() => _countryCode = code);
                  Navigator.pop(ctx);
                },
              );
            }).toList(),
          ),
        ),
      ),
    );
>>>>>>> 9128773348796dbe532b620ddf1d498ea7529198
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                Stack(
                  children: [
                    Container(
                      height: 180,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.primary.withAlpha(51), Colors.transparent],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      child: CustomPaint(painter: _PitchPainter()),
                    ),
                    Positioned(
                      top: 0,
                      left: 0,
                      child: Row(
                        children: [
                          Container(width: 10, height: 10, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                          const SizedBox(width: 8),
                          Text('TURFZONE', style: Theme.of(context).textTheme.titleMedium?.copyWith(letterSpacing: 2.0, fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('WELCOME BACK', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                Text('SIGN IN', style: Theme.of(context).textTheme.displayMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                const SizedBox(height: 40),
<<<<<<< HEAD
                if (_step == 0) ...[
                  Text('PHONE NUMBER', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppAdaptive.textSecondary(context))),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      hintText: 'Enter 10-digit mobile number',
                      prefixIcon: Icon(Icons.phone_outlined),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _handleSendOtp,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [Text('Send OTP'), SizedBox(width: 8), Icon(Icons.send_outlined, size: 18)],
                      ),
                    ),
=======
                Text('PHONE NUMBER', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppAdaptive.textSecondary(context))),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: _showCountryCodePicker,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppAdaptive.outlinedBorder(context)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_countryCode, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            const Icon(Icons.arrow_drop_down, size: 20),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        maxLength: _countryCode == '+91' ? 10 : 15,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                          hintText: 'Enter phone number',
                          counterText: '',
                        ),
                      ),
                    ),
                  ],
                ),
                if (_otpSent) ...[
                  const SizedBox(height: 24),
                  Text('OTP', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppAdaptive.textSecondary(context))),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _otpCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      hintText: '••••••',
                      counterText: '',
                      hintStyle: TextStyle(color: AppAdaptive.textHint(context), letterSpacing: 4),
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : (_otpSent ? _verifyOtp : _sendOtp),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(_otpSent ? 'Verify & Sign In' : 'Send OTP'),
                              const SizedBox(width: 8),
                              const Icon(Icons.arrow_forward, size: 18),
                            ],
                          ),
>>>>>>> 9128773348796dbe532b620ddf1d498ea7529198
                  ),
                ] else ...[
                  Text('ENTER OTP', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppAdaptive.textSecondary(context))),
                  const SizedBox(height: 4),
                  Text('Sent to +91 ${_phoneCtrl.text.trim()}', style: TextStyle(fontSize: 12, color: AppAdaptive.textHint(context))),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _otpCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      hintText: '6-digit OTP',
                      prefixIcon: Icon(Icons.lock_outline),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _handleVerifyOtp,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [Text('Verify & Sign In'), SizedBox(width: 8), Icon(Icons.arrow_forward, size: 18)],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() {
                        _step = 0;
                        _otpCtrl.clear();
                      }),
                      child: Text('Change number or resend OTP', style: TextStyle(color: AppAdaptive.textHint(context), fontSize: 12)),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary.withAlpha(25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(Rect.fromLTWH(20, 40, size.width - 40, size.height - 40), paint);
    canvas.drawLine(Offset(size.width / 2, 40), Offset(size.width / 2, size.height), paint);
    canvas.drawCircle(Offset(size.width / 2, (size.height + 40) / 2), 30, paint);
    canvas.drawRect(Rect.fromLTWH(20, (size.height + 40) / 2 - 40, 30, 80), paint);
    canvas.drawRect(Rect.fromLTWH(size.width - 50, (size.height + 40) / 2 - 40, 30, 80), paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
