import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:local_maxxer/barrel.dart';

/// Reads web pages as text, without running their scripts.
final class HttpWebRepository implements WebRepository {
  static const _maxBytes = 3 << 20;
  static const _maxText = 12000;
  static const _maxLinks = 60;
  static const _timeout = Duration(seconds: 20);

  final _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10)
    ..userAgent = 'Mozilla/5.0 (compatible; text reader)';

  final _history = <WebPage>[];

  /// How far the current page has been read.
  var _offset = 0;

  @override
  Future<ToolOutput> run(String name, Map<String, Object?> args) async {
    String text(String key) => '${args[key] ?? ''}'.trim();
    try {
      return switch (name == 'browser' ? text('action') : name) {
        'search' || 'web_search' => await _search(text('query')),
        'open' || 'newtab' || 'web_fetch' => await _open(text('url')),
        'read' => _read(),
        'scroll' => _scroll(isUp: text('text') == 'up'),
        'find' => _find(text('text')),
        'click' => await _click(int.tryParse(text('ref'))),
        'back' => _back(),
        final action => ToolOutput.failed(
          'The action "$action" is not available in this version. Available: '
          'search, open, read, scroll, find, click (links only), back.',
          title: 'Not available',
        ),
      };
    } on TimeoutException {
      return const ToolOutput.failed('The page took too long to load.');
    } on IOException catch (error) {
      return ToolOutput.failed('The page could not be loaded: $error');
    } on FormatException catch (error) {
      return ToolOutput.failed('Bad address: ${error.message}');
    }
  }

  Future<ToolOutput> _search(String query) async {
    if (query.isEmpty) return const ToolOutput.failed('The query is empty.');
    final page = await _load(
      Uri.https('html.duckduckgo.com', '/html/', {'q': query}),
    );
    return _show(page, title: 'Searched for $query');
  }

  Future<ToolOutput> _open(String url) async {
    if (url.isEmpty) return const ToolOutput.failed('The url is empty.');
    final page = await _load(
      Uri.parse(url.contains('://') ? url : 'https://$url'),
    );
    return _show(page, title: 'Opened ${page.title}');
  }

  Future<ToolOutput> _click(int? ref) async {
    final links = _history.lastOrNull?.links ?? const [];
    if (ref == null || ref < 1 || ref > links.length) {
      return const ToolOutput.failed('There is no link with this ref.');
    }
    return _open('${links[ref - 1].url}');
  }

  ToolOutput _back() {
    if (_history.length < 2) {
      return const ToolOutput.failed('There is no page to go back to.');
    }
    _history.removeLast();
    _offset = 0;
    return _read();
  }

  ToolOutput _show(WebPage page, {required String title}) {
    _history.add(page);
    if (_history.length > 20) _history.removeAt(0);
    _offset = 0;
    return ToolOutput(isOk: true, text: _pageText(page), title: title);
  }

  ToolOutput _read() {
    final page = _history.lastOrNull;
    if (page == null) return const ToolOutput.failed('No page is open.');
    return ToolOutput(
      isOk: true,
      text: _pageText(page),
      title: 'Read ${page.title}',
    );
  }

  ToolOutput _scroll({required bool isUp}) {
    final page = _history.lastOrNull;
    if (page == null) return const ToolOutput.failed('No page is open.');
    final next = _offset + (isUp ? -_maxText : _maxText);
    if (next >= page.text.length) {
      return const ToolOutput(isOk: true, text: 'This is the end of the page.');
    }
    _offset = next < 0 ? 0 : next;
    return _read();
  }

  ToolOutput _find(String text) {
    final page = _history.lastOrNull;
    if (page == null) return const ToolOutput.failed('No page is open.');
    if (text.isEmpty) return const ToolOutput.failed('The text is empty.');
    final matches = [
      for (final line in page.text.split('\n'))
        if (line.toLowerCase().contains(text.toLowerCase())) line,
    ];
    return ToolOutput(
      isOk: true,
      text: matches.isEmpty
          ? '"$text" is not on this page.'
          : matches.take(30).join('\n'),
      title: 'Looked for $text',
    );
  }

  String _pageText(WebPage page) {
    final end = (_offset + _maxText).clamp(0, page.text.length);
    final rest = page.text.length - end;
    return [
      page.title,
      '${page.url}',
      '',
      page.text.substring(_offset, end),
      if (rest > 0) '($rest more characters. Use scroll to go on.)',
      if (page.links.isNotEmpty) '\nLinks:',
      for (final (i, link) in page.links.take(_maxLinks).indexed)
        '[${i + 1}] ${link.label} ${link.url}',
    ].join('\n');
  }

  Future<WebPage> _load(Uri uri) => _fetch(uri).timeout(_timeout);

  Future<WebPage> _fetch(Uri uri) async {
    if (!const {'http', 'https'}.contains(uri.scheme) || uri.host.isEmpty) {
      throw const FormatException('only http and https pages can be opened');
    }
    final request = await _client.getUrl(uri);
    request.headers.set('accept', 'text/html,text/plain,application/json');
    final response = await request.close();
    final url = response.redirects.fold(
      uri,
      (from, redirect) => from.resolveUri(redirect.location),
    );
    if (response.statusCode >= 400) {
      await response.drain<void>();
      throw HttpException('the site answered ${response.statusCode}');
    }
    final type = response.headers.contentType;
    if (type != null &&
        type.primaryType != 'text' &&
        !type.subType.contains(RegExp('json|xml'))) {
      // Cancels the transfer.
      await response.listen(null).cancel();
      throw HttpException('it is a file of type ${type.mimeType}');
    }
    final bytes = <int>[];
    await for (final chunk in response) {
      bytes.addAll(chunk);
      if (bytes.length > _maxBytes) break;
    }
    final body = type?.charset?.toLowerCase() == 'iso-8859-1'
        ? latin1.decode(bytes)
        : utf8.decode(bytes, allowMalformed: true);
    return type == null || type.subType.contains('html')
        ? WebPage.fromHtml(url, body)
        : WebPage(url: url, title: url.host, text: body, links: const []);
  }
}

