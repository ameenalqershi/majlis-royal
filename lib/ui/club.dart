import 'package:flutter/material.dart';

const clubInk = Color(0xff10132a);
const clubPanel = Color(0xff252d52);
const clubLine = Color(0xff434f79);
const clubLime = Color(0xffd6ff66);
const clubViolet = Color(0xff5c43ef);
const clubIce = Color(0xff85e7f6);
const clubMuted = Color(0xffbec6de);
const clubPaper = Color(0xfff5f5fa);

ThemeData arenaTheme(ThemeData base) => base.copyWith(
  brightness: Brightness.dark,
  iconTheme: const IconThemeData(color: clubMuted),
  colorScheme: const ColorScheme.dark(
    primary: clubLime,
    onPrimary: clubInk,
    secondary: clubIce,
    surface: clubInk,
    onSurface: Colors.white,
    surfaceContainer: clubPanel,
  ),
  scaffoldBackgroundColor: clubInk,
  textTheme: base.textTheme.apply(
    bodyColor: Colors.white,
    displayColor: Colors.white,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: clubLime,
      foregroundColor: clubInk,
      minimumSize: const Size(44, 52),
      disabledBackgroundColor: clubPanel,
      disabledForegroundColor: clubMuted,
      textStyle: const TextStyle(
        fontFamily: 'Tajawal',
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  ),
);

class ArenaPlayers extends StatelessWidget {
  const ArenaPlayers({
    super.key,
    required this.players,
    required this.me,
    required this.g,
    required this.jack,
  });
  final List players;
  final int me;
  final Map g;
  final bool jack;
  @override
  Widget build(BuildContext context) {
    final mate = (me + players.length ~/ 2) % players.length;
    final others = [
      for (var i = 1; i < players.length; i++) (me + i) % players.length,
    ];
    final turn = g['turn'] as int;
    Widget pill(String text, Color color, Color ink) => Container(
      alignment: Alignment.center,
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Text(
        text,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: ink, fontWeight: FontWeight.bold, fontSize: 13),
      ),
    );
    Widget seat(int i) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      decoration: BoxDecoration(
        color: clubPanel,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            backgroundColor: clubViolet,
            radius: 16,
            child: Text(
              (players[i] as String).characters.first,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            players[i],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              height: 1.05,
            ),
          ),
          Text(
            jack && i == mate
                ? 'شريكك'
                : !jack && g['out'][i]
                ? 'خرج'
                : '${g['counts'][i]} أوراق',
            style: const TextStyle(
              color: clubMuted,
              fontSize: 11,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 4,
              child: pill(
                turn == me ? 'دورك الآن' : 'دور ${players[turn]}',
                turn == me ? clubLime : clubIce,
                clubInk,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 7,
              child: pill(
                jack
                    ? 'فريقك: ${players[me]} + ${players[mate]}'
                    : g['debt'] > 0
                    ? 'عقوبة السحب +${g['debt']}'
                    : g['direction'] == 1
                    ? 'مع عقارب الساعة'
                    : 'عكس عقارب الساعة',
                clubPanel,
                Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (_, box) {
            final count = others.length < 4 ? others.length : 3;
            final width = (box.maxWidth - 12 * (count - 1)) / count;
            return SizedBox(
              height: 74,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: others.length,
                separatorBuilder: (_, index) => const SizedBox(width: 12),
                itemBuilder: (_, i) =>
                    SizedBox(width: width, child: seat(others[i])),
              ),
            );
          },
        ),
      ],
    );
  }
}

class ClubResult extends StatelessWidget {
  const ClubResult({
    super.key,
    required this.winner,
    required this.team,
    this.rematch,
    required this.exit,
  });
  final String winner;
  final bool team;
  final VoidCallback? rematch;
  final VoidCallback exit;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: clubInk,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'نهاية الجولة',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Alexandria',
                    fontSize: 24,
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          Container(
                            width: 156,
                            height: 156,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: clubViolet,
                              shape: BoxShape.circle,
                              border: Border.all(width: 7, color: clubPanel),
                            ),
                            child: const Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '01',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 46,
                                    fontWeight: FontWeight.w900,
                                    height: 1.2,
                                  ),
                                ),
                                Text(
                                  'WINNER',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            winner,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontFamily: 'Alexandria',
                              fontSize: 27,
                            ),
                          ),
                          Text(
                            team ? 'الفريق الفائز بالجولة' : 'الفائز بالجولة',
                            style: const TextStyle(
                              color: clubIce,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (rematch != null)
                  FilledButton(
                    onPressed: rematch,
                    child: const Text('جولة جديدة'),
                  ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: exit,
                  child: const Text(
                    'العودة إلى الصالة',
                    style: TextStyle(color: clubMuted),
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
