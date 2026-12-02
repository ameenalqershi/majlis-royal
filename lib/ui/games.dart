import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../native/game.dart';

const stones = [
  Color(0xff258c63),
  Color(0xffb33548),
  Color(0xff217eab),
  Color(0xffc88d24),
  Color(0xff8953b5),
  Color(0xffd96941),
];
const pigments = {
  'r': Color(0xffb23542),
  'b': Color(0xff215c9b),
  'g': Color(0xff23684c),
  'y': Color(0xff926313),
  'w': Color(0xff51335d),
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
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: AspectRatio(
            aspectRatio: 1,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('guest/marble.webp', fit: BoxFit.cover),
                LayoutBuilder(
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
                              nearby[(nearby.indexOf(move) + 1) %
                                  nearby.length],
                        );
                    },
                    child: CustomPaint(painter: boardPainter),
                  ),
                ),
              ],
            ),
          ),
        ),
        Wrap(
          spacing: 12,
          children: [
            for (var i = 0; i < widget.players.length; i++)
              Chip(
                avatar: CircleAvatar(
                  backgroundColor: stones[i],
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                label: Text(
                  widget.players[i] + (i == widget.me ? ' · أنت' : ''),
                ),
              ),
          ],
        ),
        if (g['last'] != null)
          Text(
            '${widget.players[g['last']['seat']]} · ${g['last']['card']} · ${g['last']['label']}',
          ),
        const Divider(),
        Text('أوراقك', style: Theme.of(context).textTheme.titleLarge),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < hand.length; i++)
              PlayableCard(
                text: hand[i],
                color: '♥♦'.contains(hand[i].substring(hand[i].length - 1))
                    ? pigments['r']!
                    : const Color(0xff253b32),
                enabled: i < moves.length && (moves[i] as List).isNotEmpty,
                selected: card == i,
                onTap: () => setState(() {
                  card = i;
                  move = 0;
                }),
              ),
          ],
        ),
        if (opts.isNotEmpty) ...[
          DropdownButton<int>(
            isExpanded: true,
            value: move,
            items: [
              for (var i = 0; i < opts.length; i++)
                DropdownMenuItem(value: i, child: Text(opts[i]['label'])),
            ],
            onChanged: (v) => setState(() => move = v ?? 0),
          ),
          FilledButton(
            onPressed: () => widget.play({'card': card, 'move': move}),
            child: Text(
              opts[move]['label'] == 'حرق الورقة'
                  ? 'احرق الورقة'
                  : 'نفّذ الحركة',
            ),
          ),
        ],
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
    final edge = Path()..moveTo(track(0).dx, track(0).dy);
    for (var i = 1; i < 18 * seats; i++) {
      edge.lineTo(track(i).dx, track(i).dy);
    }
    edge.close();
    c.drawPath(
      edge,
      p
        ..color = const Color(0xff645134)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    p.style = PaintingStyle.fill;
    void hole(Offset o, Color tone) {
      c.drawCircle(o, 9, p..color = const Color(0xffd3bd8f));
      c.drawCircle(o, 7, p..color = tone);
    }

    for (var i = 0; i < 18 * seats; i++) {
      hole(track(i), i % 18 == 0 ? stones[i ~/ 18] : const Color(0xff342e25));
    }
    for (var s = 0; s < seats; s++) {
      for (var j = 0; j < 4; j++) {
        hole(safe(s, j), stones[s]);
        hole(home(s, j), stones[s]);
      }
    }
    const center = Offset(400, 400);
    c.drawCircle(center, 65, p..color = const Color(0xff17483a));
    c.drawCircle(
      center,
      60,
      p
        ..color = const Color(0xffd0b77f)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    p.style = PaintingStyle.fill;
    void label(String t, Offset o, double sz) {
      final tp = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Tajawal',
            fontSize: sz,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
    }

    label('مجلس', center, 36);
    for (var id = 0; id < board.length; id++) {
      final o = pos(id, board[id]);
      c.drawCircle(o + const Offset(1, 2), 12, p..color = Colors.black54);
      c.drawCircle(o, 12, p..color = const Color(0xffebd5a5));
      c.drawCircle(o, 10, p..color = stones[id ~/ 4]);
      label('${id % 4 + 1}', o, 16);
    }
    final ids = option['pieces'] ?? [], targets = option['targets'] ?? [];
    for (var i = 0; i < ids.length; i++) {
      c.drawCircle(
        pos(ids[i], targets[i]),
        14,
        p
          ..color = Colors.amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
  }

  @override
  bool shouldRepaint(BoardPainter old) => true;
}

class PlayableCard extends StatelessWidget {
  const PlayableCard({
    super.key,
    required this.text,
    required this.color,
    this.onTap,
    this.enabled = true,
    this.selected = false,
  });
  final String text;
  final Color color;
  final VoidCallback? onTap;
  final bool enabled, selected;
  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    selected: selected,
    enabled: enabled,
    label: text,
    child: Opacity(
      opacity: enabled ? 1 : .64,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: enabled ? onTap : null,
          child: Ink(
            width: 68,
            height: 92,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Color.lerp(color, Colors.white, .2)!,
                  color,
                  Color.lerp(color, Colors.black, .3)!,
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? Colors.amber : Colors.white70,
                width: selected ? 4 : 1,
              ),
            ),
            child: Center(
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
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
        Wrap(
          spacing: 6,
          children: [
            for (var i = 0; i < widget.players.length; i++)
              Chip(
                label: Text(
                  '${widget.players[i]} · ${g['out'][i] ? 'خرج' : g['counts'][i]}',
                ),
              ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              colors: [Color(0xff173e35), Color(0xff101f21)],
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              PlayableCard(text: cardLabel(top), color: pigments[top[0]]!),
              Column(
                children: [
                  Text(
                    'اللون · ${inks[g['color']]}',
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  Text(
                    g['direction'] == 1
                        ? 'مع عقارب الساعة'
                        : 'عكس عقارب الساعة',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  if (g['debt'] > 0 || g['roulette'] == true)
                    Text(
                      g['roulette'] ? 'روليت اللون' : 'عقوبة +${g['debt']}',
                      style: const TextStyle(color: Colors.amber),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text('أوراقك', style: Theme.of(context).textTheme.titleLarge),
        Wrap(
          spacing: 5,
          runSpacing: 6,
          children: [
            for (var i = 0; i < hand.length; i++)
              PlayableCard(
                text: cardLabel(hand[i]),
                color: pigments[hand[i][0]]!,
                selected: card == i,
                enabled: legal.contains(i),
                onTap: () => setState(() {
                  card = i;
                  target = null;
                  color = null;
                }),
              ),
          ],
        ),
        if (needColor) ...[
          const Text('اختر اللون'),
          Wrap(
            spacing: 6,
            children: [
              for (final k in ['r', 'b', 'g', 'y'])
                ChoiceChip(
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