/// The readable part of a web page.
final class WebPage {
  const WebPage({
    required this.url,
    required this.title,
    required this.text,
    required this.links,
  });

  factory WebPage.fromHtml(Uri url, String html) {
    final body = html.replaceAll(
      RegExp(
        r'<!--[\s\S]*?-->|<(script|style|noscript|svg|template|head)\b'
        r'[\s\S]*?</\1\s*>',
        caseSensitive: false,
      ),
      ' ',
    );
    final title = RegExp(
      r'<title[^>]*>([\s\S]*?)</title>',
      caseSensitive: false,
    ).firstMatch(html);
    final links = <Uri, String>{};
    final anchors = RegExp(
      r'''<a\b[^>]*?\bhref\s*=\s*["']([^"']+)["'][^>]*>([\s\S]*?)</a>''',
      caseSensitive: false,
    ).allMatches(body);
    for (final anchor in anchors) {
      final label = _plain(anchor[2]!).replaceAll('\n', ' ');
      final target = _resolve(url, _decode(anchor[1]!));
      if (label.isNotEmpty && target != null) {
        links.putIfAbsent(target, () => label);
      }
    }
    return WebPage(
      url: url,
      title: title == null ? url.host : _plain(title[1]!),
      text: _plain(body),
      links: [
        for (final MapEntry(:key, :value) in links.entries)
          (label: value, url: key),
      ],
    );
  }

  final Uri url;
  final String title;
  final String text;
  final List<({String label, Uri url})> links;

  static Uri? _resolve(Uri base, String href) {
    final reference = Uri.tryParse(href);
    if (reference == null || href.startsWith('#')) return null;
    final uri = base.resolveUri(reference);
    if (!const {'http', 'https'}.contains(uri.scheme)) return null;
    // Search results lead through a redirect that has the real address.
    if (uri.host.endsWith('duckduckgo.com') && uri.path == '/l/') {
      return Uri.tryParse(uri.queryParameters['uddg'] ?? '');
    }
    return uri;
  }

  static String _plain(String html) => _decode(
    html
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(
          RegExp(
            r'</?(p|div|br|li|ul|ol|tr|table|h[1-6]|section|article|header'
            r'|footer|pre|blockquote)\b[^>]*>',
            caseSensitive: false,
          ),
          '\n',
        )
        .replaceAll(RegExp('<[^>]*>'), ''),
  ).split('\n').map((line) => line.trim()).where((l) => l.isNotEmpty).join('\n');

  static const _entities = {
    'amp': '&',
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'nbsp': ' ',
    'ndash': '–',
    'mdash': '—',
    'hellip': '…',
    'rsquo': '’',
    'lsquo': '‘',
    'rdquo': '”',
    'ldquo': '“',
    'copy': '©',
  };

  static String _decode(String text) => text.replaceAllMapped(
    RegExp(r'&(?:#(\d{1,7})|#[xX]([0-9a-fA-F]{1,6})|(\w+));'),
    (match) {
      final code = match[1] != null
          ? int.parse(match[1]!)
          : match[2] != null
          ? int.parse(match[2]!, radix: 16)
          : null;
      if (code != null) {
        return code <= 0x10FFFF ? String.fromCharCode(code) : '';
      }
      return _entities[match[3]] ?? match[0]!;
    },
  );
}
