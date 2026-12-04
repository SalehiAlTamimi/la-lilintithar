import 'package:material_ui/material_ui.dart';

import '../routes.dart';

/// Pins the بلاغ circle to the top-right of the centered phone.
class ReportDotSlot extends StatelessWidget {
  const ReportDotSlot({super.key});

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: 402,
        child: Align(
          alignment: Alignment.topRight,
          child: Padding(padding: EdgeInsets.only(top: 8, right: 8), child: ReportDot()),
        ),
      ),
    );
  }
}

/// The small orange بلاغ circle used on the Figma list frames.
class ReportDot extends StatelessWidget {
  const ReportDot({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFE25C2A),
      shape: const CircleBorder(),
      elevation: 1,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => Navigator.pushNamed(context, AppRoutes.report),
        child: const SizedBox(
          width: 34,
          height: 34,
          child: Center(
            child: Text(
              'بلاغ',
              style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }
}

/// Returns to home. Never leaves the navigator empty, and never uncovers the logo flow.
void popToHome(BuildContext context) {
  final navigator = Navigator.of(context);
  var sawHome = false;
  navigator.popUntil((route) {
    if (route.settings.name == AppRoutes.home) {
      sawHome = true;
      return true;
    }
    return route.isFirst;
  });
  if (!sawHome) {
    navigator.pushReplacementNamed(AppRoutes.home);
  }
}

/// Orange chip opposite رجوع. Returns to the home screen.
class HomeReturnChip extends StatelessWidget {
  const HomeReturnChip({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFF8C1A),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => popToHome(context),
        borderRadius: BorderRadius.circular(18),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            'عودة الرئيسة',
            style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700, height: 1.1),
          ),
        ),
      ),
    );
  }
}

const kFlowGreen = Color(0xFF2FCB4E);
const kFlowTeal = Color(0xFF2DD4BF);

class FlowScaffold extends StatelessWidget {
  const FlowScaffold({
    super.key,
    required this.children,
    this.onBack,
    this.bottom,
  });

  final List<Widget> children;
  final VoidCallback? onBack;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(28, 28, 28, 96),
              children: children,
            ),
            if (onBack != null)
              Positioned(
                left: 0,
                bottom: 8,
                child: Material(
                  color: kFlowGreen,
                  child: InkWell(
                    onTap: onBack,
                    child: const SizedBox(
                      width: 64,
                      height: 56,
                      child: Icon(Icons.chevron_left, color: Colors.white, size: 34),
                    ),
                  ),
                ),
              ),
            if (bottom != null) Positioned(left: 0, right: 0, bottom: 0, child: bottom!),
          ],
        ),
      ),
    );
  }
}

class FlowTitle extends StatelessWidget {
  const FlowTitle(this.text, {super.key, this.size = 28});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Colors.black,
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
    );
  }
}

class FlowBody extends StatelessWidget {
  const FlowBody(this.text, {super.key, this.align = TextAlign.center});

  final String text;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: align,
      style: const TextStyle(
        color: Colors.black,
        fontSize: 15,
        height: 1.5,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class FlowButton extends StatelessWidget {
  const FlowButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: kFlowGreen,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        ),
        onPressed: onPressed,
        child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class FlowField extends StatelessWidget {
  const FlowField({
    super.key,
    required this.controller,
    required this.hint,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textAlign: TextAlign.right,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFF4F4F4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class FlowTile extends StatelessWidget {
  const FlowTile({super.key, required this.title, required this.onTap, this.subtitle});

  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: const Color(0xFFF7F7F7),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 13, height: 1.4),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
