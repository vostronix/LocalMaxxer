import 'package:local_maxxer/barrel.dart';

final class WelcomeView
    extends CubitView<WelcomeCubit, WelcomeState, WelcomeViewModel>
    with WatchAll<WelcomeCubit> {
  const WelcomeView({super.key, required super.createViewModel});

  @override
  Widget buildContent(
    BuildContext context,
    WelcomeCubit cubit,
    WelcomeViewModel viewModel,
  ) => PageList(
    children: [
      SizedBox(height: context.spacing.xl),
      Center(child: Logo(size: context.sizes.logoL)),
      Column(
        spacing: context.spacing.s,
        children: [
          Text(
            viewModel.title,
            style: context.texts.headlineMedium,
            textAlign: .center,
          ),
          Text(
            viewModel.message,
            textAlign: .center,
            style: context.texts.bodyMedium?.copyWith(
              color: context.scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      ...switch (viewModel.step) {
        .intro => _buildIntro(context, cubit, viewModel),
        .hardware => _buildHardware(context, cubit, viewModel),
        .model => _buildModel(context, cubit, viewModel),
      },
    ],
  );

  List<Widget> _buildIntro(
    BuildContext context,
    WelcomeCubit cubit,
    WelcomeViewModel viewModel,
  ) => [
    Center(
      child: SegmentedButton(
        segments: [
          ButtonSegment(
            value: false,
            icon: const Icon(Icons.light_mode_outlined),
            label: Text(viewModel.lightLabel),
          ),
          ButtonSegment(
            value: true,
            icon: const Icon(Icons.dark_mode_outlined),
            label: Text(viewModel.darkLabel),
          ),
        ],
        selected: {viewModel.isDark},
        onSelectionChanged: (choice) => cubit.setDark(isDark: choice.single),
      ),
    ),
    Center(
      child: FilledButton(
        onPressed: cubit.scan,
        child: Text(viewModel.startLabel),
      ),
    ),
  ];

  List<Widget> _buildHardware(
    BuildContext context,
    WelcomeCubit cubit,
    WelcomeViewModel viewModel,
  ) => [
    if (viewModel.isScanning)
      LinearProgressIndicator(value: viewModel.scanProgress),
    if (viewModel.hasScan) FactsCard(facts: viewModel.facts),
    for (final warning in viewModel.warnings)
      Text(
        warning,
        style: context.texts.bodySmall?.copyWith(color: context.colors.warning),
      ),
    if (!viewModel.isScanning)
      Row(
        mainAxisAlignment: .center,
        spacing: context.spacing.m,
        children: [
          OutlinedButton(
            onPressed: cubit.scan,
            child: Text(viewModel.scanAgainLabel),
          ),
          FilledButton(
            onPressed: cubit.chooseModel,
            child: Text(viewModel.continueLabel),
          ),
        ],
      ),
  ];

  List<Widget> _buildModel(
    BuildContext context,
    WelcomeCubit cubit,
    WelcomeViewModel viewModel,
  ) => [
    for (final data in viewModel.models)
      Card(
        child: DownloadTile(
          data: data,
          onPrimary: () => cubit.pickModel(data.variant),
          onPause: () => cubit.pause(data.variant),
        ),
      ),
    Center(
      child: FilledButton(
        onPressed: cubit.finish,
        child: Text(viewModel.finishLabel),
      ),
    ),
  ];
}

class FactsCard extends StatelessWidget {
  const FactsCard({super.key, required this.facts});

  final List<FactData> facts;

  @override
  Widget build(BuildContext context) => Card(
    child: Column(
      children: [
        for (final fact in facts)
          ListTile(title: Text(fact.value), subtitle: Text(fact.label)),
      ],
    ),
  );
}
