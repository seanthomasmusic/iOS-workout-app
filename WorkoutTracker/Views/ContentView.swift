import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var appModel = AppModel()

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Workout", systemImage: "dumbbell.fill") }
            CalendarView()
                .tabItem { Label("Calendar", systemImage: "calendar") }
            ExerciseLibraryView()
                .tabItem { Label("Exercises", systemImage: "list.bullet") }
            StatsView()
                .tabItem { Label("Stats", systemImage: "chart.bar.fill") }
        }
        .environment(appModel)
        .fullScreenCover(item: $appModel.activeWorkout) { workout in
            ActiveWorkoutView(workout: workout)
        }
        .task {
            SeedData.seedIfNeeded(modelContext)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Workout.self, WorkoutExercise.self, ExerciseSet.self, Exercise.self],
                        inMemory: true)
}
