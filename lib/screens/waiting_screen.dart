import 'package:material_ui/material_ui.dart';

import '../data/catalog.dart';
import '../routes.dart';
import '../ui/flow_scaffold.dart';

class WaitingScreen extends StatefulWidget {
  const WaitingScreen({super.key});

  @override
  State<WaitingScreen> createState() => _WaitingScreenState();
}

class _WaitingScreenState extends State<WaitingScreen> {
  final _query = TextEditingController();
  final _minutes = TextEditingController();
  String _queryText = '';
  String? _sent;

  @override
  void dispose() {
    _query.dispose();
    _minutes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final areas = riyadhDirections
        .where((area) => _queryText.isEmpty || area.contains(_queryText))
        .toList();
    return FlowScaffold(
      onBack: () => Navigator.pop(context),
      children: [
        const FlowTitle('الانتظار'),
        const SizedBox(height: 8),
        const FlowBody('ابحث الفروع اللي في الحي اللي لمه'),
        const SizedBox(height: 16),
        FlowField(controller: _query, hint: 'ابحث الفروع اللي'),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => setState(() => _queryText = _query.text.trim()),
            child: const Text('بحث', style: TextStyle(color: Colors.black)),
          ),
        ),
        for (final area in areas)
          FlowTile(
            title: area,
            onTap: () => Navigator.pushNamed(context, AppRoutes.restaurants),
          ),
        const SizedBox(height: 8),
        const FlowTile(
          title: 'البيك - العليا',
          subtitle: 'وقت الانتظار\nدقيقة\nآخر تحديث\nمحمد ش.\nقبل 4 دقائق',
          onTap: _noop,
        ),
        const SizedBox(height: 8),
        const FlowBody('تحديث الانتظار', align: TextAlign.right),
        const SizedBox(height: 6),
        const FlowBody('كم الانتظار الآن؟', align: TextAlign.right),
        const SizedBox(height: 8),
        FlowField(controller: _minutes, hint: 'دقائق', keyboardType: TextInputType.number),
        const SizedBox(height: 12),
        FlowButton(
          label: 'إرسال',
          onPressed: () => setState(() {
            final value = _minutes.text.trim();
            _sent = value.isEmpty ? 'دقيقة' : '$value دقائق';
          }),
        ),
        if (_sent != null) ...[
          const SizedBox(height: 12),
          FlowBody('آخر تحديث\n$_sent', align: TextAlign.right),
        ],
        const SizedBox(height: 8),
        FlowTile(
          title: 'مطاعم',
          onTap: () => Navigator.pushNamed(context, AppRoutes.restaurants),
        ),
        FlowTile(
          title: 'مقاهي',
          onTap: () => Navigator.pushNamed(context, AppRoutes.cafes),
        ),
        FlowTile(
          title: 'بنوك',
          onTap: () => Navigator.pushNamed(context, AppRoutes.banks),
        ),
        FlowTile(
          title: 'حلاق',
          onTap: () => Navigator.pushNamed(context, AppRoutes.barbers),
        ),
        FlowTile(
          title: 'غسيل سيارات',
          onTap: () => Navigator.pushNamed(context, AppRoutes.carWashes),
        ),
        FlowTile(
          title: 'أسرع فرع',
          onTap: () => Navigator.pushNamed(context, AppRoutes.fastest),
        ),
      ],
    );
  }
}

void _noop() {}
