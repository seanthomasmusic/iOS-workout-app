import Foundation
import SwiftData
import SwiftUI

// MARK: - Workout Type

enum WorkoutType: String, CaseIterable, Codable, Identifiable {
    case push = "Push"
    case pull = "Pull"
    case legs = "Legs"
    case upperBody = "Upper Body"
    case lowerBody = "Lower Body"
    case fullBody = "Full Body"
    case cardio = "Cardio"
    case core = "Core"
    case mobility = "Mobility"
    case other = "Other"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .push: return "figure.strengthtraining.traditional"
        case .pull: return "figure.play"
        case .legs: return "figure.strengthtraining.functional"
        case .upperBody: return "figure.arms.open"
        case .lowerBody: return "figure.walk"
        case .fullBody: return "figure.mixed.cardio"
        case .cardio: return "figure.run"
        case .core: return "figure.core.training"
        case .mobility: return "figure.flexibility"
        case .other: return "dumbbell.fill"
        }
    }

    var color: Color {
        switch self {
        case .push: return .red
        case .pull: return .blue
        case .legs: return .orange
        case .upperBody: return .purple
        case .lowerBody: return .brown
        case .fullBody: return .green
        case .cardio: return .pink
        case .core: return .yellow
        case .mobility: return .teal
        case .other: return .gray
        }
    }
}

// MARK: - Workout

@Model
final class Workout {
    var date: Date = Date()
    var name: String = ""
    var typeRaw: String = WorkoutType.other.rawValue
    var notes: String = ""
    var startTime: Date?
    var endTime: Date?
    var isTemplate: Bool = false

    @Relationship(deleteRule: .cascade, inverse: \WorkoutExercise.workout)
    var exercises: [WorkoutExercise] = []

    init(date: Date = .now, name: String = "", type: WorkoutType = .other, isTemplate: Bool = false) {
        self.date = date
        self.name = name
        self.typeRaw = type.rawValue
        self.isTemplate = isTemplate
    }

    var type: WorkoutType {
        get { WorkoutType(rawValue: typeRaw) ?? .other }
        set { typeRaw = newValue.rawValue }
    }

    var displayName: String {
        name.isEmpty ? type.rawValue : name
    }

    var isActive: Bool {
        !isTemplate && endTime == nil
    }

    var sortedExercises: [WorkoutExercise] {
        exercises.sorted { $0.order < $1.order }
    }

    /// Consecutive exercises sharing a superset ID are grouped together.
    var exerciseGroups: [[WorkoutExercise]] {
        var groups: [[WorkoutExercise]] = []
        for item in sortedExercises {
            if let sid = item.supersetID,
               let lastSID = groups.last?.last?.supersetID,
               sid == lastSID {
                groups[groups.count - 1].append(item)
            } else {
                groups.append([item])
            }
        }
        return groups
    }

    /// "A", "B", ... based on order of appearance of the superset in the workout.
    func supersetLabel(for id: UUID) -> String {
        var seen: [UUID] = []
        for item in sortedExercises {
            if let sid = item.supersetID, !seen.contains(sid) {
                seen.append(sid)
            }
        }
        if let index = seen.firstIndex(of: id), index < 26 {
            return String(UnicodeScalar(UInt8(65 + index)))
        }
        return "?"
    }

    func supersetColor(for id: UUID) -> Color {
        let palette: [Color] = [.blue, .purple, .orange, .teal, .pink, .indigo]
        var seen: [UUID] = []
        for item in sortedExercises {
            if let sid = item.supersetID, !seen.contains(sid) {
                seen.append(sid)
            }
        }
        let index = seen.firstIndex(of: id) ?? 0
        return palette[index % palette.count]
    }

    var completedSetCount: Int {
        exercises.reduce(0) { $0 + $1.sets.filter(\.isCompleted).count }
    }

    var totalSetCount: Int {
        exercises.reduce(0) { $0 + $1.sets.count }
    }

