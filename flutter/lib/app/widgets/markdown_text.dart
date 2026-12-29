import 'package:flutter/gestures.dart';
import 'package:local_maxxer/barrel.dart';
import 'package:markdown/markdown.dart' as md;

/// Shows Markdown with the text styles of the theme.
class MarkdownText extends StatefulWidget {
  const MarkdownText(
    this.text, {
    super.key,
    required this.onOpenLink,
    required this.onCopy,
  });

  final String text;
  final ValueChanged<String> onOpenLink;
  final ValueChanged<String> onCopy;

  @override
  State<MarkdownText> createState() => _MarkdownTextState();
}

class _MarkdownTextState extends State<MarkdownText> {
  final _recognizers = <TapGestureRecognizer>[];
  late List<md.Node> _nodes = _parse();

  List<md.Node> _parse() => md.Document(
    extensionSet: md.ExtensionSet.gitHubFlavored,
    encodeHtml: false,
  ).parse(widget.text);

  @override
  void didUpdateWidget(MarkdownText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _nodes = _parse();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    return _blocks(_nodes);
  }

  static const _blockTags = {
    'p',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'ul',
    'ol',
    'blockquote',
    'pre',
    'table',
    'hr',
  };

  bool _isBlock(md.Node node) =>
      node is md.Element && _blockTags.contains(node.tag);

  /// Lays out [nodes] below each other. Text between blocks, as in short list
  /// items, becomes a paragraph.
  Widget _blocks(List<md.Node> nodes) {
    final children = <Widget>[];
    var inline = <md.Node>[];
    void flush() {
      final isEmpty = inline.every((node) => node.textContent.trim().isEmpty);
      if (!isEmpty) children.add(_paragraph(inline));
      inline = [];
    }

    for (final node in nodes) {
      if (_isBlock(node)) {
        flush();
        children.add(_block(node as md.Element));
      } else {
        inline.add(node);
      }
    }
    flush();
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      spacing: context.spacing.m,
      children: children,
    );
  }

  Widget _paragraph(List<md.Node> nodes, {TextStyle? style}) => Text.rich(
    TextSpan(children: _spans(nodes)),
    style: style ?? context.texts.bodyMedium,
  );

  Widget _block(md.Element element) {
    final children = element.children ?? const [];
    final texts = context.texts;
    return switch (element.tag) {
      'h1' => _paragraph(children, style: texts.titleLarge),
      'h2' => _paragraph(children, style: texts.titleMedium),
      'h3' ||
      'h4' ||
      'h5' ||
      'h6' => _paragraph(children, style: texts.titleSmall),
      'ul' || 'ol' => _list(element),
      'blockquote' => DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: context.scheme.primary,
              width: context.sizes.stroke,
            ),
          ),
        ),
        child: Padding(
          padding: .only(left: context.spacing.m),
          child: _blocks(children),
        ),
      ),
      'pre' => _code(element),
      'table' => _table(element),
      'hr' => const Divider(),
      _ => _paragraph(children),
    };
  }

  Widget _code(md.Element element) {
    final code = element.children?.firstOrNull;
    final language = code is md.Element ? code.attributes['class'] : null;
    return CodeBlock(
      code: element.textContent.trimRight(),
      language: (language ?? '').replaceFirst('language-', '').toLowerCase(),
      onCopy: widget.onCopy,
    );
  }

  Widget _list(md.Element element) {
    final first = int.tryParse(element.attributes['start'] ?? '') ?? 1;
    final items = element.children?.whereType<md.Element>() ?? const [];
    return Column(
      crossAxisAlignment: .stretch,
      spacing: context.spacing.xs,
      children: [
        for (final (index, item) in items.indexed)
          Row(
            crossAxisAlignment: .start,
            children: [
              SizedBox(
                width: context.spacing.xl,
                child: Text(
                  element.tag == 'ol' ? '${first + index}.' : '•',
                  style: context.texts.bodyMedium?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(child: _blocks(item.children ?? const [])),
            ],
          ),
      ],
    );
  }

  Widget _table(md.Element element) {
    final rows = [
      for (final part in element.children ?? const <md.Node>[])
        if (part is md.Element)
          for (final row in part.children ?? const <md.Node>[])
            if (row is md.Element)
              (row.children ?? const []).whereType<md.Element>().toList(),
    ];
    final columns = rows.isEmpty ? 0 : rows.first.length;
    if (columns == 0) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: .horizontal,
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        border: .all(color: context.scheme.outlineVariant),
        children: [
          for (final (index, cells) in rows.indexed)
            TableRow(
              decoration: BoxDecoration(
                color: index == 0 ? context.scheme.surfaceContainerHigh : null,
              ),
              children: [
                for (var i = 0; i < columns; i++)
                  Padding(
                    padding: .symmetric(
                      horizontal: context.spacing.m,
                      vertical: context.spacing.s,
                    ),
                    child: i < cells.length
                        ? _paragraph(
                            cells[i].children ?? const [],
                            style: index == 0 ? context.texts.titleSmall : null,
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  List<InlineSpan> _spans(
    List<md.Node> nodes, {
    GestureRecognizer? recognizer,
  }) => [
    for (final node in nodes)
      if (node is md.Element)
        _span(node, recognizer)
      else
        TextSpan(text: node.textContent, recognizer: recognizer),
  ];

  InlineSpan _span(md.Element element, GestureRecognizer? recognizer) {
    if (element.tag == 'a') return _link(element);
    final style = switch (element.tag) {
      'strong' => const TextStyle(fontWeight: .w700),
      'em' => const TextStyle(fontStyle: .italic),
      'del' => const TextStyle(decoration: .lineThrough),
      'code' => context.codeStyle.copyWith(
        backgroundColor: context.scheme.surfaceContainerHighest,
      ),
      _ => null,
    };
    return switch (element.tag) {
      'br' => const TextSpan(text: '\n'),
      // Loading a picture would tell its server about the chat.
      'img' => TextSpan(text: element.attributes['alt']),
      'input' => TextSpan(
        text: element.attributes.containsKey('checked') ? '☑ ' : '☐ ',
      ),
      _ => TextSpan(
        style: style,
        children: _spans(element.children ?? const [], recognizer: recognizer),
      ),
    };
  }

  InlineSpan _link(md.Element element) {
    final href = element.attributes['href'] ?? '';
    final recognizer = TapGestureRecognizer()
      ..onTap = () => widget.onOpenLink(href);
    _recognizers.add(recognizer);
    return TextSpan(
      style: TextStyle(
        color: context.colors.accentText,
        decoration: .underline,
        decorationColor: context.colors.accentText,
      ),
      children: _spans(element.children ?? const [], recognizer: recognizer),
    );
  }
}
