import SwiftUI
import SwiftData

struct ExerciseLibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @State private var search = ""
    @State private var showNewExercise = false

    private var filtered: [Exercise] {
        guard !search.isEmpty else { return exercises }
        return exercises.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(groupedByMuscle(filtered)) { section in
                    Section(section.group) {
                        ForEach(section.items) { exercise in
                            NavigationLink {
                                ExerciseStatsView(exercise: exercise)
                            } label: {
                                VStack(alignment: .leading) {
                                    HStack(spacing: 6) {
                                        Text(exercise.name)
                                        if exercise.isCustom {
                                            Text("Custom")
                                                .font(.caption2)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.accentColor.opacity(0.15),
                                                            in: Capsule())
                                        }
                                    }
                                    if let pr = exercise.personalRecord {
                                        Text("PR: \(formatWeight(pr.weight)) × \(pr.reps)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                        .onDelete { offsets in
                            for offset in offsets {
                                modelContext.delete(section.items[offset])
                            }
                        }
                    }
                }
            }
            .searchable(text: $search, prompt: "Search exercises")
            .navigationTitle("Exercises")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNewExercise = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showNewExercise) {
                NewExerciseSheet()
            }
            .overlay {
                if exercises.isEmpty {
                    ContentUnavailableView("No exercises",
                                           systemImage: "dumbbell",
                                           description: Text("Tap + to add your first exercise."))
                }
            }
        }
    }
}
