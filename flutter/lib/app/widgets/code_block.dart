import 'package:local_maxxer/barrel.dart';

/// Code with a copy button and simple coloring.
class CodeBlock extends StatelessWidget {
  const CodeBlock({
    super.key,
    required this.code,
    required this.language,
    required this.onCopy,
  });

  final String code;
  final String language;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.codeBackground,
      border: .all(color: context.scheme.outlineVariant),
      borderRadius: .circular(context.sizes.radiusS),
    ),
    child: Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: .only(left: context.spacing.m, right: context.spacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  language,
                  style: context.texts.bodySmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ),
              IconButton(
                tooltip: AppTexts.copy,
                iconSize: context.sizes.iconS,
                icon: const Icon(Icons.copy_outlined),
                onPressed: () => onCopy(code),
              ),
            ],
          ),
        ),
        const Divider(),
        SingleChildScrollView(
          scrollDirection: .horizontal,
          padding: .all(context.spacing.m),
          child: Text.rich(
            TextSpan(
              children: [
                for (final (text, kind) in highlightCode(code, language))
                  TextSpan(
                    text: text,
                    style: TextStyle(color: _colorOf(context, kind)),
                  ),
              ],
            ),
            style: context.codeStyle,
          ),
        ),
      ],
    ),
  );

  Color? _colorOf(BuildContext context, CodeKind kind) => switch (kind) {
    .plain => null,
    .comment => context.scheme.onSurfaceVariant,
    .string => context.colors.syntaxString,
    .number => context.colors.syntaxNumber,
    .keyword => context.colors.syntaxKeyword,
  };
}

enum CodeKind { plain, comment, string, number, keyword }

const _hashComments = {
  'python',
  'py',
  'bash',
  'sh',
  'shell',
  'zsh',
  'yaml',
  'yml',
  'toml',
  'ruby',
  'rb',
  'r',
  'dockerfile',
  'makefile',
  'powershell',
};

const _keywords =
    'abstract|and|as|async|await|break|case|catch|class|const|continue|def|'
    'default|del|delete|do|elif|else|enum|except|export|extends|false|False|'
    'final|finally|fn|for|from|func|function|if|impl|implements|import|in|'
    'interface|is|lambda|let|match|mod|mut|new|nil|None|not|null|or|override|'
    'package|pass|private|protected|pub|public|raise|return|self|static|'
    'struct|super|switch|this|throw|trait|true|True|try|type|typedef|use|var|'
    'void|while|with|yield|SELECT|FROM|WHERE|INSERT|UPDATE|DELETE|JOIN|ON|'
    'GROUP|ORDER|BY|LIMIT|CREATE|TABLE|echo|then|fi|done|esac';

/// Splits [code] into colored pieces. It knows what most languages share, not
/// the grammar of each.
List<(String, CodeKind)> highlightCode(String code, String language) {
  const isPlain = {'', 'text', 'txt', 'plain', 'markdown', 'md'};
  if (isPlain.contains(language)) return [(code, .plain)];
  final comment = _hashComments.contains(language)
      ? r'#[^\n]*'
      : r'//[^\n]*|/\*[\s\S]*?\*/|<!--[\s\S]*?-->|--\s[^\n]*';
  final pattern = RegExp(
    '($comment)'
    r'''|("(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'|`(?:\\.|[^`\\])*`)'''
    r'|(\b\d[\w.]*\b)'
    '|(\\b(?:$_keywords)\\b)',
  );
  final pieces = <(String, CodeKind)>[];
  var end = 0;
  for (final match in pattern.allMatches(code)) {
    if (match.start > end) {
      pieces.add((code.substring(end, match.start), .plain));
    }
    final CodeKind kind = match[1] != null
        ? .comment
        : match[2] != null
        ? .string
        : match[3] != null
        ? .number
        : .keyword;
    pieces.add((match[0]!, kind));
    end = match.end;
  }
  if (end < code.length) pieces.add((code.substring(end), .plain));
  return pieces;
}
