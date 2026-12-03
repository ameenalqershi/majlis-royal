import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'native/network.dart';
import 'native/game.dart';
import 'ui/table.dart';
import 'ui/club.dart';
import 'ui/games.dart';

const bridge = MethodChannel('games.majlis/device');
final localHost = LocalHost();
final remote = RemoteTable();
Future<void>? starting;
Future<void> startHost() =>
    starting ??= localHost.start().onError<Object>((e, st) {
      starting = null;
      Error.throwWithStackTrace(e, st);
    });

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  startHost().catchError((_) {});
  runApp(const Majlis());
}

String message(Object e) => e is FormatException
    ? e.message
    : e is PlatformException
    ? e.message ?? 'تعذّر فتح الأداة'
    : 'تعذّر الاتصال بالمضيف. تأكد من اتصال الجهازين بالشبكة نفسها.';

class Majlis extends StatelessWidget {
  const Majlis({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'المجلس الملكي',
    debugShowCheckedModeBanner: false,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: clubViolet,
        primary: clubViolet,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: clubPaper,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: clubViolet,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: Color(0xffe6e2fc),
        height: 64,
      ),
      fontFamily: 'Tajawal',
      appBarTheme: const AppBarTheme(
        backgroundColor: clubPaper,
        centerTitle: false,
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontFamily: 'Alexandria',
          fontWeight: FontWeight.w700,
        ),
        titleLarge: TextStyle(fontFamily: 'Alexandria'),
      ),
    ),
    home: const Lounge(),
  );
}

class Lounge extends StatefulWidget {
  const Lounge({super.key});
  @override
  State<Lounge> createState() => _LoungeState();
}

class _LoungeState extends State<Lounge> {
  int index = 0;
  String name = '';
  Json? session;
  @override
  void initState() {
    super.initState();
    restore();
  }

  Future<void> restore() async {
    try {
      final saved = await bridge.invokeMethod<String>('read');
      if (saved != null && mounted) {
        final a = jsonDecode(saved);
        setState(() {
          name = a['name'] ?? '';
          session = a['session'];
        });
      }
    } on MissingPluginException {
      return;
    }
  }

  Future<void> save() async {
    try {
      await bridge.invokeMethod(
        'save',
        jsonEncode({'name': name, 'session': session}),
      );
    } on MissingPluginException {
      return;
    }
  }

