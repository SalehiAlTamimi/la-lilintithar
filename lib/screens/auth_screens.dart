import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/account_store.dart';
import '../data/admin_log.dart';
import '../data/auth_service.dart';
import '../data/device_cooldown.dart';
import '../routes.dart';
import '../ui/flow_scaffold.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;
  var _step = 0;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 200), _advance);
  }

  void _advance() {
    if (!mounted) return;
    if (_step >= LogoIntroScreen.taglines.length - 1) {
      final next = AuthService.canEnter
          ? AppRoutes.home
          : (AuthService.user != null ? AppRoutes.verifyEmail : AppRoutes.login);
      Navigator.pushReplacementNamed(context, next);
      return;
    }
    setState(() => _step += 1);
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LogoIntroScreen(step: _step, onAdvance: _advance);
  }
}

/// Frames 1092–1102. Each waits 200ms, then navigates to the next frame.
/// Frame 1102 navigates to the login frame.
class LogoIntroScreen extends StatelessWidget {
  const LogoIntroScreen({required this.step, this.onAdvance, super.key});

  final int step;
  final VoidCallback? onAdvance;

  static const taglines = <String>[
    'أقرب',
    'أقرب لك',
    'أقرب لك . نشاطك',
    'أقرب لك . نشاطك اختصار',
    'أقرب لك . نشاطك اختصار لك',
    'أقرب لك . نشاطك اختصار لك ولغيرك .',
    'أقرب لك . نشاطك اختصار لك ولغيرك .',
    'أقرب لك . نشاطك اختصار لك ولغيرك .',
    'أقرب لك . نشاطك اختصار لك ولغيرك .',
    'أقرب لك . نشاطك اختصار لك ولغيرك .',
    'أقرب لك . نشاطك اختصار لك ولغيرك .',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: InkWell(
        onTap: onAdvance,
        child: Center(
          child: _BrandLogo(tagline: taglines[step]),
        ),
      ),
    );
  }
}

class _BrandLogo extends StatelessWidget {
  const _BrandLogo({required this.tagline});

  final String tagline;

