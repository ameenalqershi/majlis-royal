import 'dart:math';
import '../lib/native/game.dart';
import '../lib/native/rooms.dart';

void check(bool ok, String detail) {
  if (!ok) throw StateError(detail);
}

void main() {
  final rng = Random(902), rooms = Rooms();
  for (final kind in ['mercy', 'jackaroo']) {
    for (final capacity in kind == 'mercy' ? [2, 3, 4, 5, 6] : [4, 6]) {
      final host = rooms.request('create', {
        'kind': kind,
        'capacity': capacity,
        'name': 'مضيف',
      });
      final seats = [
        host,
        for (var i = 1; i < capacity; i++)
          rooms.request('join', {'code': host['code'], 'name': 'ضيف $i'}),
      ];
      var state = rooms.request('start', host);
      var turns = 0;
      while (state['game']['winner'] == null && turns++ < 20000) {
        final current = state['game']['turn'] as int;
        final s = rooms.request('state', seats[current]), g = s['game'] as Json;
        final action = <String, dynamic>{...seats[current], 'rev': s['rev']};
        if (kind == 'mercy') {
          final legal = g['playable'] as List;
          action['move'] = legal.isEmpty ? 'draw' : 'card';
          action['color'] = 'r';
          action['uno'] = true;
          if (legal.isNotEmpty) {
            action['card'] = legal[rng.nextInt(legal.length)];
            action['target'] = [
              for (var i = 0; i < capacity; i++)
                if (i != current && !g['out'][i]) i,
            ].first;
          }
        } else {
          final moves = g['moves'] as List;
          final cards = [
            for (var i = 0; i < moves.length; i++)
              if (moves[i].isNotEmpty) i,
          ];
          final card = cards[rng.nextInt(cards.length)];
          action['card'] = card;
          action['move'] = rng.nextInt(moves[card].length);
        }
        state = rooms.request('play', action);
        check(state['rev'] == s['rev'] + 1, 'revision');
      }
      check(state['game']['winner'] != null, 'game did not finish');
      rooms.request('start', host);
      rooms.request('leave', host);
      print('$kind · $capacity seats · $turns turns');
    }
  }
}