  Future<void> openTable() async {
    if (session == null) return;
    final left = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TablePage(session: session!)),
    );
    if (left == true && mounted) {
      setState(() => session = null);
      await save();
    }
  }

  Future<void> entry(String kind) async {
    if (session != null) {
      await openTable();
      return;
    }
    final data = await Navigator.push<Json>(
      context,
      MaterialPageRoute(
        builder: (_) => Entry(kind: kind, initialName: name, host: startHost),
      ),
    );
    if (data == null || !mounted) return;
    setState(() {
      name = data.remove('name');
      session = data;
    });
    await save();
    if (mounted) await openTable();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'المجلس',
        style: TextStyle(fontFamily: 'Alexandria', fontWeight: FontWeight.bold),
      ),
      actions: const [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 22),
          child: Text(
            'MAJLIS.',
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontSize: 19,
              letterSpacing: 1,
              fontWeight: FontWeight.w900,
              color: clubInk,
            ),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              if (session != null)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.meeting_room_outlined),
                    title: const Text('العودة إلى طاولتي'),
                    subtitle: Text(session!['code']),
                    onTap: openTable,
                  ),
                ),
              if (index == 0) ...[
                Text(
                  'ليلة اللعب تبدأ هنا',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 14),
                for (final mercy in [false, true])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: GameTile(
                      mercy: mercy,
                      onTap: () => entry(mercy ? 'mercy' : 'jackaroo'),
                    ),
                  ),
              ],
              if (index == 1) ...[
                Text(
                  'انضم إلى الطاولة',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                const Text(
                  'اتصل بشبكة المضيف أو بنقطة الاتصال على هاتفه، ثم امسح رمز الدعوة أو الصق الرابط.',
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: () => entry('join'),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('فتح دعوة الطاولة'),
                ),
              ],
              if (index == 2) ...[
                Text(
                  'دليل المجلس',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                for (final item in const [
                  [
                    'الاستضافة على الهاتف',
                    'افتح نقطة اتصال أو اتصل مع ضيوفك بشبكة واي فاي واحدة. اختر اللعبة وعدد المقاعد ثم شارك رمز الطاولة. أبقِ المجلس مفتوحًا على هاتف المضيف.',
                  ],
                  [
                    'جاكارو',
                    'تشارك مع اللاعب المقابل لإدخال أحجار الفريق إلى الأمان. ينزل الآس والملك حجرًا، وتعود الأربعة للخلف. اختر ورقة لاستعراض حركاتها القانونية.',
                  ],
                  [
                    'أونو لا ترحم',
                    'طابق اللون أو الرمز، وراكم عقوبات السحب بورقة مساوية أو أعلى. يبدّل السبعة يدك مع لاعب، ويمرّر الصفر الأيدي باتجاه الدور. نادِ أونو عند بقاء ورقة. تخرج من الجولة عند بلوغ ٢٥ ورقة.',
                  ],
                ])
                  Card(
                    child: ExpansionTile(
                      title: Text(item.first),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(item.last),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: index,
      onDestinationSelected: (i) => setState(() => index = i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          label: 'الصالة',
        ),
        NavigationDestination(
          icon: Icon(Icons.qr_code_scanner),
          label: 'الانضمام',
        ),
        NavigationDestination(
          icon: Icon(Icons.menu_book_outlined),
          label: 'الدليل',
        ),
      ],
    ),
  );
}

class GameTile extends StatelessWidget {
  const GameTile({super.key, required this.mercy, required this.onTap});
  final bool mercy;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final title = mercy ? 'أونو لا ترحم' : 'جاكارو';
    return Semantics(
      button: true,
      label: 'العب ' + title,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        clipBehavior: Clip.antiAlias,
        color: mercy ? clubViolet : clubInk,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 174,
            child: Stack(
              children: [
                Positioned(
                  left: 14,
                  top: 11,
                  child: Text(
                    mercy ? 'NO MERCY' : 'JACKAROO',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.6,
                    ),
                  ),
                ),
                if (mercy) ...[
                  Positioned(
                    left: 14,
                    bottom: -8,
                    width: 65,
                    child: Transform.rotate(
                      angle: -.26,
                      child: const ClubUnoCard('r7'),
                    ),
                  ),
                  Positioned(
                    left: 64,
                    bottom: 9,
                    width: 64,
                    child: Transform.rotate(
                      angle: .12,
                      child: const ClubUnoCard('wd10'),
                    ),
                  ),
                ] else
                  Positioned(
                    left: -20,
                    bottom: -68,
                    width: 194,
                    height: 194,
                    child: Transform.rotate(
                      angle: -.22,
                      child: CustomPaint(
                        painter: BoardPainter(4, List.filled(16, -1), {}),
                      ),
                    ),
                  ),
                PositionedDirectional(
                  start: 18,
                  top: 34,
                  end: 120,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Alexandria',
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        mercy ? '٢ إلى ٦ لاعبين' : '٤ أو ٦ لاعبين',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                PositionedDirectional(
                  start: 18,
                  bottom: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: mercy ? Colors.white : clubLime,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'العب الآن',
                      style: TextStyle(
                        color: mercy ? clubViolet : clubInk,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Entry extends StatefulWidget {
  const Entry({
    super.key,
    required this.kind,
    required this.initialName,
    required this.host,
  });
  final String kind, initialName;
  final Future<void> Function() host;
  @override
  State<Entry> createState() => _EntryState();
}

class _EntryState extends State<Entry> {
  late final name = TextEditingController(text: widget.initialName);
  final link = TextEditingController();
  int cap = 4;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    name.dispose();
    link.dispose();
    super.dispose();
  }

  Future<void> scan(String mode) async {
    try {
      final value = await bridge.invokeMethod<String>(mode);
      if (value != null && mounted) link.text = value;
    } catch (e) {
      if (mounted) setState(() => error = message(e));
    }
  }

  Future<void> submit() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final n = name.text.trim();
      if (n.isEmpty || n.length > 24)
        invalid('اكتب اسمك بما بين حرف و٢٤ حرفًا');
      String origin = '';
      late Json data;
      if (widget.kind == 'join') {
        final uri = inviteUri(link.text);
        origin = uri.origin;
        data = await remote.send(origin, 'join', {
          'code': uri.queryParameters['room']!.toUpperCase(),
          'name': n,
        });
      } else {
        await widget.host();
        data = localHost.rooms.request('create', {
          'kind': widget.kind,
          'name': n,
          'capacity': cap,
        });
      }
      if (mounted)
        Navigator.pop(context, {...data, 'origin': origin, 'name': n});
    } catch (e) {
      if (mounted)
        setState(() {
          busy = false;
          error = message(e);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final join = widget.kind == 'join';
    return Scaffold(
      appBar: AppBar(
        title: const Text('المجلس'),
        actions: const [
          Padding(
            padding: EdgeInsets.all(14),
            child: Text('MAJLIS.', textDirection: TextDirection.ltr),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: FilledButton(
            onPressed: busy ? null : submit,
            child: Text(join ? 'انضم إلى الطاولة' : 'أنشئ الطاولة'),
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          children: [
            Text(
              join ? 'ادخل إلى اللعبة' : 'جهّز طاولتك',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: clubInk,
                borderRadius: BorderRadius.circular(18),
              ),
              child: join
                  ? TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: clubLime),
                      onPressed: () => scan('camera'),
                      icon: const Icon(Icons.qr_code_scanner, size: 36),
                      label: const Text('امسح رمز الطاولة'),
                    )
                  : Text(
                      widget.kind == 'mercy' ? 'أونو لا ترحم' : 'جاكارو',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
            TextField(
              controller: name,
              maxLength: 24,
              decoration: const InputDecoration(
                labelText: 'اسم اللاعب',
                border: OutlineInputBorder(),
              ),
            ),
            if (join) ...[
              TextField(
                controller: link,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'رابط الدعوة',
                  border: OutlineInputBorder(),
                ),
              ),
              Wrap(
                children: [
                  TextButton.icon(
                    onPressed: () => scan('camera'),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('تصوير الرمز'),
                  ),
                  TextButton.icon(
                    onPressed: () => scan('image'),
                    icon: const Icon(Icons.photo_outlined),
                    label: const Text('من الصور'),
                  ),
                ],
              ),
            ] else ...[
              const Text('عدد المقاعد'),
              Wrap(
                spacing: 8,
                children: [
                  for (final n
                      in widget.kind == 'mercy' ? [2, 3, 4, 5, 6] : [4, 6])
                    ChoiceChip(
                      label: Text('$n'),
                      selected: cap == n,
                      onSelected: (_) => setState(() => cap = n),
                    ),
                ],
              ),
            ],
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    );
  }
}
