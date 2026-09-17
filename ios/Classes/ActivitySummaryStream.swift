import Flutter
import HealthKit

final class ActivitySummaryStream: NSObject, FlutterStreamHandler {
    private let store: HKHealthStore
    private let onDispose: () -> Void
    private var query: HKActivitySummaryQuery?
    private var active = false

    init(store: HKHealthStore, onDispose: @escaping () -> Void) {
        self.store = store
        self.onDispose = onDispose
    }

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        guard let args = arguments as? [String: Int],
              let year = args["year"], let month = args["month"], let day = args["day"] else {
            return FlutterError(code: "INVALID_ARGUMENT", message: "Expected local calendar day", details: nil)
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let date = DateComponents(calendar: calendar, timeZone: .current, year: year, month: month, day: day)
        active = true
        let handler: (HKActivitySummaryQuery, [HKActivitySummary]?, Error?) -> Void = { [weak self] _, summaries, error in
            DispatchQueue.main.async {
                guard self?.active == true else { return }
                if let error = error {
                    events(FlutterError(code: "ACTIVITY_SUMMARY_QUERY", message: error.localizedDescription, details: nil))
                } else {
                    events(summaries?.first.map(Self.encode))
                }
            }
        }
        let query = HKActivitySummaryQuery(predicate: HKQuery.predicateForActivitySummary(with: date), resultsHandler: handler)
        query.updateHandler = handler
        self.query = query
        store.execute(query)
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        active = false
        if let query = query { store.stop(query) }
        query = nil
        onDispose()
        return nil
    }

    deinit {
        if let query = query { store.stop(query) }
    }

    private static func encode(_ summary: HKActivitySummary) -> [String: Any] {
        func number(_ quantity: HKQuantity?, _ unit: HKUnit) -> Any {
            guard let quantity = quantity else { return NSNull() }
            return quantity.doubleValue(for: unit)
        }
        var data: [String: Any] = [
            "moveMode": "activeEnergy",
            "activeEnergyBurned": number(summary.activeEnergyBurned, .kilocalorie()),
            "activeEnergyBurnedGoal": number(summary.activeEnergyBurnedGoal, .kilocalorie()),
            "appleExerciseTime": number(summary.appleExerciseTime, .minute()),
            "appleStandHours": number(summary.appleStandHours, .count()),
        ]
        if #available(iOS 14.0, *) {
            data["moveMode"] = summary.activityMoveMode == .appleMoveTime ? "appleMoveTime" : "activeEnergy"
            data["appleMoveTime"] = number(summary.appleMoveTime, .minute())
            data["appleMoveTimeGoal"] = number(summary.appleMoveTimeGoal, .minute())
        }
        if #available(iOS 16.0, *) {
            data["exerciseTimeGoal"] = number(summary.exerciseTimeGoal, .minute())
            data["standHoursGoal"] = number(summary.standHoursGoal, .count())
        } else {
            data["exerciseTimeGoal"] = number(summary.appleExerciseTimeGoal, .minute())
            data["standHoursGoal"] = number(summary.appleStandHoursGoal, .count())
        }
        return data
    }
}
