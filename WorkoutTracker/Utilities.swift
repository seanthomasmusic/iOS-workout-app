import SwiftUI
import UIKit

// MARK: - App-wide state

@Observable
final class AppModel {
    /// When set, the full-screen active workout session is presented.
    var activeWorkout: Workout?
}

// MARK: - Exercise grouping

struct ExerciseSection: Identifiable {
    let group: String
    let items: [Exercise]
    var id: String { group }
}

/// Groups exercises by muscle group, in the canonical `muscleGroups` order.
func groupedByMuscle(_ list: [Exercise]) -> [ExerciseSection] {
    let dict = Dictionary(grouping: list, by: \.muscleGroup)
    var sections = muscleGroups.compactMap { group -> ExerciseSection? in
        guard let items = dict[group], !items.isEmpty else { return nil }
        return ExerciseSection(group: group, items: items)
    }
    // Custom muscle group names not in the canonical list go at the end.
    let known = Set(muscleGroups)
    for (group, items) in dict where !known.contains(group) {
        sections.append(ExerciseSection(group: group, items: items))
    }
    return sections
}

// MARK: - Haptics

enum Haptics {
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

// MARK: - Formatting

/// "135", "62.5" — drops the trailing ".0".
func formatWeight(_ weight: Double) -> String {
    if weight == weight.rounded() {
        return String(Int(weight))
    }
    return String(format: "%.1f", weight)
}

func formatDuration(_ interval: TimeInterval) -> String {
    let minutes = Int(interval) / 60
    let hours = minutes / 60
    if hours > 0 {
        return "\(hours)h \(minutes % 60)m"
    }
    return "\(minutes)m"
}

func formatRestTime(_ seconds: Int) -> String {
    String(format: "%d:%02d", seconds / 60, seconds % 60)
}

// MARK: - Keyboard

func hideKeyboard() {
    UIApplication.shared.sendAction(
        #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil
    )
}