  @override
  Widget build(BuildContext context) {
    const mark = TextStyle(color: Colors.black, fontSize: 56, fontWeight: FontWeight.w900, height: 1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('لا', style: TextStyle(color: kFlowGreen, fontSize: 56, fontWeight: FontWeight.w900, height: 1)),
            Text('للإنتظار', style: mark),
            Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text('TM', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: 8, height: 52, child: ColoredBox(color: kFlowGreen)),
            SizedBox(width: 8),
            Text('والجديد', style: mark),
          ],
        ),
        const SizedBox(height: 16),
        Text(tagline, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const SizedBox(height: 54),
              const Text(
                'لا للإنتظار',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, height: 1.2),
              ),
              const SizedBox(height: 8),
              const Text(
                'وجديد الرياض',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.2),
              ),
              const SizedBox(height: 28),
              _GreenBar(
                label: 'دخول',
                onTap: () {
                  if (!AuthService.ready) {
                    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (route) => false);
                    return;
                  }
                  if (AuthService.canEnter) {
                    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (route) => false);
                    return;
                  }
                  Navigator.pushNamed(context, AppRoutes.signIn);
                },
              ),
              const SizedBox(height: 14),
              _GreenBar(
                label: 'إنشاء حساب',
                onTap: () => Navigator.pushNamed(context, AppRoutes.register),
              ),
              const SizedBox(height: 14),
              _GreenBar(
                label: 'انا شركة/مؤسسة',
                onTap: () => Navigator.pushNamed(context, AppRoutes.company),
              ),
              const SizedBox(height: 36),
              const Row(
                children: [
                  Expanded(child: _CityColumn(city: 'وجديد الكويت')),
                  Expanded(child: _CityColumn(city: 'وجديد جدة')),
                ],
              ),
              const Spacer(),
              const Text(
                'AZRYIR ENTERTAINMENT',
                style: TextStyle(color: Color(0xFFE53935), fontSize: 10, letterSpacing: 0.4),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _username = TextEditingController();
  final _updates = TextEditingController();
  final _store = AccountStore();
  String _lastUpdate = '';
  String? _note;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _store.session().then((account) {
      if (!mounted || account == null) return;
      _email.text = account.email;
      _username.text = account.username;
      _updates.text = account.updates == 0 ? '' : '${account.updates}';
      setState(() => _lastUpdate = account.lastUpdate);
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _username.dispose();
    _updates.dispose();
    super.dispose();
  }

  Future<void> _remember() async {
    final count = int.tryParse(_updates.text.trim()) ?? 0;
    await _store.saveProfile(
      email: _email.text,
      username: _username.text,
      updates: count,
      lastUpdate: _lastUpdate,
      verified: AuthService.user?.emailVerified ?? false,
    );
  }

  Future<void> _createAccount() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _note = 'اكتب بريدًا صحيحًا');
      return;
    }
    if (password.length < 6) {
      setState(() => _note = 'كلمة المرور 6 أحرف على الأقل');
      return;
    }
    final issue = usernameIssue(_username.text);
    if (issue != null) {
      setState(() => _note = issue);
      return;
    }
    final blocked = await DeviceCooldown.blockReason();
    if (!mounted) return;
    if (blocked != null) {
      setState(() => _note = blocked);
      return;
    }
    setState(() {
      _sending = true;
      _note = null;
      _lastUpdate = _stamp();
    });
    final error = await AuthService.signUp(email: email, password: password);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _sending = false;
        _note = error;
      });
      return;
    }
    await DeviceCooldown.record();
    await AdminLog.add(_username.text.trim(), 'إنشاء حساب');
    final taken = await _store.usernameTaken(_username.text.trim());
    if (!taken) await _remember();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.verifyEmail, (route) => false);
  }

  String _stamp() {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    return '${now.year}-$month-$day $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(28, 48, 28, 24),
          children: [
            const Text(
              'لا للإنتظار',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            const Text(
              'وجديد الرياض',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 22),
            const Text(
              'بريدي الإلكتروني:',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            _GrayInput(controller: _email, hint: 'name@email.com', keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 8),
            const Text(
              'كلمة المرور:',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            _GrayInput(controller: _password, hint: '6 أحرف على الأقل', obscure: true),
            TextButton(
              onPressed: _sending ? null : _createAccount,
              child: Text(_sending ? 'جاري الإنشاء' : 'إنشاء الحساب', style: const TextStyle(color: Colors.black, fontSize: 14)),
            ),
            _GrayInput(controller: _username, hint: 'اسمي الاول مع حرفين بعده لتميز المستخدم!'),
            const SizedBox(height: 6),
            const Text(
              'اكتب فقط اسمك الأول ثم حروف منفصلة او ارقام متصلة',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Color(0xFF666666)),
            ),
            if (_note != null) ...[
              const SizedBox(height: 6),
              Text(_note!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFF8E1515))),
            ],
            const SizedBox(height: 16),
            const Text('عدد تحديثاتي:', textAlign: TextAlign.center, style: TextStyle(fontSize: 13)),
            const SizedBox(height: 8),
            _GrayInput(
              controller: _updates,
              hint: '0',
              onChanged: (_) {
                setState(() => _lastUpdate = _stamp());
                _remember();
              },
            ),
            const SizedBox(height: 16),
            const Text('آخر تحديث:', textAlign: TextAlign.center, style: TextStyle(fontSize: 13)),
            const SizedBox(height: 8),
            _GrayField(_lastUpdate.isEmpty ? '' : _lastUpdate),
            const SizedBox(height: 28),
            _GreenBar(label: 'رجوع', onTap: () => Navigator.pop(context)),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () async {
                final who = AuthService.user?.email ?? '';
                await AdminLog.add(who, 'تسجيل الخروج');
                await AuthService.signOut();
                if (!context.mounted) return;
                Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false);
              },
              child: const Text('تسجيل الخروج', style: TextStyle(color: Colors.black, fontSize: 16)),
            ),
            const SizedBox(height: 24),
            const Text(
              'AZRYIR ENTERTAINMENT',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFFE53935), fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

