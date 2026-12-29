import 'package:flutter_test/flutter_test.dart';
import 'package:emberaide/barrel.dart';

import 'fakes/fakes.dart';

void main() {
  for (final isDark in [true, false]) {
    for (final size in const [Size(1280, 860), Size(640, 600)]) {
      testWidgets('shows every page, dark: $isDark, $size', (tester) async {
        final app = TestApp(
          settings: AppSettings(
            isOnboarded: true,
            isDark: isDark,
            isApiOn: true,
            apiKey: 'emberaide-0123456789',
          ),
          jobs: [
            Job(
              id: 'j1',
              createdAt: DateTime(2026),
              name: 'News',
              prompt: 'Sum up the news',
            ),
          ],
        );
        await start(tester, app, size: size);
        final context = tester.element(find.byType(ChatView));
        expect(
          Theme.of(context).brightness,
          isDark ? Brightness.dark : Brightness.light,
        );
        for (final (route, type) in const [
          (EmberaideRouteSettings.images, ImagesView),
          (EmberaideRouteSettings.jobs, JobsView),
          (EmberaideRouteSettings.library, LibraryView),
          (EmberaideRouteSettings.settings, SettingsView),
        ]) {
          app.cubit.goNamed(route);
          await tester.pumpAndSettle();
          expect(find.byType(type), findsOneWidget);
        }
        for (final kind in ScheduleKind.values) {
          app.cubit
            ..saveJob(
              app.cubit.state.jobs.first.copyWith(
                schedule: Schedule(kind: kind),
              ),
            )
            ..goNamed(.jobs);
          await tester.pumpAndSettle();
          app.cubit.goNamed(.job, pathParameters: {'jobId': 'j1'});
          await tester.pumpAndSettle();
          expect(find.byType(JobView), findsOneWidget);
        }
        await stop(tester);
      });
    }
  }

  testWidgets('copies the model name for the API', (tester) async {
    final app = TestApp(
      settings: const AppSettings(
        isOnboarded: true,
        isApiOn: true,
        apiKey: 'emberaide-0123456789',
      ),
    );
    await start(tester, app);
    app.cubit.goNamed(EmberaideRouteSettings.settings);
    await tester.pumpAndSettle();
    final tile = find.widgetWithText(ListTile, qwenModelId);
    await tester.scrollUntilVisible(
      tile,
      200,
      scrollable: find
          .descendant(
            of: find.byType(SettingsView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Model name for Qwen 4'), findsOneWidget);
    // Only models that are downloaded can be used.
    expect(find.text(lfmModelId), findsNothing);
    await tester.tap(
      find.descendant(of: tile, matching: find.byTooltip('Copy')),
    );
    await tester.pump();
    expect(app.system.copied, [qwenModelId]);
    await stop(tester);
  });
}
