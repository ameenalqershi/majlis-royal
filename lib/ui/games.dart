import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../native/game.dart';
import 'club.dart';

const stones = [
  Color(0xff20d9f3),
  Color(0xffff597d),
  Color(0xffa189ff),
  Color(0xffffc74e),
  Color(0xff79ecc5),
  Color(0xffff9369),
];
const pigments = {
  'r': Color(0xffe92940),
  'b': Color(0xff167be4),
  'g': Color(0xff16965d),
  'y': Color(0xffffb92e),
  'w': Color(0xff34324d),
};

class JackPane extends StatefulWidget {
  const JackPane({
    super.key,
    required this.g,
    required this.me,
    required this.players,
    required this.play,
  });
  final Json g;
  final int me;
  final List players;
  final ValueChanged<Json> play;
  @override
  State<JackPane> createState() => _JackPaneState();
}

class _JackPaneState extends State<JackPane> {
  int? card;
  int move = 0;
  @override
  Widget build(BuildContext context) {
    final g = widget.g, moves = g['moves'] as List, hand = g['hand'] as List;
    final opts =
        (card != null && card! < moves.length ? moves[card!] : []) as List;
    final boardPainter = BoardPainter(
      widget.players.length,
      (g['board'] as List).cast<int>(),
      opts.isEmpty ? {} : opts[move],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: LayoutBuilder(
            builder: (_, box) => GestureDetector(
              onTapUp: (tap) {
                if (opts.isEmpty) return;
                final point = tap.localPosition * (800 / box.maxWidth);
                final nearby = <int>[];
                for (var m = 0; m < opts.length; m++) {
                  for (final id in opts[m]['pieces']) {
                    if ((boardPainter.pos(id, g['board'][id]) - point)
                            .distance <
                        22) {
                      nearby.add(m);
                      break;
                    }
                  }
                }
                if (nearby.isNotEmpty)
                  setState(
                    () => move =
                        nearby[(nearby.indexOf(move) + 1) % nearby.length],
                  );
              },
              child: CustomPaint(painter: boardPainter),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'أوراقك',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (_, box) {
            final width = (box.maxWidth - 30) / 4;
            return SizedBox(
              height: width * 1.27 + 7,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: hand.length,
                separatorBuilder: (_, i) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final c = hand[i] as String,
                      allowed =
                          i < moves.length && (moves[i] as List).isNotEmpty;
                  return Semantics(
                    button: true,
                    enabled: allowed,
                    selected: card == i,
                    label: c,
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: card == i ? 0 : 7,
                        bottom: card == i ? 7 : 0,
                      ),
                      child: Material(
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          side: BorderSide(
                            color: card == i ? clubLime : Colors.transparent,
                            width: 1.6,
                          ),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: InkWell(
                          onTap: allowed
                              ? () => setState(() {
                                  card = i;
                                  move = 0;
                                })
                              : null,
                          child: SizedBox(
                            width: width,
                            child: Center(
                              child: Text(
                                c,
                                textDirection: TextDirection.ltr,
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      '♥♦'.contains(c.substring(c.length - 1))
                                      ? const Color(0xffe02c3e)
                                      : clubInk,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: clubIce,
              padding: EdgeInsets.zero,
            ),
            onPressed: opts.length < 2
                ? null
                : () async {
                    final pick = await showModalBottomSheet<int>(
                      context: context,
                      showDragHandle: true,
                      builder: (ctx) => SafeArea(
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            for (var i = 0; i < opts.length; i++)
                              ListTile(
                                title: Text(opts[i]['label']),
                                selected: i == move,
                                onTap: () => Navigator.pop(ctx, i),
                              ),
                          ],
                        ),
                      ),
                    );
                    if (pick != null && mounted) setState(() => move = pick);
                  },
            child: Text(
              opts.isEmpty
                  ? (g['turn'] == widget.me
                        ? 'اختر ورقة من يدك'
                        : 'بانتظار دورك')
                  : opts.length > 1
                  ? 'الوجهة المتاحة مضاءة · اختر الحجر أو الحركة'
                  : '${opts[move]['label']}',
              style: const TextStyle(color: clubIce),
            ),
          ),
        ),
        FilledButton(
          onPressed: opts.isEmpty
              ? null
              : () => widget.play({'card': card, 'move': move}),
          child: Text(
            opts.isNotEmpty && opts[move]['label'] == 'حرق الورقة'
                ? 'احرق الورقة'
                : 'نفّذ الحركة',
          ),
        ),
      ],
    );
  }
}

class BoardPainter extends CustomPainter {
  BoardPainter(this.seats, this.board, this.option);
  final int seats;
  final List<int> board;
  final Json option;
  Offset rotate(int s, Offset p) {
    final a = 2 * math.pi * s / seats + (seats == 4 ? -math.pi / 4 : 0);
    return Offset(
      400 + p.dx * math.cos(a) - p.dy * math.sin(a),
      400 + p.dx * math.sin(a) + p.dy * math.cos(a),
    );
  }

  Offset side(int i) {
    if (seats == 6) return Offset(-181 + i * 362 / 18, -181 * math.sqrt(3));
    const v = [
      Offset(-68, -352),
      Offset(68, -352),
      Offset(68, -172),
      Offset(172, -68),
      Offset(352, -68),
    ];
    final count = [4, 5, 4, 5];
    for (var e = 0; e < 4; e++) {
      if (i < count[e]) return Offset.lerp(v[e], v[e + 1], i / count[e])!;
      i -= count[e];
    }
    throw StateError('sector');
  }

  int get gate => seats == 4 ? 2 : 8;
  Offset track(int i) {
    final j = (i + gate + 1) % (18 * seats);
    return rotate(j ~/ 18, side(j % 18));
  }

  Offset safe(int s, int i) => rotate(
    s,
    side(gate) +
        (seats == 4
            ? Offset(0, 34.0 * (i + 1))
            : Offset(-22.0 * math.max(0, i - 1), 22.0 * math.min(2, i + 1))),
  );
  Offset home(int s, int i) {
    final gap = seats == 4 ? 34 : 27;
    return rotate(
      s,
      (seats == 4 ? const Offset(120, -334) : const Offset(62, -252)) +
          Offset((i % 2 - .5) * gap, (i ~/ 2 - .5) * gap),
    );
  }

  Offset pos(int id, int p) => p < 0
      ? home(id ~/ 4, id % 4)
      : p >= 18 * seats
      ? safe(id ~/ 4, p - 18 * seats)
      : track(id ~/ 4 * 18 + p);
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 800, size.height / 800);
    final p = Paint()..isAntiAlias = true;
    void plate(double inset, double radius, Color color) => c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(inset, inset, 800 - 2 * inset, 800 - 2 * inset),
        Radius.circular(radius),
      ),
      p..color = color,
    );
    plate(6, 87, const Color(0xff6b79a7));
    plate(10, 84, const Color(0xff303c64));
    plate(19, 78, const Color(0xff090f27));
    final face = RRect.fromRectAndRadius(
      const Rect.fromLTWH(29, 29, 742, 742),
      const Radius.circular(70),
    );
    c.drawRRect(
      face,
      p
        ..shader = const RadialGradient(
          colors: [Color(0xff30395f), Color(0xff141a36)],
        ).createShader(face.outerRect),
    );
    p.shader = null;
    final edge = Path()..moveTo(track(0).dx, track(0).dy);
    for (var i = 1; i < 18 * seats; i++) {
      edge.lineTo(track(i).dx, track(i).dy);
    }
    edge.close();
    c.drawPath(
      edge,
      p
        ..color = const Color(0xff546386)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    p.style = PaintingStyle.fill;
    void hole(Offset o, Color tone) {
      c.drawCircle(o, 9, p..color = const Color(0xff7886a5));
      c.drawCircle(o, 7, p..color = tone);
    }

    for (var i = 0; i < 18 * seats; i++) {
      hole(track(i), i % 18 == 0 ? stones[i ~/ 18] : const Color(0xff10152d));
    }
    for (var s = 0; s < seats; s++) {
      for (var j = 0; j < 4; j++) {
        for (final o in [safe(s, j), home(s, j)]) {
          c.drawCircle(o, 11, p..color = stones[s]);
          c.drawCircle(o, 8, p..color = clubInk);
        }
      }
    }
    const center = Offset(400, 400);
    c.drawCircle(center, 94, p..color = const Color(0xff0d152f));
    c.drawCircle(
      center,
      94,
      p
        ..color = const Color(0xff778bb4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    p.style = PaintingStyle.fill;
    void label(String t, Offset o, double sz, Color color) {
      final tp = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            color: color,
            fontFamily: 'Tajawal',
            fontSize: sz,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
    }

    c.drawCircle(center, 72, p..color = const Color(0xff202b4d));
    c.drawCircle(
      center,
      72,
      p
        ..color = const Color(0xff56668d)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    p.style = PaintingStyle.fill;
    label('JACKAROO', center - const Offset(0, 20), 30, Colors.white);
    label('CLUB', center + const Offset(0, 20), 25, clubIce);
    for (var id = 0; id < board.length; id++) {
      final o = pos(id, board[id]);
      c.drawCircle(o + const Offset(1, 2), 12, p..color = Colors.black54);
      c.drawCircle(o, 14, p..color = stones[id ~/ 4]);
      c.drawCircle(o, 12, p..color = clubInk);
      c.drawCircle(o, 10, p..color = stones[id ~/ 4]);
    }
    final ids = option['pieces'] ?? [], targets = option['targets'] ?? [];
    for (var i = 0; i < ids.length; i++) {
      c.drawCircle(
        pos(ids[i], targets[i]),
        14,
        p
          ..color = clubLime
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
  }

  @override
  bool shouldRepaint(BoardPainter old) => true;
}

class MercyPane extends StatefulWidget {
  const MercyPane({
    super.key,
    required this.g,
    required this.me,
    required this.players,
    required this.play,
  });
  final Json g;
  final int me;
  final List players;
  final ValueChanged<Json> play;
  @override
  State<MercyPane> createState() => _MercyPaneState();
}

class _MercyPaneState extends State<MercyPane> {
  int? card, target;
  String? color;
  bool uno = false;
  @override
  Widget build(BuildContext context) {
    final g = widget.g,
        hand = g['hand'] as List,
        legal = g['playable'] as List,
        top = g['top'] as String,
        c = card == null ? '' : hand[card!] as String,
        needColor =
            g['roulette'] == true && g['canDraw'] == true ||
            c.startsWith('w') && c != 'wwheel' && hand.length > 1,
        needTarget = c.endsWith('7') && hand.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(13),
          height: 216,
          decoration: BoxDecoration(
            gradient: const RadialGradient(
              radius: .85,
              colors: [Color(0xff344063), Color(0xff151b37)],
            ),
            border: Border.all(color: clubLine, width: 2),
            borderRadius: BorderRadius.circular(100),
          ),
          child: Column(
            children: [
              Text(
                g['roulette'] ? 'روليت اللون' : 'اللون · ${inks[g['color']]}',
                style: const TextStyle(color: Colors.white),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    height: 113,
                    child: Transform.rotate(
                      angle: -.1,
                      child: ClubUnoCard(top),
                    ),
                  ),
                  const SizedBox(width: 32),
                  Semantics(
                    button: g['canDraw'],
                    child: InkWell(
                      onTap: g['canDraw'] && !g['roulette']
                          ? () => widget.play({'move': 'draw'})
                          : null,
                      child: SizedBox(
                        height: 113,
                        child: Transform.rotate(
                          angle: .12,
                          child: const ClubUnoCard('r0', back: true),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
            ],
          ),
        ),
        if (g['debt'] > 0)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xff502237),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'عقوبة السحب  +${g['debt']}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        const SizedBox(height: 12),
        const Text(
          'أوراقك',
          style: TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (hand.isNotEmpty)
          SizedBox(
            height: 99,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: hand.length,
              separatorBuilder: (_, i) => const SizedBox(width: 4),
              itemBuilder: (_, i) => Semantics(
                button: true,
                enabled: legal.contains(i),
                child: InkWell(
                  onTap: legal.contains(i)
                      ? () => setState(() {
                          card = i;
                          target = null;
                          color = null;
                        })
                      : null,
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: card == i ? 0 : 8,
                      bottom: card == i ? 8 : 0,
                    ),
                    child: ClubUnoCard(hand[i], selected: card == i),
                  ),
                ),
              ),
            ),
          ),
        if (needColor) ...[
          const Text('اختر اللون'),
          Wrap(
            spacing: 6,
            children: [
              for (final k in ['r', 'b', 'g', 'y'])
                ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: pigments[k], radius: 8),
                  label: Text(inks[k]!),
                  selected: color == k,
                  onSelected: (_) => setState(() => color = k),
                ),
            ],
          ),
        ],
        if (needTarget) ...[
          const Text('بادل يدك مع'),
          Wrap(
            spacing: 6,
            children: [
              for (var i = 0; i < widget.players.length; i++)
                if (i != widget.me && !g['out'][i])
                  ChoiceChip(
                    label: Text(widget.players[i]),
                    selected: target == i,
                    onSelected: (_) => setState(() => target = i),
                  ),
            ],
          ),
        ],
        if (card != null) ...[
          CheckboxListTile(
            value: uno,
            title: const Text('أنادي أونو مع هذه الورقة'),
            onChanged: (v) => setState(() => uno = v ?? false),
          ),
          FilledButton(
            onPressed:
                needColor && color == null || needTarget && target == null
                ? null
                : () => widget.play({
                    'move': 'card',
                    'card': card,
                    'target': target,
                    'color': color,
                    'uno': uno,
                  }),
            child: const Text('العب الورقة'),
          ),
        ],
        if (g['canDraw'] == true)
          OutlinedButton(
            onPressed: g['roulette'] && color == null
                ? null
                : () => widget.play({'move': 'draw', 'color': color}),
            child: Text(g['debt'] > 0 ? 'اسحب العقوبة' : 'اسحب من الرزمة'),
          ),
        for (final i in g['exposed'])
          if (g['winner'] == null && !g['out'][widget.me])
            TextButton(
              onPressed: () => widget.play({
                'move': i == widget.me ? 'call' : 'catch',
                'target': i,
              }),
              child: Text(
                i == widget.me ? 'أونو!' : 'أمسك ${widget.players[i]}',
              ),
            ),
        if ((g['log'] as List).isNotEmpty)
          ListTile(
            leading: const Icon(Icons.history),
            title: Text(
              '${widget.players[g['log'][0]['seat']]} · ${g['log'][0]['message']}',
            ),
          ),
      ],
    );
  }
}

class ClubUnoCard extends StatelessWidget {
  const ClubUnoCard(
    this.code, {
    super.key,
    this.selected = false,
    this.back = false,
  });
  final String code;
  final bool selected, back;
  @override
  Widget build(BuildContext context) {
    final wild = code.startsWith('w'),
        tone = back ? const Color(0xff141728) : pigments[code[0]]!;
    final label = back
        ? 'MAJLIS'
        : const {
                'skip': '⊘',
                'reverse': '⇄',
                'all': '↻',
                'discard': '≋',
                'wheel': '◉',
                'back4': '+4',
              }[code.substring(1)] ??
              cardLabel(code);
    return Semantics(
      image: true,
      label: back ? 'رزمة السحب' : '${inks[code[0]]} $label',
      child: AspectRatio(
        aspectRatio: .64,
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: selected ? clubLime : Colors.white,
            borderRadius: BorderRadius.circular(7),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: ColoredBox(
              color: tone,
              child: LayoutBuilder(
                builder: (_, box) {
                  final size = box.maxWidth;
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.rotate(
                        angle: .34,
                        child: Container(
                          width: size * .91,
                          height: box.maxHeight * .86,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.all(
                              Radius.elliptical(
                                size * .45,
                                box.maxHeight * .43,
                              ),
                            ),
                            color: back
                                ? pigments['r']
                                : wild
                                ? clubPanel
                                : Colors.white.withValues(alpha: .12),
                            gradient: wild && !back
                                ? SweepGradient(
                                    colors: [
                                      for (final k in [
                                        'r',
                                        'r',
                                        'b',
                                        'b',
                                        'g',
                                        'g',
                                        'y',
                                        'y',
                                      ])
                                        pigments[k]!,
                                    ],
                                    stops: const [
                                      0,
                                      .25,
                                      .25,
                                      .5,
                                      .5,
                                      .75,
                                      .75,
                                      1,
                                    ],
                                  )
                                : null,
                            border: Border.all(color: Colors.white, width: 1.6),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 2,
                        right: 3,
                        child: Text(
                          back ? '◆' : label,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: size * .14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: size * (label.length < 3 ? 0.54 : 0.27),
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 2,
                        left: 3,
                        child: RotatedBox(
                          quarterTurns: 2,
                          child: Text(
                            back ? '◆' : label,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: size * .14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
