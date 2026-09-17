import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_health');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  String? eventChannel;
  final streamCalls = <MethodCall>[];

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    calls.clear();
    streamCalls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'createActivitySummaryStream') {
        eventChannel = (call.arguments as Map)['channel'] as String;
        messenger.setMockMethodCallHandler(MethodChannel(eventChannel!), (call) async {
          streamCalls.add(call);
          return null;
        });
        return null;
      }
      if (call.method == 'disposeActivitySummaryStream') return null;
      return true;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    if (eventChannel != null) messenger.setMockMethodCallHandler(MethodChannel(eventChannel!), null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('summary authorization is opt-in and leaves workout permissions intact', () async {
    for (final include in [false, true]) {
      await Health().requestAuthorization(
        [HealthDataType.WORKOUT],
        permissions: [HealthDataAccess.WRITE],
        includeActivitySummaryRead: include,
      );
      expect(calls.last.arguments, {
        'types': ['WORKOUT'],
        'permissions': [HealthDataAccess.WRITE.index],
        'includeActivitySummaryRead': include,
      });
    }
    await Health().requestAuthorization([HealthDataType.WORKOUT]);
    expect((calls.last.arguments as Map)['includeActivitySummaryRead'], false);
  });

  test('decoding preserves missing goals, Move-only data, and progress beyond goals', () {
    final summary = ActivitySummary.fromMap({
      'moveMode': 'appleMoveTime',
      'appleMoveTime': 120,
      'appleMoveTimeGoal': 60,
      'exerciseTimeGoal': null,
    });
    expect(summary.moveMode, ActivityMoveMode.appleMoveTime);
    expect(summary.appleMoveTime, 120);
    expect(summary.appleMoveTimeGoal, 60);
    expect(summary.activeEnergyBurned, isNull);
    expect(summary.exerciseTimeGoal, isNull);
    expect(summary.standHoursGoal, isNull);
    expect(ActivitySummary.fromMap(summary.toMap()).toMap(), summary.toMap());
    final energy = ActivitySummary.fromMap({
      'moveMode': 'activeEnergy',
      'activeEnergyBurned': 901.5,
      'activeEnergyBurnedGoal': 300,
      'appleExerciseTime': 75,
      'exerciseTimeGoal': 30,
      'appleStandHours': 15,
      'standHoursGoal': 12,
    });
    expect(energy.activeEnergyBurned, 901.5);
    expect(energy.appleStandHours, 15);
  });

  test('stream sends local day, decodes updates and cancels native subscription', () async {
    final received = <ActivitySummary?>[];
    final subscription = Health().activitySummaryStream(DateTime(2026, 9, 17)).listen(received.add);
    await Future<void>.delayed(Duration.zero);
    expect(streamCalls.single.method, 'listen');
    expect(streamCalls.single.arguments, {'year': 2026, 'month': 9, 'day': 17});
    await messenger.handlePlatformMessage(
      eventChannel!,
      const StandardMethodCodec().encodeSuccessEnvelope({
        'moveMode': 'activeEnergy',
        'activeEnergyBurned': 700,
        'activeEnergyBurnedGoal': 500,
      }),
      (_) {},
    );
    await messenger.handlePlatformMessage(
      eventChannel!,
      const StandardMethodCodec().encodeSuccessEnvelope(null),
      (_) {},
    );
    await Future<void>.delayed(Duration.zero);
    expect(received.first!.activeEnergyBurned, 700);
    expect(received.last, isNull);
    await subscription.cancel();
    expect(streamCalls.last.method, 'cancel');
    expect(calls.last.method, 'disposeActivitySummaryStream');
  });

  test('non-iOS stream explicitly reports unsupported', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await expectLater(Health().activitySummaryStream(DateTime.now()), emitsError(isA<UnsupportedError>()));
    expect(calls, isEmpty);
  });
}
