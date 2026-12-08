import 'package:flutter_test/flutter_test.dart';
import 'package:la_lilintithar/game/arena_catalog.dart';
import 'package:la_lilintithar/game/arena_screen.dart';
import 'package:la_lilintithar/game/arena_widgets.dart';
import 'package:la_lilintithar/game/arena_store.dart';
import 'package:la_lilintithar/game/battle_screen.dart';
import 'package:la_lilintithar/game/battle_sim.dart';
import 'package:la_lilintithar/routes.dart';
import 'package:la_lilintithar/screens/home_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => ArenaRepository.shared.debugReset());

  test('stone ring soaks damage before the king', () {
    final sim = BattleSim(playerDeck: arenaStarterDeck, enemyDeck: arenaBotDeck, seed: 1);
    sim.debugDamageKing(1, 200);
    expect(sim.ring[1], arenaRingHp - 200);
    expect(sim.kingOf(1).hp, arenaKingHp);
    sim.debugDamageKing(1, 100000);
    expect(sim.ring[1], 0);
    expect(sim.kingOf(1).hp, arenaKingHp);
    sim.debugDamageKing(1, 80);
    expect(sim.kingOf(1).hp, arenaKingHp - 80);
  });

  test('heal stays inside the caster half', () {
    final sim = BattleSim(playerDeck: arenaStarterDeck, enemyDeck: arenaBotDeck, seed: 2);
    sim.ki[0] = 10;
    sim.hand[0][0] = 'dew';
    expect(sim.deploy(0, 0, 50, 84), isNull);
    sim.ki[0] = 10;
    sim.hand[0][0] = 'dew';
    expect(sim.deploy(0, 0, 50, 55), isNotNull);
    expect(sim.deploy(0, 0, 50, 20), isNotNull);
  });

  test('a lone unit marches up its lane before turning toward the king', () {
    final sim = BattleSim(playerDeck: arenaStarterDeck, enemyDeck: arenaBotDeck, seed: 3);
    sim.ki[0] = 10;
    sim.hand[0][0] = 'rino';
    expect(sim.deploy(0, 0, 30, 70), isNull);
    final unit = sim.units.last;
    for (var i = 0; i < 12; i++) {
      sim.step(0.25);
    }
    expect(unit.alive, isTrue);
    expect(unit.y, lessThan(62));
    expect(unit.y, greaterThan(40));
    expect((unit.x - 30).abs(), lessThan(4));
  });

  test('an unanswered push destroys the enemy king', () {
    final sim = BattleSim(playerDeck: arenaStarterDeck, enemyDeck: arenaBotDeck, seed: 4);
    var steps = 0;
    while (sim.outcome == null && steps < 2000) {
      for (var i = 0; i < 4; i++) {
        sim.deploy(0, i, 28.0 + i * 14, 68);
      }
      sim.step(0.25);
      steps += 1;
    }
    expect(sim.outcome, isNotNull);
    expect(sim.outcome!.draw, isFalse);
    expect(sim.outcome!.winner, 0);
  });

  test('shop, daily reward, and nickname stay inside the rules', () async {
    final repo = ArenaRepository.shared;
    expect(await repo.create('no spaces'), isNotNull);
    expect(await repo.create('Ryu1'), isNull);
    final profile = repo.memory!;
    expect(profile.coins, arenaStartCoins);
    expect(arenaStartCoins + arenaDailyCoins, lessThan(arenaCard('ren').price));
    expect(await repo.buy(profile, 'yoru'), isNotNull);
    expect(await repo.buy(profile, 'ren'), isNotNull);
    expect(repo.memory!.countOf('ren'), 0);
    expect(await repo.claimDaily(repo.memory!), isNull);
    expect(repo.memory!.coins, arenaStartCoins + arenaDailyCoins);
    expect(await repo.claimDaily(repo.memory!), isNotNull);
    final before = repo.memory!.winStreak;
    expect(await repo.recordBattle(repo.memory!, win: true, draw: false, cardId: 'yoru'), isNull);
    expect(repo.memory!.winStreak, before + 1);
    expect(repo.memory!.countOf('yoru'), 1);
    expect(repo.memory!.coins, arenaStartCoins + arenaDailyCoins + arenaWinCoins);
    expect(repo.memory!.coins, lessThan(arenaCard('ren').price));
  });

  testWidgets('leaderboard icon opens the plaza and a battle can start', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child ?? const SizedBox.shrink()),
        routes: {AppRoutes.arena: (_) => const ArenaScreen()},
        home: const HomeScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('arena-entry')), findsOneWidget);
    expect(find.byKey(const Key('horror-entry')), findsOneWidget);
    await tester.tap(find.byKey(const Key('arena-entry')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('ساحة الكي'), findsWidgets);
    await tester.enterText(find.byKey(const Key('arena-nick-field')), 'bad name');
    await tester.tap(find.text('ادخل الساحة'));
    await tester.pump();
    expect(find.text('الأحرف الإنجليزية والأرقام فقط، من ٣ إلى ١٤'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('arena-nick-field')), 'Ryu1');
    await tester.tap(find.text('ادخل الساحة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('ابدأ المعركة'), findsOneWidget);
    await tester.tap(find.text('المتجر'));
    await tester.pump();
    expect(find.text('المكافأة اليومية'), findsOneWidget);
    await tester.tap(find.text('استلام'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('تم الاستلام'), findsOneWidget);
    await tester.tap(find.text('المجموعة'));
    await tester.pump();
    expect(find.text('عشر بطاقات'), findsOneWidget);
    await tester.tap(find.text('الراية'));
    await tester.pump();
    expect(find.text('لون الراية'), findsOneWidget);
    expect(find.text('منظر الراية'), findsOneWidget);
    await tester.ensureVisible(find.text('سماء هادئة'));
    await tester.pump();
    await tester.tap(find.text('سماء هادئة'));
    await tester.pump();
    final preview = tester.widget<AnimatedContainer>(find.byKey(const Key('arena-banner-preview')));
    final decoration = preview.decoration! as BoxDecoration;
    expect((decoration.image!.image as AssetImage).assetName, 'assets/arena/banners/01_pastel_sky.jpg');
    expect((await SharedPreferences.getInstance()).getString('arena_banner_art_local'), 'pastel_sky');
    await tester.tap(find.text('المعركة'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('arena-start')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('ضد حارس الساحة'), findsOneWidget);
    expect(find.text('🔥 ٠'), findsWidgets);
    await tester.tap(find.text('هارو').first);
    await tester.pump();
    await tester.tapAt(const Offset(210, 480));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(find.textContaining('كي'), findsWidgets);
    await tester.tap(find.byType(ArenaExitIcon).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('العودة الآن تُحسب هزيمة وتنقطع السلسلة.'), findsOneWidget);
    await tester.tap(find.text('هزيمة وخروج'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('وش تبي تشوف اليوم؟'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('battle column stays phone-width on wide and narrow windows', (tester) async {
    final repo = ArenaRepository.shared;
    expect(await repo.create('Ryu1'), isNull);
    Future<void> check(Size surface, double maxWidth) async {
      await tester.binding.setSurfaceSize(surface);
      await tester.pumpWidget(MaterialApp(home: BattleScreen(profile: repo.memory!, seat: null)));
      await tester.pump();
      final frame = tester.getRect(find.byKey(const Key('battle-phone')));
      expect(frame.width, lessThanOrEqualTo(maxWidth + 0.1));
      expect(frame.width, lessThan(surface.width + 0.1));
      expect(frame.center.dx, closeTo(surface.width / 2, 1));
      final hand = tester.getRect(find.text('التالية'));
      expect(hand.left, greaterThanOrEqualTo(frame.left - 1));
      expect(hand.right, lessThanOrEqualTo(frame.right + 1));
      expect(find.text('هارو'), findsOneWidget);
      expect(find.text('رينو'), findsOneWidget);
      expect(find.text('ميرا'), findsOneWidget);
      expect(find.text('سورا'), findsOneWidget);
    }

    await check(const Size(1400, 800), 430);
    await check(const Size(375, 667), 375);
    await check(const Size(430, 932), 430);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    addTearDown(() => tester.binding.setSurfaceSize(null));
  });
}
