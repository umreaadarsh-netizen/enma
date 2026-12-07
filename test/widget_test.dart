import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:enma/app.dart';
import 'package:enma/models/run_record.dart';
import 'package:enma/providers/runs_provider.dart';

class _FakeRunsNotifier extends RunsNotifier {
  @override
  Future<List<RunRecord>> build() async => const <RunRecord>[];
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('ENMA light theme boots with 4 tabs and Record controls',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          runsProvider.overrideWith(_FakeRunsNotifier.new),
        ],
        child: const EnmaApp(skipSplash: true),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('RECORD'), findsOneWidget);
    expect(find.text('HISTORY'), findsOneWidget);
    expect(find.text('STATS'), findsOneWidget);
    expect(find.text('PROFILE'), findsOneWidget);
    expect(find.text('Start run'), findsOneWidget);

    await tester.tap(find.text('HISTORY'));
    await tester.pump();
    expect(find.text('No runs yet. Go for your first run'), findsOneWidget);

    await tester.tap(find.text('STATS'));
    await tester.pump();
    expect(find.text('WEEKLY GOAL'), findsOneWidget);

    await tester.tap(find.text('PROFILE'));
    await tester.pump();
    expect(find.text('Distance & Pace Units'), findsOneWidget);
  });
}
