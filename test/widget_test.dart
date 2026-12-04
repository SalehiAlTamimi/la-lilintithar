import 'package:flutter_test/flutter_test.dart';
import 'package:la_lilintithar/main.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _leaveSplash(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 2400));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Splash opens the Figma login screen, then register', (tester) async {
    await tester.pumpWidget(const WaitingApp());
    expect(find.text('لا'), findsOneWidget);
    expect(find.text('للإنتظار'), findsOneWidget);
    expect(find.text('والجديد'), findsOneWidget);

    await _leaveSplash(tester);
    expect(find.text('وجديد الرياض'), findsOneWidget);
    expect(find.text('انا شركة/مؤسسة'), findsOneWidget);
    expect(find.text('لا للإنتظار | والجديد'), findsOneWidget);
    expect(find.text('جدة'), findsOneWidget);
    expect(find.text('الدمام'), findsOneWidget);
    expect(find.text('مكة'), findsOneWidget);
    expect(find.text('وجديد الكويت'), findsNothing);
    expect(find.text('(تحت الصيانة)'), findsNothing);

    await tester.tap(find.text('إنشاء حساب'));
    await tester.pumpAndSettle();
    expect(find.text('بريدي الإلكتروني:'), findsOneWidget);
    expect(find.text('اسمي الاول مع حرفين بعده لتميز المستخدم!'), findsOneWidget);

    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();
    expect(find.text('دخول'), findsOneWidget);

    await tester.tap(find.text('انا شركة/مؤسسة'));
    await tester.pumpAndSettle();
    expect(find.text('البريد الإلكتروني للتواصل:'), findsOneWidget);
    expect(find.text('saleh.altamimi2023@gmail.com'), findsOneWidget);
    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('دخول'));
    await tester.pumpAndSettle();
    expect(find.text('وش تبي تشوف اليوم؟'), findsOneWidget);
    expect(find.text('تحديثات الانتظار'), findsOneWidget);

    await tester.tap(find.text('جديد الرياض'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('عروض محدودة اليوم'), findsOneWidget);
    expect(find.text('مقاهي'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.text('مقاهي'), findsOneWidget);
    expect(find.text('مطاعم'), findsOneWidget);
    expect(find.text('فود تركس'), findsOneWidget);

    await tester.tap(find.text('مطاعم'));
    await tester.pumpAndSettle();
    expect(find.text('لا شركة تعرض جديد هنا في الوقت الحالي.'), findsOneWidget);
    expect(find.text('منذ 20 دقيقة'), findsNothing);

    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();
    expect(find.text('فود تركس'), findsOneWidget);
  });

  testWidgets('جديد الرياض discounts, cafe, limited offer, and food trucks', (tester) async {
    await tester.pumpWidget(const WaitingApp());
    await _leaveSplash(tester);
    await tester.tap(find.text('دخول'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('جديد الرياض'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('افتتاح جديد'));
    await tester.pumpAndSettle();
    expect(find.text('لا شركة تعرض جديد هنا في الوقت الحالي.'), findsOneWidget);
    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('جديد العطورات'));
    await tester.pumpAndSettle();
    expect(find.text('لا شركة تعرض جديد هنا في الوقت الحالي.'), findsOneWidget);
    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ترند المستخدمين هذا الأسبوع'));
    await tester.pumpAndSettle();
    expect(find.text('لا مفضلات مسجلة من الحسابات هذا الأسبوع.'), findsOneWidget);
    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('جديد المنتجات الغذائية'));
    await tester.pumpAndSettle();
    expect(find.text('لا شركة تعرض جديد هنا في الوقت الحالي.'), findsOneWidget);
    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('براند'));
    await tester.pumpAndSettle();
    expect(find.text('لا شركة تعرض جديد هنا في الوقت الحالي.'), findsOneWidget);
    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('مقاهي'));
    await tester.pumpAndSettle();
    expect(find.text('لا شركة تعرض جديد هنا في الوقت الحالي.'), findsOneWidget);
    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();
    expect(find.text('مقاهي'), findsOneWidget);

    await tester.tap(find.text('الخصومات'));
    await tester.pumpAndSettle();
    expect(find.textContaining('الخصومات'), findsWidgets);
    expect(find.text('المطاعم'), findsOneWidget);
    expect(find.text('المقاهي'), findsOneWidget);
    expect(find.text('الفود تركس'), findsOneWidget);
    expect(find.text('عطورات'), findsOneWidget);

    await tester.tap(find.text('المطاعم'));
    await tester.pumpAndSettle();
    expect(find.text('لا شركة تعرض جديد هنا في الوقت الحالي.'), findsOneWidget);
    await _pop(tester);

    await tester.tap(find.text('المقاهي'));
    await tester.pumpAndSettle();
    expect(find.text('لا شركة تعرض جديد هنا في الوقت الحالي.'), findsOneWidget);
    await _pop(tester);

    await tester.tap(find.text('الفود تركس'));
    await tester.pumpAndSettle();
    expect(find.text('لا شركة تعرض جديد هنا في الوقت الحالي.'), findsOneWidget);
    await _pop(tester);

    await tester.tap(find.text('عطورات'));
    await tester.pumpAndSettle();
    expect(find.text('لا شركة تعرض جديد هنا في الوقت الحالي.'), findsOneWidget);
    await _pop(tester);

    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();
    expect(find.text('عروض محدودة اليوم'), findsOneWidget);

    await tester.tap(find.text('عروض محدودة اليوم'));
    await tester.pumpAndSettle();
    expect(find.text('لا شركة تعرض جديد هنا في الوقت الحالي.'), findsOneWidget);
    await _pop(tester);

    await tester.tap(find.text('فود تركس'));
    await tester.pumpAndSettle();
    expect(find.text('لا شركة تعرض جديد هنا في الوقت الحالي.'), findsOneWidget);
    await _pop(tester);

    await tester.tap(find.byKey(const Key('riyadh-categories-back')));
    await tester.pumpAndSettle();
    expect(find.text('وش تبي تشوف اليوم؟'), findsOneWidget);
    expect(find.text('تحديثات الانتظار'), findsOneWidget);
  });
}

Future<void> _pop(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator)).pop();
  await tester.pumpAndSettle();
}
