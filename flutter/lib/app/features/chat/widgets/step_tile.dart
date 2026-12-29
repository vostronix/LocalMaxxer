import 'package:local_maxxer/barrel.dart';

/// One tool call of the AI.
class StepTile extends StatelessWidget {
  const StepTile({
    super.key,
    required this.data,
    required this.cubit,
    required this.viewModel,
  });

  final StepData data;
  final ChatCubit cubit;
  final ChatViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    if (data.needsDecision) return _buildDecision(context);
    if (data.question case final question?) {
      return _buildQuestion(context, question);
    }
    return Expandable(
      title: data.title,
      icon: data.icon,
      trailing: data.changes,
      detail: data.detail,
      isRunning: data.look == .running,
      isFailed: data.look == .failed,
    );
  }

  Widget _buildCard(BuildContext context, List<Widget> children) => Card(
    child: Padding(
      padding: .all(context.spacing.l),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: context.spacing.m,
        children: children,
      ),
    ),
  );

  Widget _buildDecision(BuildContext context) => _buildCard(context, [
    Text(viewModel.askTitle, style: context.texts.titleSmall),
    Text(data.title),
    if (data.detail.isNotEmpty) DetailText(data.detail),
    Wrap(
      spacing: context.spacing.s,
      runSpacing: context.spacing.s,
      children: [
        FilledButton(
          onPressed: () => cubit.decide(data.step, allow: true),
          child: Text(viewModel.allowLabel),
        ),
        OutlinedButton(
          onPressed: () => cubit.decide(data.step, allow: true, always: true),
          child: Text(viewModel.alwaysLabel),
        ),
        TextButton(
          onPressed: () => cubit.decide(data.step, allow: false),
          child: Text(viewModel.denyLabel),
        ),
      ],
    ),
  ]);

  Widget _buildQuestion(BuildContext context, String question) =>
      _buildCard(context, [
        Text(question, style: context.texts.titleSmall),
        Row(
          spacing: context.spacing.s,
          children: [
            Expanded(
              child: TextField(
                controller: cubit.replyController,
                decoration: InputDecoration(hintText: viewModel.replyHint),
                onSubmitted: (_) => cubit.answerQuestion(data.step),
              ),
            ),
            FilledButton(
              onPressed: () => cubit.answerQuestion(data.step),
              child: Text(viewModel.replyLabel),
            ),
          ],
        ),
      ]);
}

/// A line that opens to show more.
class Expandable extends StatefulWidget {
  const Expandable({
    super.key,
    required this.title,
    required this.icon,
    required this.detail,
    this.trailing,
    this.isRunning = false,
    this.isFailed = false,
  });

  final String title;
  final IconData icon;
  final String detail;
  final String? trailing;
  final bool isRunning;
  final bool isFailed;

  @override
  State<Expandable> createState() => _ExpandableState();
}

class _ExpandableState extends State<Expandable> {
  var _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.isFailed
        ? context.scheme.error
        : context.scheme.onSurfaceVariant;
    final style = context.texts.bodySmall?.copyWith(color: color);
    final hasDetail = widget.detail.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        InkWell(
          borderRadius: .circular(context.sizes.radiusS),
          onTap: hasDetail ? () => setState(() => _isOpen = !_isOpen) : null,
          child: Padding(
            padding: .symmetric(vertical: context.spacing.xs),
            child: Row(
              spacing: context.spacing.s,
              children: [
                if (widget.isRunning)
                  const SmallSpinner()
                else
                  Icon(widget.icon, size: context.sizes.iconS, color: color),
                Flexible(
                  child: Text(
                    widget.title,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: style,
                  ),
                ),
                if (widget.trailing case final trailing?)
                  Text(
                    trailing,
                    style: style?.copyWith(color: context.colors.success),
                  ),
                if (hasDetail)
                  Icon(
                    _isOpen ? Icons.expand_less : Icons.expand_more,
                    size: context.sizes.iconS,
                    color: color,
                  ),
              ],
            ),
          ),
        ),
        if (_isOpen && hasDetail) DetailText(widget.detail),
      ],
    );
  }
}

/// Long output that scrolls inside a box.
class DetailText extends StatelessWidget {
  const DetailText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.codeBackground,
      borderRadius: .circular(context.sizes.radiusS),
    ),
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: context.sizes.detailHeight),
      child: SingleChildScrollView(
        primary: false,
        padding: .all(context.spacing.m),
        child: Text(text, style: context.codeStyle),
      ),
    ),
  );
}
