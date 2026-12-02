import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr/qr.dart';
import '../main.dart' show bridge, emerald, localHost, remote, message;
import '../native/game.dart';
import 'games.dart';

class TablePage extends StatefulWidget {
  const TablePage({super.key, required this.session});
  final Json session;
  @override
  State<TablePage> createState() => _TablePageState();
}

class _TablePageState extends State<TablePage> {
  Json? state;
  Timer? timer;
  bool pending = false;
  String? error, address;
  List<String> addresses = [];
  Json get auth => {
    'code': widget.session['code'],
    'token': widget.session['token'],
  };
  bool get hosting => widget.session['origin'] == '';
  Future<Json> send(String action, Json data) async => hosting
      ? localHost.rooms.request(action, {...auth, ...data})
      : await remote.send(widget.session['origin'], action, {...auth, ...data});
  @override
  void initState() {
    super.initState();
    refresh();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => refresh());
    if (hosting) interfaces();
  }

  Future<void> interfaces() async {
    try {
      final list = await localHost.addresses();
      if (mounted)
        setState(() {
          addresses = list;
          address = list.contains(address) ? address : list.firstOrNull;
        });
    } catch (_) {}
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> refresh() async {
    if (pending) return;
    pending = true;
    try {
      final s = await send('state', {});
      if (mounted &&
          ((state == null || s['rev'] > state!['rev']) || error != null))
        setState(() {
          state = s;
          error = null;
        });
    } catch (e) {
      if (mounted && error != message(e)) setState(() => error = message(e));
    } finally {
      pending = false;
    }
  }

  bool acting = false;
  Future<void> action(String kind, [Json args = const {}]) async {
    if (acting) return;
    setState(() => acting = true);
    try {
      final s = await send(kind, {'rev': state?['rev'], ...args});
      if (mounted)
        setState(() {
          if (state == null || s['rev'] >= state!['rev']) state = s;
          error = null;
        });
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message(e))));
    } finally {
      if (mounted) setState(() => acting = false);
    }
  }

  Future<void> leave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(hosting ? 'إنهاء الطاولة للجميع؟' : 'مغادرة الطاولة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('البقاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await send('leave', {});
    } catch (e) {
      if (error == null) {
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(message(e))));
        return;
      }
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final s = state,
        g = s?['game'] as Json?,
        players = (s?['players'] as List?) ?? [],
        me = s?['seat'],
        mercy = s?['kind'] == 'mercy';
    final url = address == null
        ? null
        : '$address/?room=' + widget.session['code'];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          s == null
              ? 'الطاولة'
              : mercy
              ? 'أونو لا ترحم'
              : 'جاكارو',
        ),
        actions: [
          IconButton(
            onPressed: leave,
            tooltip: 'مغادرة الطاولة',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (error != null)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.wifi_off),
                      title: Text(error!),
                      trailing: IconButton(
                        onPressed: refresh,
                        icon: const Icon(Icons.refresh),
                      ),
                    ),
                  ),
                if (s == null && error == null)
                  const Center(child: CircularProgressIndicator()),
                if (s != null && g == null) ...[
                  Text(
                    'مقاعد الطاولة',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text('رمز المجلس  ' + s['code']),
                  const SizedBox(height: 12),
                  for (var i = 0; i < s['capacity']; i++)
                    ListTile(
                      leading: CircleAvatar(child: Text('${i + 1}')),
                      title: Text(
                        i < players.length ? players[i] : 'مقعد شاغر',
                      ),
                      trailing: Text(
                        i == 0
                            ? 'المضيف'
                            : i == me
                            ? 'أنت'
                            : '',
                      ),
                    ),
                  if (hosting) ...[
                    FilledButton(
                      onPressed: players.length == s['capacity'] && !acting
                          ? () => action('start')
                          : null,
                      child: const Text('ابدأ اللعب'),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          children: [
                            Text(
                              'دعوة اللاعبين',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            if (url == null)
                              TextButton(
                                onPressed: interfaces,
                                child: const Text(
                                  'اتصل بالشبكة ثم حدّث عنوان الطاولة',
                                ),
                              )
                            else ...[
                              const SizedBox(height: 12),
                              ColoredBox(
                                color: Colors.white,
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: CustomPaint(
                                    size: const Size.square(156),
                                    painter: InviteCode(url),
                                  ),
                                ),
                              ),
                              if (addresses.length > 1)
                                DropdownButton<String>(
                                  value: address,
                                  items: [
                                    for (final ip in addresses)
                                      DropdownMenuItem(
                                        value: ip,
                                        child: Text(ip),
                                      ),
                                  ],
                                  onChanged: (v) => setState(() => address = v),
                                ),
                              SelectableText(
                                url,
                                textDirection: TextDirection.ltr,
                              ),
                              Wrap(
                                children: [
                                  TextButton.icon(
                                    onPressed: () => Clipboard.setData(
                                      ClipboardData(text: url),
                                    ),
                                    icon: const Icon(Icons.copy),
                                    label: const Text('نسخ'),
                                  ),
                                  TextButton.icon(
                                    onPressed: () =>
                                        bridge.invokeMethod('share', url),
                                    icon: const Icon(Icons.share),
                                    label: const Text('مشاركة'),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ] else
                    const Center(
                      child: Text('بانتظار اكتمال المقاعد وبدء المضيف للجولة'),
                    ),
                ],
                if (g != null) ...[
                  if (g['winner'] != null)
                    Card(
                      color: const Color(0xffe6d5aa),
                      child: ListTile(
                        leading: const Icon(Icons.emoji_events),
                        title: Text(
                          mercy
                              ? 'فاز ${players[g['winner']]}'
                              : 'فاز فريق ${players[g['winner']]} و${players[g['winner'] + players.length ~/ 2]}',
                        ),
                        trailing: hosting
                            ? TextButton(
                                onPressed: () => action('start'),
                                child: const Text('جولة جديدة'),
                              )
                            : null,
                      ),
                    )
                  else
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.adjust, color: emerald),
                      title: Text(
                        g['turn'] == me
                            ? 'دورك الآن'
                            : 'دور ${players[g['turn']]}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  if (mercy)
                    MercyPane(
                      key: ValueKey(s!['rev']),
                      g: g,
                      me: me,
                      players: players,
                      play: (a) => action('play', a),
                    )
                  else
                    JackPane(
                      key: ValueKey(s!['rev']),
                      g: g,
                      me: me,
                      players: players,
                      play: (a) => action('play', a),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class InviteCode extends CustomPainter {
  InviteCode(String url)
    : qr = QrImage(
        QrCode.fromData(data: url, errorCorrectLevel: QrErrorCorrectLevel.M),
      );
  final QrImage qr;
  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / (qr.moduleCount + 8),
        p = Paint()
          ..color = Colors.black
          ..isAntiAlias = false;
    for (var y = 0; y < qr.moduleCount; y++) {
      for (var x = 0; x < qr.moduleCount; x++) {
        if (qr.isDark(y, x))
          canvas.drawRect(
            Rect.fromLTWH((x + 4) * step, (y + 4) * step, step, step),
            p,
          );
      }
    }
  }

  @override
  bool shouldRepaint(InviteCode old) => true;
}
