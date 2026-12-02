import 'game.dart';

class Jackaroo implements TableGame {
  final int seats;
  late List<int> board;
  List<String> deck = [];
  late List<List<String>> hands;
  int turn = 0, round = 0;
  @override
  int? winner;
  Json? last;
  Jackaroo(this.seats) {
    board = List.filled(seats * 4, -1);
    deal();
  }
  int get length => 18 * seats;
  void deal() {
    if (deck.length < seats * 4) {
      deck = [
        for (int d = 0; d < (seats == 6 ? 2 : 1); d++)
          for (final s in ['♠', '♥', '♣', '♦'])
            for (final r in 'A 2 3 4 5 6 7 8 9 10 J Q K'.split(' ')) r + s,
      ]..shuffle();
    }
    final n = deck.length ~/ seats == 5 ? 5 : 4;
    hands = List.generate(
      seats,
      (_) => List.generate(n, (_) => deck.removeLast()),
    );
    turn = round++ % seats;
  }

  int tile(int id, int p) => p < 0
      ? -1
      : p >= length
      ? p + 4 * (id ~/ 4)
      : (id ~/ 4 * 18 + p) % length;
  bool done(int s) => board.skip(s * 4).take(4).every((p) => p >= length);
  int partner(int s) => (s + seats ~/ 2) % seats;
  List<int>? step(List<int> b, int id, int count, {bool foreign = false}) {
    var p = b[id];
    if (p < 0 || (count < 0 && p >= length)) return null;
    final next = List.of(b);
    for (var i = 1; i <= count.abs(); i++) {
      p += count.sign;
      if (p < 0) p += length;
      if (foreign && p == length) p = 0;
      if (p > length + 3) return null;
      for (var j = 0; j < b.length; j++) {
        if (j == id || tile(j, next[j]) != tile(id, p)) continue;
        if (next[j] == 0 || j ~/ 4 == id ~/ 4 || p >= length) return null;
        if (i == count.abs()) next[j] = -1;
      }
    }
    next[id] = p;
    return next;
  }

  List<Json> options(String card) {
    final rank = card.substring(0, card.length - 1),
        own = done(turn) ? partner(turn) : turn;
    final mine = List.generate(4, (i) => own * 4 + i), result = <Json>[];
    String name(int i) => '${gems[i ~/ 4]} ${i % 4 + 1}';
    void add(String label, List<int>? b, List<int> pieces) {
      if (b != null)
        result.add({
          'label': label,
          'board': b,
          'pieces': pieces,
          'targets': [for (final id in pieces) b[id]],
        });
    }

    if (rank == 'A' || rank == 'K') {
      final id = mine.where((i) => board[i] < 0).firstOrNull;
      final occupied = List.generate(
        board.length,
        (i) => i,
      ).where((i) => tile(i, board[i]) == own * 18).firstOrNull;
      if (id != null && (occupied == null || occupied ~/ 4 != own)) {
        final b = List.of(board);
        if (occupied != null) b[occupied] = -1;
        b[id] = 0;
        add('إنزال ${name(id)}', b, [id]);
      }
    }
    for (final id in mine) {
      if (board[id] < 0) continue;
      if (rank == 'J') {
        if (board[id] == 0 || board[id] >= length) continue;
        for (var j = 0; j < board.length; j++) {
          if (j ~/ 4 == own || board[j] <= 0 || board[j] >= length) continue;
          final b = List.of(board);
          b[id] = (tile(j, b[j]) - id ~/ 4 * 18) % length;
          b[j] = (tile(id, board[id]) - j ~/ 4 * 18) % length;
          add('مبادلة ${name(id)} مع ${name(j)}', b, [id, j]);
        }
        continue;
      }
      for (final n
          in rank == 'A'
              ? [1, 11]
              : [
                  {'K': 13, 'Q': 12, '4': -4}[rank] ?? int.parse(rank),
                ]) {
        add('${name(id)} · $n', step(board, id, n), [id]);
      }
      if (rank == '7') {
        for (var n = 1; n < 7; n++) {
          final mid = step(board, id, n);
          if (mid == null) continue;
          for (final j in mine) {
            if (j != id)
              add(
                '${name(id)} +$n، ${name(j)} +${7 - n}',
                step(mid, j, 7 - n),
                [id, j],
              );
          }
        }
      }
    }
    if (rank == '5') {
      for (var i = 0; i < board.length; i++) {
        if (i ~/ 4 != own && board[i] > 0 && board[i] < length)
          add('${name(i)} · 5', step(board, i, 5, foreign: true), [i]);
      }
    }
    return result;
  }

  List<List<Json>> choices() {
    final all = hands[turn].map(options).toList();
    if (all.any((m) => m.isNotEmpty)) return all;
    return [
      for (final _ in all)
        [
          {
            'label': 'حرق الورقة',
            'pieces': <int>[],
            'targets': <int>[],
            'board': board,
          },
        ],
    ];
  }

  @override
  Json view(int seat) => {
    'board': board,
    'turn': turn,
    'round': round,
    'last': last,
    'winner': winner,
    'hand': hands[seat],
    'counts': hands.map((h) => h.length).toList(),
    'moves': turn == seat && winner == null
        ? [
            for (final moves in choices())
              [
                for (final m in moves)
                  {
                    'label': m['label'],
                    'pieces': m['pieces'],
                    'targets': m['targets'],
                  },
              ],
          ]
        : [],
  };
  @override
  void play(int seat, Json input) {
    if (winner != null || seat != turn) invalid('انتظر دورك');
    final all = choices(), i = input['card'], j = input['move'];
    if (i is! int ||
        j is! int ||
        i < 0 ||
        i >= all.length ||
        j < 0 ||
        j >= all[i].length)
      invalid('حركة غير متاحة');
    final m = all[i][j];
    board = m['board'];
    last = {'seat': seat, 'card': hands[seat].removeAt(i), 'label': m['label']};
    if (done(seat) && done(partner(seat))) {
      winner = seat % (seats ~/ 2);
    } else if (hands.every((h) => h.isEmpty)) {
      deal();
    } else {
      turn = (turn + 1) % seats;
    }
  }
}
