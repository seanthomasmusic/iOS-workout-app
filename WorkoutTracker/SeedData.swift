import Foundation
import SwiftData

enum SeedData {
    static func seedIfNeeded(_ context: ModelContext) {
        let descriptor = FetchDescriptor<Exercise>()
        let count = (try? context.fetchCount(descriptor)) ?? 0
        guard count == 0 else { return }

        for (name, group) in defaultExercises {
            context.insert(Exercise(name: name, muscleGroup: group))
        }
    }

    static let defaultExercises: [(String, String)] = [
        // Chest
        ("Bench Press", "Chest"),
        ("Incline Bench Press", "Chest"),
        ("Dumbbell Bench Press", "Chest"),
        ("Incline Dumbbell Press", "Chest"),
        ("Chest Fly", "Chest"),
        ("Cable Crossover", "Chest"),
        ("Push-Up", "Chest"),
        ("Dip", "Chest"),
        // Back
        ("Deadlift", "Back"),
        ("Pull-Up", "Back"),
        ("Chin-Up", "Back"),
        ("Lat Pulldown", "Back"),
        ("Barbell Row", "Back"),
        ("Dumbbell Row", "Back"),
        ("Seated Cable Row", "Back"),
        ("Face Pull", "Back"),
        ("Back Extension", "Back"),
        // Shoulders
        ("Overhead Press", "Shoulders"),
        ("Dumbbell Shoulder Press", "Shoulders"),
        ("Arnold Press", "Shoulders"),
        ("Lateral Raise", "Shoulders"),
        ("Front Raise", "Shoulders"),
        ("Rear Delt Fly", "Shoulders"),
        ("Shrug", "Shoulders"),
        // Biceps
        ("Barbell Curl", "Biceps"),
        ("Dumbbell Curl", "Biceps"),
        ("Hammer Curl", "Biceps"),
        ("Preacher Curl", "Biceps"),
        ("Cable Curl", "Biceps"),
        // Triceps
        ("Close-Grip Bench Press", "Triceps"),
        ("Skull Crusher", "Triceps"),
        ("Triceps Pushdown", "Triceps"),
        ("Overhead Triceps Extension", "Triceps"),
        // Quads
        ("Squat", "Quads"),
        ("Front Squat", "Quads"),
        ("Goblet Squat", "Quads"),
        ("Leg Press", "Quads"),
        ("Leg Extension", "Quads"),
        ("Bulgarian Split Squat", "Quads"),
        ("Walking Lunge", "Quads"),
        // Hamstrings
        ("Romanian Deadlift", "Hamstrings"),
        ("Leg Curl", "Hamstrings"),
        ("Good Morning", "Hamstrings"),
        // Glutes
        ("Hip Thrust", "Glutes"),
        ("Glute Bridge", "Glutes"),
        ("Cable Kickback", "Glutes"),
        // Calves
        ("Standing Calf Raise", "Calves"),
        ("Seated Calf Raise", "Calves"),
        // Core
        ("Plank", "Core"),
        ("Crunch", "Core"),
        ("Hanging Leg Raise", "Core"),
        ("Russian Twist", "Core"),
        ("Ab Wheel Rollout", "Core"),
        ("Cable Crunch", "Core"),
        // Cardio
        ("Treadmill Run", "Cardio"),
        ("Incline Walk", "Cardio"),
        ("Cycling", "Cardio"),
        ("Rowing Machine", "Cardio"),
        ("Stair Climber", "Cardio"),
        ("Jump Rope", "Cardio"),
        ("Elliptical", "Cardio")
    ]
}
