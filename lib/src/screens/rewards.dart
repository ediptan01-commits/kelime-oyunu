import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../meta.dart';
import '../theme.dart';
import '../widgets/confetti.dart';

const _title = TextStyle(color: Palette.gold, fontSize: 24, fontWeight: FontWeight.w900);

/// The 7-day login calendar. Claims today's reward when the player taps it.
Future<void> showLoginCalendar(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Kapat',
    barrierColor: const Color(0xaa000814),
    transitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (_, _, _) => const _LoginCalendar(),
    transitionBuilder: (_, a, _, child) => ScaleTransition(
      scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
      child: FadeTransition(opacity: a, child: child),
    ),
  );
}

class _LoginCalendar extends StatefulWidget {
  const _LoginCalendar();

  @override
  State<_LoginCalendar> createState() => _LoginCalendarState();
}

class _LoginCalendarState extends State<_LoginCalendar> {
  int claimed = 0;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final p = scope.progress;
    final can = p.canClaimLogin;
    final today = p.loginNextStep;
    return Stack(children: [
      SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                decoration: royalBox(radius: 28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('Günlük Giriş Ödülü', style: _title),
                  const SizedBox(height: 4),
                  const Text('Her gün gel, ödülün büyüsün! Bir gün kaçırırsan takvim baştan başlar.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 14),
                  Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                    for (var i = 0; i < loginRewards.length; i++)
                      _Day(
                        day: i + 1,
                        coins: loginRewards[i],
                        hints: i == loginRewards.length - 1 ? loginFinalHints : 0,
                        state: i < today || (!can && i == today)
                            ? _DayState.taken
                            : (i == today ? _DayState.today : _DayState.later),
                      ),
                  ]),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: can ? Palette.green : const Color(0xff31577c),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                          side: const BorderSide(color: Palette.gold, width: 2),
                        ),
                      ),
                      onPressed: () {
                        if (!can) return Navigator.pop(context);
                        scope.feedback.play('complete');
                        setState(() => claimed = p.claimLogin());
                      },
                      child: Text(
                        can ? 'Ödülü al: ${loginRewards[today]} altın' : (claimed > 0 ? '+$claimed altın alındı!' : 'Yarın tekrar gel'),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                  if (!can)
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Kapat', style: TextStyle(color: Palette.gold, fontWeight: FontWeight.w800)),
                    ),
                ]),
              ),
            ),
          ),
        ),
      ),
      if (claimed > 0) const Positioned.fill(child: Confetti()),
    ]);
  }
}

enum _DayState { taken, today, later }

class _Day extends StatelessWidget {
  final int day, coins, hints;
  final _DayState state;
  const _Day({required this.day, required this.coins, required this.hints, required this.state});

  @override
  Widget build(BuildContext context) {
    final big = hints > 0;
    final today = state == _DayState.today;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: big ? 150 : 70,
      height: 84,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: state == _DayState.taken
              ? const [Color(0xff2b8a4b), Color(0xff1a5c31)]
              : today
                  ? const [Color(0xffffefae), Color(0xffffad26)]
                  : const [Color(0xff1f4f7d), Color(0xff0d2f52)],
        ),
        border: Border.all(color: today ? Colors.white : Palette.gold, width: today ? 2.5 : 1.2),
        boxShadow: today ? const [BoxShadow(color: Color(0x99ffce66), blurRadius: 14)] : null,
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('$day. gün',
            style: TextStyle(
                color: today ? Palette.ink : Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        if (state != _DayState.taken && !big)
          const GoldCoin(size: 24)
        else
          Icon(
            state == _DayState.taken ? Icons.check_circle_rounded : Icons.card_giftcard_rounded,
            color: today ? Palette.ink : Palette.gold,
            size: 24,
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(big ? '$coins altın + $hints ipucu' : '$coins altın',
                maxLines: 1,
                style: TextStyle(
                    color: today ? Palette.ink : Colors.white, fontSize: 12.5, fontWeight: FontWeight.w900)),
          ),
        ),
      ]),
    );
  }
}

/// Today's three quests and the chest for finishing all of them.
void showQuests(BuildContext context) {
  final scope = AppScope.of(context);
  scope.feedback.play('button');
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Palette.navy,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ListenableBuilder(
        listenable: scope.progress,
        builder: (ctx, _) {
          final p = scope.progress;
          final quests = p.todaysQuests;
          final chestReady = p.allQuestsClaimed && !p.chestClaimed;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Günlük Görevler', style: _title),
              const SizedBox(height: 2),
              const Text('Görevler her gece yarısı yenilenir.',
                  style: TextStyle(color: Colors.white60, fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              for (var i = 0; i < quests.length; i++)
                _QuestTile(
                  icon: quests[i].icon,
                  title: quests[i].title,
                  value: p.questValue(quests[i].kind).clamp(0, quests[i].target),
                  target: quests[i].target,
                  reward: '${quests[i].reward} altın',
                  done: p.questDone(i),
                  claimed: p.questClaimed(i),
                  onClaim: () {
                    if (p.claimQuest(i) > 0) scope.feedback.play('complete');
                  },
                ),
              const SizedBox(height: 4),
              _QuestTile(
                icon: Icons.inventory_2_rounded,
                title: 'Üç görevi de tamamla',
                value: [for (var i = 0; i < 3; i++) p.questClaimed(i)].where((c) => c).length,
                target: 3,
                reward: '$questChestCoins altın + $questChestHints ipucu',
                done: chestReady || p.chestClaimed,
                claimed: p.chestClaimed,
                chest: true,
                onClaim: () {
                  if (p.claimQuestChest()) scope.feedback.play('complete');
                },
              ),
            ]),
          );
        },
      ),
    ),
  );
}

class _QuestTile extends StatelessWidget {
  final IconData icon;
  final String title, reward;
  final int value, target;
  final bool done, claimed, chest;
  final VoidCallback onClaim;
  const _QuestTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.target,
    required this.reward,
    required this.done,
    required this.claimed,
    required this.onClaim,
    this.chest = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: royalBox(radius: 16, bright: chest && done && !claimed),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: claimed ? Palette.green : const Color(0x33ffce66),
          ),
          child: Icon(claimed ? Icons.check_rounded : icon, color: claimed ? Colors.white : Palette.gold),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: TextStyle(
                    color: chest && done && !claimed ? Palette.ink : Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 15)),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: target == 0 ? 0 : value / target,
              minHeight: 7,
              borderRadius: BorderRadius.circular(5),
              color: Palette.gold,
              backgroundColor: const Color(0xff31577c),
            ),
            const SizedBox(height: 3),
            Text('$value/$target · Ödül: $reward',
                style: TextStyle(
                    color: chest && done && !claimed ? Palette.ink : Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ]),
        ),
        const SizedBox(width: 8),
        if (claimed)
          const Icon(Icons.verified_rounded, color: Palette.green)
        else
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Palette.green,
              disabledBackgroundColor: const Color(0x3316b04a),
              disabledForegroundColor: Colors.white38,
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            onPressed: done ? onClaim : null,
            child: const Text('Al', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
      ]),
    );
  }
}
