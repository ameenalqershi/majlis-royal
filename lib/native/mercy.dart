import 'game.dart';

class Mercy implements TableGame {
  final int seats;
  final pile = <String>[], discard = <String>[], reserve = <String>[];
  late List<List<String>> hands;
  late List<bool> out;
  late String color;
  int turn = 0, direction = 1, debt = 0, floor = 0;
  bool roulette = false;
  int? forced;
  @override
  int? winner;
  List<int> exposed = [];
  final log = <Json>[];
  static const values = {'d2': 2, 'd4': 4, 'back4': 4, 'd6': 6, 'd10': 10};
  static const colors = ['r', 'b', 'g', 'y'];
  Mercy(this.seats) {
    for (final c in colors) {
      for (var n = 0; n < 10; n++) {
        pile.addAll(['$c$n', '$c$n']);
      }
      for (final e in {
        'skip': 3,
        'reverse': 3,
        'd2': 3,
        'discard': 3,
        'all': 2,
        'd4': 2,
      }.entries) {
        pile.addAll(List.filled(e.value, c + e.key));
      }
    }
    for (final e in {'back4': 8, 'wheel': 8, 'd6': 4, 'd10': 4}.entries) {
      pile.addAll(List.filled(e.value, 'w${e.key}'));
    }
    pile.shuffle();
    hands = List.generate(
      seats,
      (_) => List.generate(7, (_) => pile.removeLast()),
    );
    do {
      discard.add(pile.removeLast());
    } while (int.tryParse(discard.last.substring(1)) == null);
    color = discard.last[0];
    out = List.filled(seats, false);
  }
  int advance(int s) {
    do {
      s = (s + direction) % seats;
    } while (out[s]);
    return s;
  }

  void event(int seat, String msg) {
    log.insert(0, {'seat': seat, 'message': msg});
    if (log.length > 6) log.removeLast();
  }

  bool legal(int s, int i) {
    if (s != turn ||
        out[s] ||
        winner != null ||
        roulette ||
        (forced != null && i != forced))
      return false;
    final c = hands[s][i], r = c.substring(1);
    return debt > 0
        ? (values[r] ?? 0) >= floor
        : c[0] == 'w' || c[0] == color || r == discard.last.substring(1);
  }

  String drawOne(int s) {
    if (pile.isEmpty) {
      final top = discard.removeLast();
      pile.addAll([...discard, ...reserve]);
      pile.shuffle();
      discard
        ..clear()
        ..add(top);
      reserve.clear();
    }
    final c = pile.removeLast();
    hands[s].add(c);
    if (hands[s].length >= 25) {
      reserve.addAll(hands[s]);
      hands[s] = [];
      out[s] = true;
      event(s, 'خرج عند بلوغ ٢٥ ورقة');
      if (out.where((e) => !e).length == 1) winner = out.indexOf(false);
    }
    return c;
  }

  @override
  Json view(int s) {
    final playable = [
      for (var i = 0; i < hands[s].length; i++)
        if (legal(s, i)) i,
    ];
    return {
      'turn': turn,
      'winner': winner,
      'top': discard.last,
      'color': color,
      'direction': direction,
      'debt': debt,
      'floor': floor,
      'roulette': roulette,
      'hand': hands[s],
      'counts': hands.map((h) => h.length).toList(),
      'out': out,
      'exposed': exposed,
      'log': log,
      'playable': playable,
      'forced': s == turn && forced != null,
      'canDraw': s == turn && winner == null && (playable.isEmpty || debt > 0),
    };
  }

  @override
  void play(int s, Json a) {
    if (winner != null || out[s]) invalid('انتهت الجولة لهذا المقعد');
    final move = a['move'], target = a['target'], ink = a['color'];
    if (move == 'call' || move == 'catch') {
      final i = move == 'call' ? s : target;
      if (!exposed.contains(i) || (move == 'catch' && i == s))
        invalid('انتهت فرصة النداء');
      exposed.remove(i);
      if (move == 'call') {
        event(s, 'نادى أونو');
      } else {
        drawOne(i);
        drawOne(i);
        event(i, 'سحب ورقتين لفوات النداء');
      }
      return;
    }
    if (s != turn) invalid('انتظر دورك');
    if (move == 'draw') {
      if (roulette && !colors.contains(ink)) invalid('اختر لون الروليت');
      if (view(s)['canDraw'] != true) invalid('لديك ورقة صالحة');
      exposed = [];
      var n = 0;
      if (roulette || debt > 0) {
        if (roulette) {
          color = ink;
          do {
            n++;
            if (drawOne(s)[0] == ink) break;
          } while (!out[s]);
        } else {
          while (n < debt && !out[s]) {
            drawOne(s);
            n++;
          }
        }
        roulette = false;
        debt = floor = 0;
        turn = advance(s);
      } else {
        do {
          drawOne(s);
          n++;
        } while (!out[s] && !legal(s, hands[s].length - 1));
        if (out[s]) {
          turn = advance(s);
        } else {
          forced = hands[s].length - 1;
        }
      }
      event(s, 'سحب $n ورقة');
      return;
    }
    final i = a['card'];
    if (move != 'card' ||
        i is! int ||
        i < 0 ||
        i >= hands[s].length ||
        !legal(s, i))
      invalid('ورقة غير متاحة');
    final c = hands[s][i],
        r = c.substring(1),
        wild = c[0] == 'w',
        last = hands[s].length == 1;
    if (!last && wild && r != 'wheel' && !colors.contains(ink))
      invalid('اختر اللون التالي');
    if (!last &&
        r == '7' &&
        (target is! int ||
            target < 0 ||
            target >= seats ||
            target == s ||
            out[target]))
      invalid('اختر لاعبًا للمبادلة');
    final counts = hands.map((h) => h.length).toList();
    forced = null;
    exposed = [];
    hands[s].removeAt(i);
    if (r == 'discard') {
      discard.addAll(hands[s].where((x) => x[0] == c[0]));
      hands[s].removeWhere((x) => x[0] == c[0]);
    }
    discard.add(c);
    color = wild ? (colors.contains(ink) ? ink : color) : c[0];
    event(s, '${cardLabel(c)} · ${inks[c[0]]}');
    if (hands[s].isEmpty) {
      winner = s;
      return;
    }
    if (r == 'reverse' || r == 'back4') direction *= -1;
    final next = advance(s);
    turn = r == 'skip' ? advance(next) : next;
    if (r == 'all' || ((r == 'reverse' || r == 'back4') && advance(next) == s))
      turn = s;
    if (values.containsKey(r)) {
      floor = values[r]!;
      debt += floor;
    }
    if (r == 'wheel') roulette = true;
    if (r == '7') {
      final h = hands[s];
      hands[s] = hands[target];
      hands[target] = h;
    }
    if (r == '0') {
      final old = List.of(hands);
      for (var j = 0; j < seats; j++) {
        if (!out[j]) hands[advance(j)] = old[j];
      }
    }
    exposed = [
      for (var j = 0; j < seats; j++)
        if (hands[j].length == 1 && (counts[j] != 1 || j == s)) j,
    ];
    if (a['uno'] == true && exposed.remove(s)) event(s, 'نادى أونو');
  }
}