class CompanyScreen extends StatelessWidget {
  const CompanyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const SizedBox(height: 72),
              const Text(
                'لا للإنتظار',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, height: 1.2),
              ),
              const SizedBox(height: 28),
              const Text(
                'وجديد الرياض',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.2),
              ),
              const SizedBox(height: 36),
              const Text(
                'البريد الإلكتروني للتواصل:',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 10),
              const Text(
                'saleh.altamimi2023@gmail.com',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Color(0xFF2E9AD6), fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 22),
              _GreenBar(
                label: 'رجوع',
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _note;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _enter() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _note = 'اكتب بريدًا صحيحًا');
      return;
    }
    if (_password.text.isEmpty) {
      setState(() => _note = 'اكتب كلمة المرور');
      return;
    }
    setState(() {
      _busy = true;
      _note = null;
    });
    final error = await AuthService.signIn(email: email, password: _password.text);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _note = error;
      });
      return;
    }
    final ban = await AccountStore().activeBanMessage();
    if (!mounted) return;
    if (ban != null) {
      await AuthService.signOut();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _note = ban;
      });
      return;
    }
    await AdminLog.add(email, 'تسجيل الدخول');
    final verified = await AuthService.reloadVerified();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      verified ? AppRoutes.home : AppRoutes.verifyEmail,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(28, 72, 28, 24),
          children: [
            const Text('دخول', textAlign: TextAlign.center, style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
            const SizedBox(height: 28),
            const Text('البريد الإلكتروني:', textAlign: TextAlign.center, style: TextStyle(fontSize: 13)),
            const SizedBox(height: 8),
            _GrayInput(controller: _email, hint: 'name@email.com', keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 16),
            const Text('كلمة المرور:', textAlign: TextAlign.center, style: TextStyle(fontSize: 13)),
            const SizedBox(height: 8),
            _GrayInput(controller: _password, hint: 'كلمة المرور', obscure: true),
            if (_note != null) ...[
              const SizedBox(height: 10),
              Text(_note!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFF8E1515))),
            ],
            const SizedBox(height: 22),
            _GreenBar(label: _busy ? '...' : 'دخول', onTap: _busy ? () {} : _enter),
            const SizedBox(height: 14),
            _GreenBar(label: 'رجوع', onTap: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }
}

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  String? _note;
  bool _busy = false;

  Future<void> _continue() async {
    setState(() {
      _busy = true;
      _note = null;
    });
    final verified = await AuthService.reloadVerified();
    if (!mounted) return;
    if (!verified) {
      setState(() {
        _busy = false;
        _note = 'لم يتم تأكيد البريد بعد. افتح الرابط في الرسالة ثم اضغط متابعة';
      });
      return;
    }
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (route) => false);
  }

  Future<void> _resend() async {
    setState(() => _busy = true);
    final error = await AuthService.resendVerification();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _note = error ?? 'أُعيد إرسال رابط التحقق';
    });
  }

  Future<void> _leave() async {
    final who = AuthService.user?.email ?? '';
    await AdminLog.add(who, 'تسجيل الخروج');
    await AuthService.signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final email = AuthService.user?.email ?? '';
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(28, 72, 28, 24),
          children: [
            const Text('تأكيد البريد', textAlign: TextAlign.center, style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
            const SizedBox(height: 18),
            Text(
              'أرسل Firebase رابط تحقق إلى $email. افتح الرابط، ثم ارجع واضغط متابعة.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, height: 1.5),
            ),
            if (_note != null) ...[
              const SizedBox(height: 12),
              Text(_note!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFF8E1515))),
            ],
            const SizedBox(height: 22),
            _GreenBar(label: _busy ? '...' : 'متابعة', onTap: _busy ? () {} : _continue),
            const SizedBox(height: 14),
            _GreenBar(label: 'إعادة إرسال الرابط', onTap: _busy ? () {} : _resend),
            const SizedBox(height: 14),
            _GreenBar(label: 'تسجيل الخروج', onTap: _leave),
          ],
        ),
      ),
    );
  }
}

class _GreenBar extends StatelessWidget {
  const _GreenBar({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kFlowGreen,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          height: 52,
          width: double.infinity,
          child: Center(
            child: Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}

class _GrayInput extends StatelessWidget {
  const _GrayInput({required this.controller, required this.hint, this.onChanged, this.obscure = false, this.keyboardType});

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final bool obscure;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      width: double.infinity,
      alignment: Alignment.center,
      color: const Color(0xFFD9D9D9),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        obscureText: obscure,
        keyboardType: keyboardType,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12),
        decoration: InputDecoration(
          border: InputBorder.none,
          isCollapsed: true,
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 11, color: Colors.black54),
        ),
      ),
    );
  }
}

class _GrayField extends StatelessWidget {
  const _GrayField(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      width: double.infinity,
      alignment: Alignment.center,
      color: const Color(0xFFD9D9D9),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 14, color: Colors.black),
      ),
    );
  }
}

class _CityColumn extends StatelessWidget {
  const _CityColumn({required this.city});

  final String city;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text('لا للإنتظار', textAlign: TextAlign.center, style: TextStyle(fontSize: 16)),
        const SizedBox(height: 12),
        Text(city, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 12),
        const Text(
          '(تحت الصيانة)',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFFE53935), fontSize: 14),
        ),
      ],
    );
  }
}
