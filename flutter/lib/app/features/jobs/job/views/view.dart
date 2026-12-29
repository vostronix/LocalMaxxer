import 'package:local_maxxer/barrel.dart';

final class JobView extends CubitView<JobCubit, JobState, JobViewModel>
    with WatchAll<JobCubit> {
  const JobView({super.key, required super.createViewModel});

  @override
  Widget buildContent(
    BuildContext context,
    JobCubit cubit,
    JobViewModel viewModel,
  ) => PageList(
    children: [
      SegmentedButton(
        segments: [
          for (final kind in JobKind.values)
            ButtonSegment(value: kind, label: Text(viewModel.kindLabel(kind))),
        ],
        selected: {viewModel.kind},
        onSelectionChanged: (kinds) => cubit.setKind(kinds.single),
      ),
      LabeledField(
        label: viewModel.nameLabel,
        child: TextField(
          controller: cubit.nameController,
          decoration: InputDecoration(errorText: viewModel.nameError),
        ),
      ),
      LabeledField(
        label: viewModel.promptLabel,
        child: TextField(
          controller: cubit.promptController,
          minLines: 3,
          maxLines: context.sizes.composerLines,
          decoration: InputDecoration(errorText: viewModel.promptError),
        ),
      ),
      Section(
        title: viewModel.scheduleTitle,
        description: viewModel.summary,
        children: [
          Padding(
            padding: .all(context.spacing.l),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: context.spacing.l,
              children: [
                SegmentedButton(
                  segments: [
                    for (final kind in ScheduleKind.values)
                      ButtonSegment(
                        value: kind,
                        label: Text(viewModel.scheduleLabel(kind)),
                      ),
                  ],
                  selected: {viewModel.schedule.kind},
                  onSelectionChanged: (kinds) => cubit.updateSchedule(
                    viewModel.schedule.copyWith(kind: kinds.single),
                  ),
                ),
                Wrap(
                  spacing: context.spacing.s,
                  runSpacing: context.spacing.s,
                  crossAxisAlignment: .center,
                  children: _buildSchedule(context, cubit, viewModel),
                ),
              ],
            ),
          ),
        ],
      ),
      if (!viewModel.isImage)
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.folder_outlined),
                title: Text(viewModel.folder),
                subtitle: Text(viewModel.folderLabel),
                onTap: cubit.pickFolder,
              ),
              const Divider(),
              SwitchListTile(
                title: Text(viewModel.askLabel),
                subtitle: Text(viewModel.askDetail),
                value: viewModel.isAsking,
                onChanged: cubit.setAskBeforeActions,
              ),
            ],
          ),
        ),
      Row(
        spacing: context.spacing.s,
        children: [
          FilledButton(onPressed: cubit.save, child: Text(viewModel.saveLabel)),
          if (viewModel.isSaved)
            TextButton(
              onPressed: () =>
                  cubit.delete(context, dialog: viewModel.deleteDialog),
              child: Text(viewModel.deleteLabel),
            ),
        ],
      ),
      if (viewModel.runs.isNotEmpty)
        Section(
          title: viewModel.runsTitle,
          children: [
            for (final run in viewModel.runs)
              ListTile(
                title: Text(run.title),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => cubit.openRun(run.chatId),
              ),
          ],
        ),
    ],
  );

  List<Widget> _buildSchedule(
    BuildContext context,
    JobCubit cubit,
    JobViewModel viewModel,
  ) {
    final timeButton = OutlinedButton.icon(
      icon: const Icon(Icons.schedule),
      label: Text(viewModel.timeLabel),
      onPressed: () => cubit.pickTime(context),
    );
    return switch (viewModel.schedule.kind) {
      .daily => [
        for (var day = DateTime.monday; day <= DateTime.sunday; day++)
          FilterChip(
            label: Text(viewModel.weekdayLabel(day)),
            selected: viewModel.schedule.weekdays.contains(day),
            onSelected: (_) => cubit.toggleWeekday(day),
          ),
        timeButton,
      ],
      .interval => [
        SizedBox(
          width: context.sizes.numberField,
          child: LabeledField(
            label: viewModel.everyLabel,
            child: TextField(
              controller: cubit.everyController,
              keyboardType: .number,
            ),
          ),
        ),
        SegmentedButton(
          segments: [
            for (final unit in IntervalUnit.values)
              ButtonSegment(
                value: unit,
                label: Text(viewModel.unitLabel(unit)),
              ),
          ],
          selected: {viewModel.schedule.unit},
          onSelectionChanged: (units) => cubit.updateSchedule(
            viewModel.schedule.copyWith(unit: units.single),
          ),
        ),
      ],
      .monthly => [
        SizedBox(
          width: context.sizes.numberField,
          child: LabeledField(
            label: viewModel.dayOfMonthLabel,
            child: TextField(
              controller: cubit.dayOfMonthController,
              keyboardType: .number,
            ),
          ),
        ),
        timeButton,
      ],
      .once => [
        OutlinedButton.icon(
          icon: Icon(
            Icons.event,
            color: viewModel.isDateMissing ? context.scheme.error : null,
          ),
          label: Text(viewModel.dateLabel),
          onPressed: () => cubit.pickDate(context),
        ),
        timeButton,
      ],
    };
  }
}