    var totalVolume: Double {
        exercises.reduce(0) { total, item in
            total + item.sets.filter(\.isCompleted).reduce(0) { $0 + $1.weight * Double($1.reps) }
        }
    }

    var duration: TimeInterval? {
        guard let start = startTime, let end = endTime else { return nil }
        return end.timeIntervalSince(start)
    }

    /// Deep-copies the workout structure. Sets keep weight/reps but are marked incomplete.
    func duplicated(asTemplate: Bool, in context: ModelContext) -> Workout {
        let copy = Workout(date: .now, name: name, type: type, isTemplate: asTemplate)
        if !asTemplate {
            copy.startTime = .now
        }
        context.insert(copy)
        for item in sortedExercises {
            let newItem = WorkoutExercise(order: item.order, exercise: item.exercise)
            newItem.supersetID = item.supersetID
            newItem.workout = copy
            context.insert(newItem)
            for set in item.sortedSets {
                let newSet = ExerciseSet(order: set.order, reps: set.reps, weight: set.weight)
                newSet.workoutExercise = newItem
                context.insert(newSet)
            }
        }
        return copy
    }
}

// MARK: - Workout Exercise (an exercise performed within a workout)

@Model
final class WorkoutExercise {
    var order: Int = 0
    var supersetID: UUID?
    var exercise: Exercise?
    var workout: Workout?

    @Relationship(deleteRule: .cascade, inverse: \ExerciseSet.workoutExercise)
    var sets: [ExerciseSet] = []

    init(order: Int, exercise: Exercise?) {
        self.order = order
        self.exercise = exercise
    }

    var sortedSets: [ExerciseSet] {
        sets.sorted { $0.order < $1.order }
    }

    var name: String {
        exercise?.name ?? "Deleted Exercise"
    }
}

// MARK: - Set

@Model
final class ExerciseSet {
    var order: Int = 0
    var reps: Int = 10
    var weight: Double = 0
    var isCompleted: Bool = false
    var workoutExercise: WorkoutExercise?

    init(order: Int, reps: Int = 10, weight: Double = 0) {
        self.order = order
        self.reps = reps
        self.weight = weight
    }
}

// MARK: - Exercise (library entry)

@Model
final class Exercise {
    var name: String = ""
    var muscleGroup: String = "Other"
    var isCustom: Bool = false

    @Relationship(deleteRule: .nullify, inverse: \WorkoutExercise.exercise)
    var usages: [WorkoutExercise] = []

    init(name: String, muscleGroup: String, isCustom: Bool = false) {
        self.name = name
        self.muscleGroup = muscleGroup
        self.isCustom = isCustom
    }

    /// Most recent finished, non-template performance with at least one completed set.
    func lastPerformance(excluding current: Workout?) -> WorkoutExercise? {
        usages
            .filter { item in
                guard let workout = item.workout else { return false }
                if let current, workout === current { return false }
                return !workout.isTemplate
                    && workout.endTime != nil
                    && item.sets.contains(where: \.isCompleted)
            }
            .max { ($0.workout?.date ?? .distantPast) < ($1.workout?.date ?? .distantPast) }
    }

    /// Heaviest completed set ever logged for this exercise.
    var personalRecord: (weight: Double, reps: Int)? {
        let completed = usages
            .filter { $0.workout?.isTemplate == false && $0.workout?.endTime != nil }
            .flatMap { $0.sets.filter(\.isCompleted) }
        guard let best = completed.max(by: { $0.weight < $1.weight }), best.weight > 0 else {
            return nil
        }
        return (best.weight, best.reps)
    }
}

let muscleGroups: [String] = [
    "Chest", "Back", "Shoulders", "Biceps", "Triceps", "Forearms",
    "Quads", "Hamstrings", "Glutes", "Calves", "Core", "Cardio",
    "Full Body", "Other"
]
