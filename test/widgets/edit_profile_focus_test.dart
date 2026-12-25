import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/profiles/edit.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../helpers/host_scaffold.dart';
import '../helpers/preferences.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

/// The edit page disposes the profile by scheduling an auto-apply; keep that a
/// no-op so the setup machinery never runs in a widget test.
class _NoopSetupAction extends SetupAction {
  @override
  void autoApplyProfile() {}
}

class _RecordingProfilesAction extends ProfilesAction {
  final List<(Profile, Map<String, String>)> putCalls = [];
  final List<(Profile, Map<String, String>)> updateCalls = [];

  @override
  void putProfile(Profile profile) {
    putCalls.add((
      profile,
      Map<String, String>.from(ref.read(certPinsProvider)),
    ));
    super.putProfile(profile);
  }

  @override
  Future<void> updateProfile(
    Profile profile, {
    bool showLoading = false,
  }) async {
    updateCalls.add((
      profile,
      Map<String, String>.from(ref.read(certPinsProvider)),
    ));
  }
}

class _GatedCertPinsNotifier extends CertPinsNotifier {
  final Completer<void> gate;
  int setPinCalls = 0;

  _GatedCertPinsNotifier(this.gate);

  @override
  Future<void> setPinForHost(String host, String rawPin) async {
    setPinCalls++;
    await gate.future;
    await super.setPinForHost(host, rawPin);
  }
}

Profile _urlProfile() =>
    Profile.normal(label: 'test', url: 'https://example.com/sub');

