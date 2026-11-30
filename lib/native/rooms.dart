import 'dart:math';
import 'game.dart';
import 'jackaroo.dart';
import 'mercy.dart';

class Room {
  Room(this.kind, this.capacity);
  final String kind;
  final int capacity;
  final players = <String>[], tokens = <String>[];
  int rev = 0;
  TableGame? game;
  DateTime used = DateTime.now();
}

class Rooms {
  final tables = <String, Room>{};
  final random = Random.secure();
  String id(int bytes) => List.generate(
    bytes,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  String name(Json a) {
    final n = a['name'];
    if (n is! String || n.trim().isEmpty || n.trim().length > 24)
      invalid('أدخل اسمًا من ١ إلى ٢٤ حرفًا');
    return n.trim();
  }

  Json enter(Room r, String code, String n) {
    final t = id(24);
    r.players.add(n);
    r.tokens.add(t);
    return {'code': code, 'token': t};
  }

  Json request(String action, Json a) {
    final now = DateTime.now();
    tables.removeWhere((_, r) => now.difference(r.used).inHours >= 24);
    if (action == 'create') {
      final n = name(a),
          kind = a['kind'] ?? 'jackaroo',
          cap = a['capacity'] ?? 4;
      if (tables.length >= 100) invalid('اكتمل عدد الطاولات');
      if (!['jackaroo', 'mercy'].contains(kind) ||
          cap is! int ||
          (kind == 'jackaroo' ? ![4, 6].contains(cap) : (cap < 2 || cap > 6)))
        invalid('إعداد طاولة غير صالح');
      var code = id(3).toUpperCase();
      while (tables.containsKey(code)) {
        code = id(3).toUpperCase();
      }
      final r = Room(kind, cap);
      tables[code] = r;
      return enter(r, code, n);
    }
    final code = a['code'], r = tables[code];
    if (r == null) invalid('تعذّر العثور على هذه الطاولة');
    if (action == 'join') {
      final n = name(a);
      if (r.players.length >= r.capacity || r.game != null)
        invalid('اكتملت مقاعد الطاولة');
      r.used = now;
      r.rev++;
      return enter(r, code, n);
    }
    final seat = r.tokens.indexWhere((t) => t == a['token']);
    if (seat < 0) invalid('انتهت جلسة المقعد');
    r.used = now;
    switch (action) {
      case 'state':
        break;
      case 'leave':
        if (seat == 0) {
          tables.remove(code);
        } else {
          if (r.game != null && r.game!.winner == null)
            invalid('ينهي المضيف الطاولة أثناء اللعب');
          r.tokens.removeAt(seat);
          r.players.removeAt(seat);
          r.game = null;
          r.rev++;
        }
        return {'left': true};
      case 'start':
        if (seat != 0 ||
            r.players.length != r.capacity ||
            (r.game != null && r.game!.winner == null))
          invalid('يبدأ المضيف بعد اكتمال المقاعد');
        r.game = r.kind == 'mercy' ? Mercy(r.capacity) : Jackaroo(r.capacity);
        r.rev++;
      case 'play':
        if (r.game == null || r.rev != a['rev'])
          invalid('تغيّرت الطاولة، أعد اختيار الحركة');
        r.game!.play(seat, a);
        r.rev++;
      default:
        invalid('طلب غير معروف');
    }
    return {
      'code': code,
      'capacity': r.capacity,
      'kind': r.kind,
      'rev': r.rev,
      'seat': seat,
      'players': r.players,
      'game': r.game?.view(seat),
    };
  }
}
