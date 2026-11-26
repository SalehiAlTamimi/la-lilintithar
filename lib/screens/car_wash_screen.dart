import 'package:material_ui/material_ui.dart';

import '../ui/flow_scaffold.dart';

class CarWashScreen extends StatefulWidget {
  const CarWashScreen({super.key});

  @override
  State<CarWashScreen> createState() => _CarWashScreenState();
}

class _CarWashScreenState extends State<CarWashScreen> {
  bool _listSelected = false;

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      onBack: () => Navigator.pop(context),
      children: [
        const FlowTitle('الانتظار', size: 28),
        const SizedBox(height: 28),
        const FlowTitle('مغاسل', size: 32),
        const SizedBox(height: 10),
        const FlowBody('ما ظهر على هدهد مابس\nالمصيف/المروج/الملك فهد/المرسلات'),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _Pill(
              color: _listSelected ? kFlowTeal : kFlowGreen,
              onTap: () => setState(() => _listSelected = !_listSelected),
              child: const _BarsIcon(),
            ),
            const SizedBox(width: 22),
            _Pill(
              color: kFlowGreen,
              onTap: () => setState(() => _listSelected = false),
              child: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
            ),
          ],
        ),
        const SizedBox(height: 28),
        const _Group(
          title: 'المرسلات:',
          lines: [
            'طريق أبي بكر الصديق الفرعي:',
            'مايكرو فايبر لغسيل السيارات',
            'طريق الملك عبدالعزيز:',
            'خطوات لمعه لغسيل السيارات',
          ],
        ),
        const _Group(
          title: 'حي الملك فهد:',
          lines: [
            'مجد التميز لغسيل السيارات',
            'طريق أبي بكر الصديق الفرعي:',
            'خطوات لمعه لغسيل السيارات',
          ],
        ),
        const _Group(
          title: 'المصيف:',
          lines: [
            'تيك شاور لغسيل السيارات',
            'خديجة شيبة لغسيل السيارات',
          ],
        ),
        const _Group(
          title: 'طريق الدمام الفرعي:',
          lines: [
            'ويفز غسيل السيارات',
            'كسب الغربية لغسيل السيارات',
          ],
        ),
        const FlowBody('كار كلينك لغسيل السيارات (حي الشهداء)', align: TextAlign.right),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                line,
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 15, height: 1.4, fontWeight: FontWeight.w500),
              ),
            ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.color, required this.onTap, required this.child});

  final Color color;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(width: 58, height: 32, child: Center(child: child)),
      ),
    );
  }
}

class _BarsIcon extends StatelessWidget {
  const _BarsIcon();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 5,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(height: 3),
        Container(
          width: 18,
          height: 5,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(3)),
        ),
      ],
    );
  }
}