/// Pumps [EditProfileView] inside a page route (as `showExtend` does), with an
/// outside focus node so escape behavior can be asserted.
Future<FocusNode> pumpEditProfile(
  WidgetTester tester, {
  Profile? profile,
  List<Override> overrides = const [],
  Future<FileInfo?> Function(Profile profile)? fileInfoReader,
  VoidCallback? onPopped,
}) async {
  tester.view.physicalSize = const Size(900, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final container = ProviderContainer(
    overrides: [
      setupActionProvider.overrideWith(() => _NoopSetupAction()),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  // Unmount the widget tree before the container is disposed so State.dispose
  // (which reads a provider) runs against a live container. Teardowns run LIFO,
  // so this must be registered after `container.dispose`.
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
  });
  globalState.container = container;
  container.read(viewSizeProvider.notifier).value = const Size(900, 800);

  final outsideFocus = FocusNode();
  addTearDown(outsideFocus.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: HostApp(
        navigatorKey: globalState.navigatorKey,
        builder: (context, child) {
          return wrapAppScopes(context, child!);
        },
        home: HostScaffold(
          body: Column(
            children: [
              Focus(focusNode: outsideFocus, child: const SizedBox()),
              Expanded(
                child: Navigator(
                  pages: [
                    const RootPage(child: SizedBox.shrink()),
                    RootPage(
                      child: Builder(
                        builder: (context) => HostScaffold(
                          body: EditProfileView(
                            profile: profile ?? _urlProfile(),
                            fileInfoReader:
                                fileInfoReader ??
                                (_) async => FileInfo(
                                  size: 0,
                                  lastModified: DateTime.utc(2026, 11, 21, 8),
                                ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  onDidRemovePage: (_) {
                    onPopped?.call();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();

  outsideFocus.requestFocus();
  await tester.pump();
  return outsideFocus;
}

bool _isInAppBar() {
  final context = FocusManager.instance.primaryFocus?.context;
  return context?.findAncestorWidgetOfExactType<AppBar>() != null;
}

bool _isTextFieldFocused() {
  final context = FocusManager.instance.primaryFocus?.context;
  return context?.findAncestorWidgetOfExactType<EditableText>() != null;
}

void main() {
  testWidgets('tabbing into the edit page reaches the form past its bar', (
    tester,
  ) async {
    final outsideFocus = await pumpEditProfile(tester);
    expect(FocusManager.instance.primaryFocus, outsideFocus);

    for (var i = 0; i < 4 && !_isTextFieldFocused(); i++) {
      if (i > 0) {
        expect(_isInAppBar(), isTrue);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(_isTextFieldFocused(), isTrue);
    expect(find.byTooltip('Save'), findsOneWidget);
  });

  testWidgets(
    'the profile file row shows its size and update time without chips',
    (tester) async {
      await pumpEditProfile(tester);
      await tester.pump(commonDuration);
      final row = find.widgetWithText(
        DecorationListItem,
        currentAppLocalizations.profile,
      );
      expect(row, findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.byType(LastUpdateTimeText)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text(0.traffic.show)),
        findsOneWidget,
      );
      expect(find.byType(MetaChip), findsNothing);
    },
  );

  testWidgets('saving with auto update off ignores an emptied interval', (
    tester,
  ) async {
    final profile = _urlProfile();
    await pumpEditProfile(
      tester,
      profile: profile,
      overrides: [
        profilesProvider.overrideWith(() => TestProfiles([profile])),
      ],
    );
    final interval = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.controller?.text == '${profile.autoUpdateDuration.inMinutes}',
    );

    await tester.enterText(interval, '');
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.byTooltip('Save'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    final saved = globalState.container.read(profilesProvider).single;
    expect(saved.autoUpdate, isFalse);
    expect(saved.autoUpdateDuration, profile.autoUpdateDuration);
  });

  testWidgets(
    'cold-opening EditProfileView before certPinsProvider hydrates does not wipe saved pin on save',
    (tester) async {
      const savedPin =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      await mockPreferences();
      await preferences.setCertPins({'example.com': savedPin});
      final profile = _urlProfile();

      await pumpEditProfile(
        tester,
        profile: profile,
        overrides: [
          profilesProvider.overrideWith(() => TestProfiles([profile])),
        ],
      );
      await tester.pumpAndSettle();

      // Hydrated pin should populate the field and survive renaming the profile.
      expect(find.text(savedPin), findsOneWidget);
      final nameField = find.byWidgetPredicate(
        (w) => w is TextField && w.controller?.text == profile.label,
      );
      await tester.enterText(nameField, 'renamed');
      await tester.tap(find.byTooltip('Save'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        globalState.container.read(certPinsProvider)['example.com'],
        savedPin,
      );
      expect((await preferences.getCertPins())['example.com'], savedPin);
    },
  );

  testWidgets(
    'saving an edited cert pin awaits commit before pop and before updateProfile',
    (tester) async {
      const otherPin =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
      const editedPin =
          'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
      await mockPreferences();
      await preferences.setCertPins({'other.example.com': otherPin});
      final profile = _urlProfile();
      final gate = Completer<void>();
      final certPinsNotifier = _GatedCertPinsNotifier(gate);
      final recordingAction = _RecordingProfilesAction();
      var poppedCount = 0;

      await pumpEditProfile(
        tester,
        profile: profile,
        onPopped: () => poppedCount++,
        overrides: [
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          profilesActionProvider.overrideWith(() => recordingAction),
          certPinsProvider.overrideWith(() => certPinsNotifier),
        ],
      );
      await tester.pumpAndSettle();

      final urlField = find.byWidgetPredicate(
        (w) => w is TextField && w.controller?.text == profile.url,
      );
      final certPinRow = find.widgetWithText(
        FormRow,
        currentAppLocalizations.certPinSha256,
      );
      final certPinField = find.descendant(
        of: certPinRow,
        matching: find.byType(TextField),
      );
      await tester.enterText(urlField, 'https://mirror.example.com/sub');
      await tester.enterText(certPinField, editedPin);
      await tester.pump();

      await tester.tap(find.byTooltip('Save'));
      await tester.pump();

      // While cert pin persistence is still awaiting hydration/commit, neither
      // Navigator.pop nor updateProfile may race ahead, and a duplicate tap is ignored.
      expect(certPinsNotifier.setPinCalls, 1);
      expect(poppedCount, 0);
      expect(recordingAction.updateCalls, isEmpty);
      await tester.tap(find.byTooltip('Save'));
      await tester.pump();
      expect(certPinsNotifier.setPinCalls, 1);

      gate.complete();
      await tester.pump();
      expect(poppedCount, 1);
      expect(
        globalState.container.read(certPinsProvider)['mirror.example.com'],
        editedPin,
      );

      await tester.pump(commonDuration);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(recordingAction.updateCalls, hasLength(1));
      final (updatedProfile, pinsAtUpdateTime) =
          recordingAction.updateCalls.single;
      expect(updatedProfile.url, 'https://mirror.example.com/sub');
      expect(pinsAtUpdateTime['mirror.example.com'], editedPin);
      expect(pinsAtUpdateTime['other.example.com'], otherPin);
      expect(
        (await preferences.getCertPins())['mirror.example.com'],
        editedPin,
      );
      expect((await preferences.getCertPins())['other.example.com'], otherPin);
    },
  );

  testWidgets(
    'saving an edited cert pin without changing URL commits certPinsProvider before putProfile',
    (tester) async {
      const editedPin =
          'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
      await mockPreferences();
      final profile = _urlProfile();
      final recordingAction = _RecordingProfilesAction();

      await pumpEditProfile(
        tester,
        profile: profile,
        overrides: [
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          profilesActionProvider.overrideWith(() => recordingAction),
        ],
      );
      await tester.pumpAndSettle();

      final certPinRow = find.widgetWithText(
        FormRow,
        currentAppLocalizations.certPinSha256,
      );
      final certPinField = find.descendant(
        of: certPinRow,
        matching: find.byType(TextField),
      );
      await tester.enterText(certPinField, editedPin);
      await tester.tap(find.byTooltip('Save'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(recordingAction.putCalls, hasLength(1));
      final (_, pinsAtPutTime) = recordingAction.putCalls.single;
      expect(pinsAtPutTime['example.com'], editedPin);
      expect((await preferences.getCertPins())['example.com'], editedPin);
    },
  );

  testWidgets(
    'changing URL host with a hydrated cert pin commits pin for new host before updateProfile',
    (tester) async {
      const savedPin =
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
      await mockPreferences();
      await preferences.setCertPins({'example.com': savedPin});
      final profile = _urlProfile();
      final recordingAction = _RecordingProfilesAction();

      await pumpEditProfile(
        tester,
        profile: profile,
        overrides: [
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          profilesActionProvider.overrideWith(() => recordingAction),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text(savedPin), findsOneWidget);

      final urlField = find.byWidgetPredicate(
        (w) => w is TextField && w.controller?.text == profile.url,
      );
      await tester.enterText(urlField, 'https://moved.example.com/sub');
      await tester.tap(find.byTooltip('Save'));
      await tester.pump(commonDuration);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(recordingAction.updateCalls, hasLength(1));
      final (_, pinsAtUpdateTime) = recordingAction.updateCalls.single;
      expect(pinsAtUpdateTime['moved.example.com'], savedPin);
      expect(pinsAtUpdateTime['example.com'], savedPin);
      expect((await preferences.getCertPins())['moved.example.com'], savedPin);
    },
  );

  testWidgets(
    'clearing a saved cert pin awaits removal before putProfile while keeping other hosts',
    (tester) async {
      const savedPin =
          '1111111111111111111111111111111111111111111111111111111111111111';
      const otherPin =
          '2222222222222222222222222222222222222222222222222222222222222222';
      await mockPreferences();
      await preferences.setCertPins({
        'example.com': savedPin,
        'keep.example.com': otherPin,
      });
      final profile = _urlProfile();
      final gate = Completer<void>();
      final certPinsNotifier = _GatedCertPinsNotifier(gate);
      final recordingAction = _RecordingProfilesAction();
      var poppedCount = 0;

      await pumpEditProfile(
        tester,
        profile: profile,
        onPopped: () => poppedCount++,
        overrides: [
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          profilesActionProvider.overrideWith(() => recordingAction),
          certPinsProvider.overrideWith(() => certPinsNotifier),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text(savedPin), findsOneWidget);

      final certPinRow = find.widgetWithText(
        FormRow,
        currentAppLocalizations.certPinSha256,
      );
      final certPinField = find.descendant(
        of: certPinRow,
        matching: find.byType(TextField),
      );
      await tester.enterText(certPinField, '');
      await tester.tap(find.byTooltip('Save'));
      await tester.pump();

      expect(certPinsNotifier.setPinCalls, 1);
      expect(poppedCount, 0);
      expect(recordingAction.putCalls, isEmpty);

      gate.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(poppedCount, 1);
      expect(recordingAction.putCalls, hasLength(1));
      final (_, pinsAtPutTime) = recordingAction.putCalls.single;
      expect(pinsAtPutTime.containsKey('example.com'), isFalse);
      expect(pinsAtPutTime['keep.example.com'], otherPin);
      final persisted = await preferences.getCertPins();
      expect(persisted.containsKey('example.com'), isFalse);
      expect(persisted['keep.example.com'], otherPin);
    },
  );

  testWidgets(
    'formatted SHA256 cert pin with prefix and colons normalizes and commits before updateProfile',
    (tester) async {
      const normalizedPin =
          'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
      const formattedPin =
          'SHA256:AB:CD:EF:01:23:45:67:89:AB:CD:EF:01:23:45:67:89:'
          'AB:CD:EF:01:23:45:67:89:AB:CD:EF:01:23:45:67:89';
      await mockPreferences();
      final profile = _urlProfile();
      final recordingAction = _RecordingProfilesAction();

      await pumpEditProfile(
        tester,
        profile: profile,
        overrides: [
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          profilesActionProvider.overrideWith(() => recordingAction),
        ],
      );
      await tester.pumpAndSettle();

      final urlField = find.byWidgetPredicate(
        (w) => w is TextField && w.controller?.text == profile.url,
      );
      final certPinRow = find.widgetWithText(
        FormRow,
        currentAppLocalizations.certPinSha256,
      );
      final certPinField = find.descendant(
        of: certPinRow,
        matching: find.byType(TextField),
      );
      await tester.enterText(urlField, 'https://pinned.example.com/sub');
      await tester.enterText(certPinField, formattedPin);
      await tester.tap(find.byTooltip('Save'));
      await tester.pump(commonDuration);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(recordingAction.updateCalls, hasLength(1));
      final (_, pinsAtUpdateTime) = recordingAction.updateCalls.single;
      expect(pinsAtUpdateTime['pinned.example.com'], normalizedPin);
      expect(
        (await preferences.getCertPins())['pinned.example.com'],
        normalizedPin,
      );
    },
  );
}
