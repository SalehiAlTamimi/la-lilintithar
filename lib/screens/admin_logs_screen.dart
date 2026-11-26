import 'package:material_ui/material_ui.dart';

import '../data/account_store.dart';
import '../data/ad_store.dart';
import '../data/admin_log.dart';

class AdminLogsScreen extends StatefulWidget {
  const AdminLogsScreen({super.key});

  @override
  State<AdminLogsScreen> createState() => _AdminLogsScreenState();
}

class _AdminLogsScreenState extends State<AdminLogsScreen> {
  final _username = TextEditingController();
  final _reason = TextEditingController();
  final _days = TextEditingController();
  String? _note;

  @override
  void dispose() {
    _username.dispose();
    _reason.dispose();
    _days.dispose();
    super.dispose();
  }

  Future<void> _ban(bool banned) async {
    final name = _username.text.trim();
    if (name.isEmpty) {
      setState(() => _note = 'اكتب اسم المستخدم');
      return;
    }
    final days = int.tryParse(_days.text.trim());
    final until = banned && days != null && days > 0 ? DateTime.now().add(Duration(days: days)) : null;
    final error = await AccountStore().setBan(
      username: name,
      banned: banned,
      reason: _reason.text,
      until: until,
    );
    if (!mounted) return;
    if (error == null) {
      await AdminLog.add(name, banned ? 'حظر' : 'رفع الحظر');
    }
    if (!mounted) return;
    setState(() => _note = error ?? (banned ? 'تم الحظر' : 'رُفع الحظر'));
  }

  @override
  Widget build(BuildContext context) {
    if (!AdStore.isAdmin) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('رجوع', style: TextStyle(color: Colors.black, fontSize: 16)),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('سجل الإدارة', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('رجوع', style: TextStyle(color: Colors.black)),
                    ),
                  ),
                  _Line(controller: _username, hint: 'اسم المستخدم'),
                  const SizedBox(height: 8),
                  _Line(controller: _reason, hint: 'سبب الحظر'),
                  const SizedBox(height: 8),
                  _Line(controller: _days, hint: 'عدد الأيام، فارغ = دائم'),
                  Row(
                    children: [
                      TextButton(onPressed: () => _ban(true), child: const Text('حظر', style: TextStyle(color: Colors.black))),
                      TextButton(onPressed: () => _ban(false), child: const Text('رفع الحظر', style: TextStyle(color: Colors.black))),
                    ],
                  ),
                  if (_note != null) Text(_note!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Expanded(child: Text('المستخدم', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700))),
                      Expanded(child: Text('الوقت', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700))),
                      Expanded(child: Text('الإجراء', textAlign: TextAlign.left, style: TextStyle(fontWeight: FontWeight.w700))),
                    ],
                  ),
                  const Divider(),
                  Expanded(
                    child: StreamBuilder<List<AdminLogEntry>>(
                      stream: AdminLog.watch(),
                      builder: (context, snapshot) {
                        final rows = snapshot.data ?? const <AdminLogEntry>[];
                        if (rows.isEmpty) {
                          return const Center(child: Text('لا سجلات بعد'));
                        }
                        return ListView.separated(
                          itemCount: rows.length,
                          separatorBuilder: (_, _) => const Divider(height: 12),
                          itemBuilder: (context, index) {
                            final row = rows[index];
                            final time = row.time;
                            final stamp = '${time.year}-${_two(time.month)}-${_two(time.day)} ${_two(time.hour)}:${_two(time.minute)}';
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: Text(row.user, textAlign: TextAlign.right, style: const TextStyle(fontSize: 12))),
                                Expanded(child: Text(stamp, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                                Expanded(child: Text(row.action, textAlign: TextAlign.left, style: const TextStyle(fontSize: 12))),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _two(int value) => value.toString().padLeft(2, '0');

class _Line extends StatelessWidget {
  const _Line({required this.controller, required this.hint});

  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFD9D9D9),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: TextField(
        controller: controller,
        textAlign: TextAlign.right,
        style: const TextStyle(fontSize: 13),
        decoration: InputDecoration(border: InputBorder.none, hintText: hint, isDense: true),
      ),
    );
  }
}
