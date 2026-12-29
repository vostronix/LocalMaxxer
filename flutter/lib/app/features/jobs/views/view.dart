import 'package:local_maxxer/barrel.dart';

final class JobsView extends CubitView<JobsCubit, JobsState, JobsViewModel>
    with WatchAll<JobsCubit> {
  const JobsView({super.key, required super.createViewModel});

  @override
  Widget buildContent(
    BuildContext context,
    JobsCubit cubit,
    JobsViewModel viewModel,
  ) {
    final newButton = FilledButton.icon(
      icon: Icon(Icons.add, size: context.sizes.iconM),
      label: Text(viewModel.newLabel),
      onPressed: cubit.create,
    );
    if (viewModel.jobs.isEmpty) {
      return EmptyState(
        icon: Icons.schedule,
        title: viewModel.emptyTitle,
        message: viewModel.emptyMessage,
        action: newButton,
      );
    }
    return PageList(
      children: [
        Section(
          title: viewModel.hint,
          trailing: newButton,
          children: [
            for (final job in viewModel.jobs)
              ListTile(
                title: Text(job.name),
                subtitle: Text(job.detail),
                leading: Switch(
                  value: job.isEnabled,
                  onChanged: (isOn) =>
                      cubit.setEnabled(job.id, isEnabled: isOn),
                ),
                trailing: job.isRunning
                    ? IconButton(
                        tooltip: viewModel.stopTooltip,
                        icon: const Icon(Icons.stop),
                        onPressed: () => cubit.stop(job.id),
                      )
                    : IconButton(
                        tooltip: viewModel.runTooltip,
                        icon: const Icon(Icons.play_arrow_outlined),
                        onPressed: () => cubit.run(job.id),
                      ),
                onTap: () => cubit.open(job.id),
              ),
          ],
        ),
      ],
    );
  }
}
