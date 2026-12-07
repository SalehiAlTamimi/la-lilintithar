import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/account_store.dart';
import '../data/admin_log.dart';
import '../data/auth_service.dart';
import '../data/device_cooldown.dart';
import '../data/widget_nav.dart';
import '../routes.dart';
import '../ui/flow_scaffold.dart';
import '../ui/glitch_text.dart';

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
      WidgetNav.finishSplash(context, next);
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
        ClipRect(
          child: Align(
            alignment: Alignment.center,
            heightFactor: 0.38,
            child: Image.asset('assets/icon/app_icon.png', width: 280, fit: BoxFit.fitWidth),
          ),
        ),
        const SizedBox(height: 8),
        const Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            GlitchText('لا', style: TextStyle(color: kFlowGreen, fontSize: 56, fontWeight: FontWeight.w900, height: 1)),
            GlitchText('للإنتظار', style: mark),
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
        child: Stack(
          children: [
            Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const SizedBox(height: 54),
              const GlitchText(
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
              Align(
                alignment: Alignment.centerRight,
                child: Transform.translate(
                  offset: const Offset(18, 0),
                  child: const _SaudiCities(),
                ),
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
            const Positioned.fill(child: IgnorePointer(child: _HungClock())),
          ],
        ),
      ),
    );
  }
}

/// Broken gold clock. Falls once from the ر and stays on its rope.
class _HungClock extends StatefulWidget {
  const _HungClock();

  @override
  State<_HungClock> createState() => _HungClockState();
}

class _HungClockState extends State<_HungClock> with SingleTickerProviderStateMixin {
  late final AnimationController _fall;

