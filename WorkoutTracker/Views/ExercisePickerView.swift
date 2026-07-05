import SwiftUI
import SwiftData

/// Multi-select exercise picker. Selection order is preserved so supersets
/// follow the order you tapped.
struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @State private var search = ""
    @State private var selected: [Exercise] = []
    @State private var showNewExercise = false

    var onAdd: ([Exercise], Bool) -> Void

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
                            Button {
                                toggle(exercise)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(exercise.name)
                                            .foregroundStyle(.primary)
                                        if let pr = exercise.personalRecord {
                                            Text("PR: \(formatWeight(pr.weight)) × \(pr.reps)")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    if let index = selected.firstIndex(where: { $0 === exercise }) {
                                        Image(systemName: "\(index + 1).circle.fill")
                                            .foregroundStyle(Color.accentColor)
                                            .font(.title3)
                                    } else {
                                        Image(systemName: "circle")
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $search, prompt: "Search exercises")
            .navigationTitle("Add Exercises")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNewExercise = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showNewExercise) {
                NewExerciseSheet { newExercise in
                    selected.append(newExercise)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !selected.isEmpty {
                    HStack(spacing: 12) {
                        Button {
                            onAdd(selected, false)
                            dismiss()
                        } label: {
                            Text("Add \(selected.count)")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)

                        if selected.count >= 2 {
                            Button {
                                onAdd(selected, true)
                                dismiss()
                            } label: {
                                Label("Superset", systemImage: "link")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .padding()
                    .background(.ultraThinMaterial)
                }
            }
        }
    }

    private func toggle(_ exercise: Exercise) {
        if let index = selected.firstIndex(where: { $0 === exercise }) {
            selected.remove(at: index)
        } else {
            selected.append(exercise)
        }
    }
}

// MARK: - New custom exercise

struct NewExerciseSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var name = ""
    @State private var muscleGroup = "Chest"

    var onCreate: ((Exercise) -> Void)? = nil

    var body: some View {
        NavigationStack {
            Form {
                TextField("Exercise name", text: $name)
                Picker("Muscle group", selection: $muscleGroup) {
                    ForEach(muscleGroups, id: \.self) { group in
                        Text(group).tag(group)
                    }
                }
            }
            .navigationTitle("New Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        let exercise = Exercise(
                            name: name.trimmingCharacters(in: .whitespaces),
                            muscleGroup: muscleGroup,
                            isCustom: true
                        )
                        modelContext.insert(exercise)
                        onCreate?(exercise)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .presentationDetents([.medium])
        }
    }
}
