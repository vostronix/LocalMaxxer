import 'package:local_maxxer/barrel.dart';

final class SettingsView
    extends CubitView<SettingsCubit, SettingsState, SettingsViewModel>
    with WatchAll<SettingsCubit> {
  const SettingsView({super.key, required super.createViewModel});

  @override
  Widget buildContent(
    BuildContext context,
    SettingsCubit cubit,
    SettingsViewModel viewModel,
  ) => PageList(
    children: [
      Section(
        title: viewModel.lookTitle,
        children: [
          SwitchListTile(
            title: Text(viewModel.darkLabel),
            value: viewModel.isDark,
            onChanged: cubit.toggleTheme,
          ),
        ],
      ),
      Section(
        title: viewModel.answersTitle,
        children: [
          SwitchListTile(
            title: Text(viewModel.toolsLabel),
            subtitle: Text(viewModel.toolsDetail),
            value: viewModel.usesTools,
            onChanged: cubit.setTools,
          ),
          ListTile(
            title: Text(viewModel.workspaceLabel),
            subtitle: Text(viewModel.workspace),
            trailing: const Icon(Icons.folder_outlined),
            onTap: cubit.pickWorkspace,
          ),
          ListTile(
            title: Text(viewModel.thinkingLabel),
            trailing: ChoiceMenu(
              label: viewModel.thinkingValue,
              choices: viewModel.thinkingLimits,
              onSelected: cubit.setThinkingLimit,
            ),
          ),
          ListTile(
            title: Text(viewModel.researchLabel),
            trailing: ChoiceMenu(
              label: viewModel.researchValue,
              choices: viewModel.researchLimits,
              onSelected: cubit.setResearchLimit,
            ),
          ),
        ],
      ),
      Section(
        title: viewModel.engineTitle,
        children: [
          SwitchListTile(
            title: Text(viewModel.maxSpeedLabel),
            subtitle: Text(viewModel.maxSpeedDetail),
            value: viewModel.isMaxSpeed,
            onChanged: cubit.setMaxSpeed,
          ),
          SwitchListTile(
            title: Text(viewModel.turboLabel),
            subtitle: Text(viewModel.turboDetail),
            value: viewModel.isTurbo,
            onChanged: cubit.setTurbo,
          ),
          ListTile(
            title: Text(viewModel.idleLabel),
            trailing: ChoiceMenu(
              label: viewModel.idleValue,
              choices: viewModel.idleTimes,
              onSelected: cubit.setIdleMinutes,
            ),
          ),
        ],
      ),
      Section(
        title: viewModel.skillsTitle,
        description: viewModel.skillsDescription,
        trailing: TextButton(
          onPressed: cubit.importSkills,
          child: Text(viewModel.importLabel),
        ),
        children: [
          for (final skill in viewModel.skills)
            ListTile(
              title: Text(skill.name),
              subtitle: Text(
                skill.description,
                maxLines: 2,
                overflow: .ellipsis,
              ),
              trailing: IconButton(
                tooltip: viewModel.deleteTooltip,
                icon: const Icon(Icons.delete_outline),
                onPressed: () => cubit.removeSkill(
                  context,
                  skill.id,
                  dialog: viewModel.removeSkillDialog(skill),
                ),
              ),
            ),
        ],
      ),
      Section(
        title: viewModel.hardwareTitle,
        trailing: viewModel.isScanning
            ? const SmallSpinner()
            : TextButton(
                onPressed: cubit.scan,
                child: Text(viewModel.scanLabel),
              ),
        children: [
          for (final fact in viewModel.facts)
            ListTile(title: Text(fact.value), subtitle: Text(fact.label)),
        ],
      ),
    ],
  );
}