  @override
  void initState() {
    super.initState();
    _fall = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();
  }

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _fall,
      builder: (context, _) => CustomPaint(
        painter: _HungClockPainter(_fall.value),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _HungClockPainter extends CustomPainter {
  _HungClockPainter(this.t);

  final double t;

  static const _gold = Color(0xFFD4A84B);
  static const _goldDeep = Color(0xFF8C6416);
  static const _face = Color(0xFFF6E7C1);
  static const _title = TextStyle(fontSize: 32, fontWeight: FontWeight.w700, height: 1.2);

  @override
  void paint(Canvas canvas, Size size) {
    const words = 'لا للإنتظار';
    final title = TextPainter(text: const TextSpan(text: words, style: _title), textDirection: TextDirection.rtl, maxLines: 1)
      ..layout(maxWidth: size.width - 56);
    final left = 28 + ((size.width - 56) - title.width) / 2;
    final anchor = Offset(left + 8, 54 + title.height * 0.78);
    final drop = Curves.easeOutBack.transform(t.clamp(0, 1));
    final center = Offset(anchor.dx + 10, anchor.dy + 16 + (size.height * 0.50 - (anchor.dy + 16)) * drop);
    final lean = -0.22 * t.clamp(0, 1);
    final tie = center + Offset(math.sin(lean) * 28, -math.cos(lean) * 28);

    final rope = Path()
      ..moveTo(anchor.dx, anchor.dy)
      ..quadraticBezierTo((anchor.dx + tie.dx) / 2 - 6, (anchor.dy + tie.dy) / 2, tie.dx, tie.dy);
    canvas.drawPath(rope, Paint()..color = _gold..style = PaintingStyle.stroke..strokeWidth = 1.2..strokeCap = StrokeCap.round);
    canvas.drawCircle(anchor, 2.2, Paint()..color = _goldDeep);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(lean);
    final skew = Matrix4.identity()..setEntry(0, 1, 0.12);
    canvas.transform(skew.storage);
    _drawClock(canvas);
    canvas.restore();
  }

  void _drawClock(Canvas canvas) {
    const r = 22.0;
    canvas.drawCircle(const Offset(0, -26), 3.2, Paint()..color = _gold);
    canvas.drawLine(const Offset(0, -23), const Offset(0, -r), Paint()..color = _gold..strokeWidth = 1.4);
    canvas.drawCircle(Offset.zero, r, Paint()..color = _gold);
    canvas.drawCircle(Offset.zero, r - 3, Paint()..color = _face);
    canvas.saveLayer(const Rect.fromLTWH(-r, -r, r * 2, r * 2), Paint());
    canvas.drawCircle(Offset.zero, r - 3.5, Paint()..color = _face);
    final hole = Path()
      ..moveTo(-2, -1)
      ..lineTo(7, -6)
      ..lineTo(4, 2)
      ..lineTo(9, 8)
      ..lineTo(1, 5)
      ..lineTo(-6, 9)
      ..lineTo(-4, 1)
      ..close();
    canvas.drawPath(hole, Paint()..blendMode = BlendMode.clear);
    canvas.restore();
    final crack = Paint()..color = const Color(0xFF5C4630)..strokeWidth = 0.8;
    canvas.drawLine(const Offset(-1, 0), const Offset(11, -9), crack);
    canvas.drawLine(const Offset(1, 1), const Offset(-12, 7), crack);
    canvas.drawLine(const Offset(0, -1), const Offset(6, 12), crack);
    canvas.drawLine(const Offset(2, 0), const Offset(-8, -11), crack);
    const marks = ['١٢', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩', '١٠', '١١'];
    for (var i = 0; i < 12; i++) {
      final a = -math.pi / 2 + i * math.pi / 6;
      final p = TextPainter(text: TextSpan(text: marks[i], style: const TextStyle(color: Color(0xFF3A2A12), fontSize: 7, fontWeight: FontWeight.w700)), textDirection: TextDirection.rtl)
        ..layout();
      final at = Offset(math.cos(a) * 14 - p.width / 2, math.sin(a) * 14 - p.height / 2);
      p.paint(canvas, at);
    }
    final hand = Paint()..color = _goldDeep..strokeWidth = 1.3..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(1, 2), const Offset(-6, -9), hand);
    canvas.drawLine(const Offset(0, 1), const Offset(8, 4), hand);
  }

  @override
  bool shouldRepaint(_HungClockPainter oldDelegate) => oldDelegate.t != t;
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
  final _store = AccountStore();
  String? _note;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _store.session().then((account) {
      if (!mounted || account == null) return;
      _email.text = account.email;
      _username.text = account.username;
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _remember() async {
    await _store.saveProfile(
      email: _email.text,
      username: _username.text,
      updates: 0,
      lastUpdate: '',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(28, 48, 28, 24),
          children: [
            const GlitchText(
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
            const SizedBox(height: 8),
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
            const SizedBox(height: 28),
            _GreenBar(label: _sending ? 'جاري الإنشاء' : 'إنشاء حساب', onTap: _sending ? () {} : _createAccount),
            const SizedBox(height: 18),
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
              const GlitchText(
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
  bool _ok = false;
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
      setState(() {
        _ok = false;
        _note = 'اكتب بريدًا صحيحًا';
      });
      return;
    }
    if (_password.text.isEmpty) {
      setState(() {
        _ok = false;
        _note = 'اكتب كلمة المرور';
      });
      return;
    }
    setState(() {
      _busy = true;
      _note = null;
      _ok = false;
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

  Future<void> _resetPassword() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _note = null;
      _ok = false;
    });
    final error = await AuthService.sendPasswordReset(_email.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _ok = error == null;
      _note = error ?? 'أرسلنا رابط إعادة تعيين كلمة المرور إلى بريدك';
    });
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
            Align(
              alignment: Alignment.center,
              child: TextButton(
                onPressed: _busy ? null : _resetPassword,
                child: const Text('نسيت كلمة المرور؟', style: TextStyle(fontSize: 13, color: Color(0xFF2E9AD6))),
              ),
            ),
            if (_note != null) ...[
              Text(
                _note!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: _ok ? const Color(0xFF1E8F38) : const Color(0xFF8E1515)),
              ),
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

class _SaudiCities extends StatelessWidget {
  const _SaudiCities();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlitchText(
          'لا للإنتظار | والجديد',
          textAlign: TextAlign.right,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.2),
        ),
        SizedBox(height: 10),
        Stack(
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CityChip('جدة'),
                SizedBox(height: 12),
                _CityChip('الدمام'),
                SizedBox(height: 12),
                _CityChip('مكة'),
              ],
            ),
            const Positioned.fill(
              child: IgnorePointer(
                child: FittedBox(
                  fit: BoxFit.fill,
                  child: Text(
                    'تحت العمل',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFFE10600), fontSize: 42, fontWeight: FontWeight.w900, height: 1),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CityChip extends StatelessWidget {
  const _CityChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      height: 34,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0xFF4A148C),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600, height: 1.1),
          ),
        ),
      ),
    );
  }
}
