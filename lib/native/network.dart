import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'rooms.dart';
import 'game.dart';

class LocalHost {
  final rooms = Rooms();
  HttpServer? server;
  Future<void> start() async {
    if (server != null) return;
    server = await HttpServer.bind(InternetAddress.anyIPv4, 8787);
    server!.listen(_serve);
  }

  Future<List<String>> addresses() async {
    final values = [
      for (final i in await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      ))
        for (final a in i.addresses)
          if (!a.isLoopback) 'http://${a.address}:8787',
    ];
    return values;
  }

  Future<void> _serve(HttpRequest req) async {
    final res = req.response;
    try {
      final path = req.uri.path;
      if (path.startsWith('/api/')) {
        if (req.method != 'POST' ||
            req.headers.contentType?.mimeType != 'application/json')
          invalid('طلب غير صالح');
        final data = <int>[];
        await for (final part in req.timeout(const Duration(seconds: 8))) {
          if (data.length + part.length > 4096) invalid('طلب طويل');
          data.addAll(part);
        }
        final a = jsonDecode(utf8.decode(data));
        if (a is! Json) invalid('طلب غير صالح');
        final result = path == '/api/network'
            ? {'urls': await addresses()}
            : rooms.request(path.substring(5), a);
        res.headers.contentType = ContentType.json;
        res.headers.set('Cache-Control', 'no-store');
        res.write(jsonEncode(result));
      } else {
        final file = path == '/' ? 'index.html' : path.substring(1);
        if (req.method != 'GET' ||
            !RegExp(r'^(assets/)?[a-zA-Z0-9._-]+$').hasMatch(file) ||
            file.contains('..'))
          invalid('مسار غير صالح');
        final bytes = await rootBundle.load('guest/$file');
        final ext = file.split('.').last;
        res.headers.set(
          'Content-Type',
          {
                'js': 'application/javascript',
                'css': 'text/css',
                'html': 'text/html; charset=utf-8',
                'jpg': 'image/jpeg',
                'webp': 'image/webp',
                'png': 'image/png',
                'ttf': 'font/ttf',
              }[ext] ??
              'application/octet-stream',
        );
        res.add(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        );
      }
    } catch (e) {
      res.statusCode = 400;
      res.headers.contentType = ContentType.json;
      res.write(
        jsonEncode({
          'error': e is FormatException ? e.message : 'تعذّر تنفيذ الطلب',
        }),
      );
    } finally {
      await res.close();
    }
  }
}

class RemoteTable {
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 5)
    ..findProxy = (_) => 'DIRECT';
  Future<Json> send(String origin, String action, Json payload) async {
    final req = await client.postUrl(Uri.parse('$origin/api/$action'));
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode(payload));
    final res = await req.close().timeout(const Duration(seconds: 7));
    final result =
        jsonDecode(
              await res
                  .transform(utf8.decoder)
                  .join()
                  .timeout(const Duration(seconds: 7)),
            )
            as Json;
    if (res.statusCode != 200 || result.containsKey('error'))
      invalid(result['error'] ?? 'تعذّر الاتصال');
    return result;
  }
}

Uri inviteUri(String text) {
  final uri = Uri.tryParse(text.trim()), host = uri?.host ?? '';
  final ip = InternetAddress.tryParse(host);
  final local =
      ip != null &&
      (ip.isLoopback ||
          RegExp(
            r'^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)',
          ).hasMatch(host));
  if (uri == null ||
      !['http', 'https'].contains(uri.scheme) ||
      !(local || host.endsWith('.local') || host == 'localhost') ||
      uri.userInfo.isNotEmpty ||
      !RegExp(r'^[a-fA-F0-9]{6}$').hasMatch(uri.queryParameters['room'] ?? ''))
    invalid('أدخل رابط دعوة مجلس من الشبكة المحلية');
  return uri;
}
