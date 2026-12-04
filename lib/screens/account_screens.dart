import 'package:material_ui/material_ui.dart';

import '../data/account_deletion.dart';
import '../data/strike_store.dart';
import '../routes.dart';
import '../ui/flow_scaffold.dart';
import '../ui/glitch_text.dart';

const privacyPolicyText = '''
سياسة الخصوصية — لا للإنتظار

آخر تحديث: 26 نوفمبر 2026

هذا التطبيق يسجّل أوقات الانتظار التي يرسلها المستخدمون للأماكن داخل الرياض. البيانات التالية هي ما يجمعه التطبيق فعلًا.

ما يُجمع
• البريد الإلكتروني وكلمة السر، عبر Firebase Authentication. كلمة السر لا تُحفظ كنص ظاهر.
• حالة تأكيد البريد.
• اسم المستخدم بالعربية.
• المفضلات: أسماء المطاعم والمقاهي وفود تركس التي يضع المستخدم عليها نجمة.
• تحديثات الانتظار: اسم المكان، الحي، الاتجاه، التصنيف، مدة الانتظار المختارة، اسم المحدث، ومعرّف الحساب، ووقت التحديث.
• الستريك: الرقم، ووقت آخر تحديث ناجح، واسم المستخدم. يظهر أعلى 15 اسمًا لبقية المستخدمين داخل التطبيق.
• سجل إنشاء الحساب: وقت إنشاء الحساب، ليُحسب عدد الحسابات على لوحة الستريك.
• على الجهاز فقط: أوقات إنشاء الحساب من هذا المتصفح أو الجهاز خلال 24 ساعة، ونسخة محلية من المفضلات، وعلامة أن تحذير الستريك ظهر. هذه لا تُرسل إلا بقدر ما ينتج عنها حساب أو مفضلة.
• سجل الإدارة: اسم المستخدم أو بريده، والإجراء، والوقت. يقرأه حساب الإدارة فقط.
• صور إعلانات جديد الرياض: يرفعها حساب الإدارة فقط، وتُحفظ داخل Firestore، وتختفي بعد 30 يومًا.
• الحظر: إذا أوقف الإدارة حسابًا، يُحفظ سبب الحظر وتاريخ انتهائه.

ما لا يُجمع
لا موقع، ولا جهات اتصال، ولا صور المستخدم العادي، ولا معرّف إعلاني، ولا أداة تحليلات، ولا إعلانات طرف ثالث.

من يرى البيانات
تحديث الانتظار الأخير واسم صاحبه والستريك يراهما كل مستخدم سجّل دخوله. المفضلات خاصة بالحساب. البريد والحظر يراهما صاحب الحساب والإدارة. الرسائل إلى sa121212ha@gmail.com تخرج من تطبيق البريد في جهازك ولا تُحفظ داخل قاعدة التطبيق.

الحذف
من الحساب ثم حذف الحساب، وبعد كتابة كلمة السر، يُحذف حساب الدخول وسجل الحساب واسم المستخدم والمفضلات والستريك وتحديثات الانتظار التي أرسلها هذا الحساب. سجل الإدارة لا يُحذف لأنه سجل رقابة. صور الإعلانات التي رفعها حساب الإدارة تبقى حتى تنتهي مدتها.

التخزين
البيانات على خوادم Google Firebase للمشروع la-lilintithar. الاتصال مشفّر أثناء النقل.

التواصل
sa121212ha@gmail.com
''';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              children: [
                const Text('الحساب', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                const SizedBox(height: 28),
                _AccountButton(
                  label: 'تحديثاتي',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.myUpdates),
                ),
                const SizedBox(height: 12),
                _AccountButton(
                  label: 'سياسة الخصوصية',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.privacy),
                ),
                const SizedBox(height: 12),
                _AccountButton(
                  label: 'حذف الحساب',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.deleteAccount),
                ),
                const SizedBox(height: 12),
                _AccountButton(label: 'رجوع', onTap: () => Navigator.pop(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MyUpdatesScreen extends StatefulWidget {
  const MyUpdatesScreen({super.key});

  @override
  State<MyUpdatesScreen> createState() => _MyUpdatesScreenState();
}

class _MyUpdatesScreenState extends State<MyUpdatesScreen> {
  String _stamp(DateTime time) {
    final local = time.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$month-$day $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<OwnStrike>(
      stream: StrikeStore.watchOwn(),
      builder: (context, snapshot) {
        final strike = snapshot.data ?? const OwnStrike();
        final ready = snapshot.connectionState != ConnectionState.waiting || snapshot.hasData;
        final last = strike.at == null ? 'لا يوجد' : _stamp(strike.at!);
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SizedBox(
                width: 402,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                  children: [
                    const Text('تحديثاتي', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 28),
                    const Text('عدد تحديثاتي:', textAlign: TextAlign.center, style: TextStyle(fontSize: 16)),
                    const SizedBox(height: 8),
                    ready
                        ? GlitchText('${strike.count}', strong: true, textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700))
                        : const Text('...', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 24),
                    const Text('آخر تحديث:', textAlign: TextAlign.center, style: TextStyle(fontSize: 16)),
                    const SizedBox(height: 8),
                    Text(
                      ready ? last : '...',
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontSize: 18),
                    ),
                    const SizedBox(height: 36),
                    _AccountButton(label: 'رجوع', onTap: () => Navigator.pop(context)),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(24, 20, 24, 8),
                  child: Text('سياسة الخصوصية', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                ),
                const Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(24, 8, 24, 16),
                    child: Text(privacyPolicyText, textAlign: TextAlign.right, style: TextStyle(fontSize: 15, height: 1.55)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                  child: _AccountButton(label: 'رجوع', onTap: () => Navigator.pop(context)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _password = TextEditingController();
  var _busy = false;
  String? _note;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _note = null;
    });
    final error = await AccountDeletion.deleteWithPassword(_password.text);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _note = error;
      });
      return;
    }
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              children: [
                const Text('حذف الحساب', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                const Text(
                  'سيحذف هذا حسابك وبريدك واسم المستخدم ومفضلاتك وستريكك وتحديثات الانتظار التي أرسلتها. لا يمكن التراجع.',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 15, height: 1.5),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _password,
                  obscureText: true,
                  textAlign: TextAlign.right,
                  decoration: const InputDecoration(
                    hintText: 'كلمة السر',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_note != null) ...[
                  const SizedBox(height: 10),
                  Text(_note!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFA32626))),
                ],
                const SizedBox(height: 18),
                _AccountButton(label: _busy ? '...' : 'حذف نهائي', color: const Color(0xFFC62828), onTap: _delete),
                const SizedBox(height: 12),
                _AccountButton(label: 'رجوع', onTap: () => Navigator.pop(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountButton extends StatelessWidget {
  const _AccountButton({required this.label, required this.onTap, this.color = kFlowGreen});

  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: 48,
          width: double.infinity,
          child: Center(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600))),
        ),
      ),
    );
  }
}
