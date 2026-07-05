import SwiftUI
import SwiftData

struct WorkoutDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var appModel
    @Bindable var workout: Workout

    @AppStorage("weightUnit") private var weightUnit = "lb"
    @State private var showDeleteConfirm = false

    var body: some View {
        List {
            Section {
                LabeledContent("Date", value: workout.date.formatted(date: .abbreviated, time: .shortened))
                LabeledContent("Type", value: workout.type.rawValue)
                if let duration = workout.duration {
                    LabeledContent("Duration", value: formatDuration(duration))
                }
                LabeledContent("Sets", value: "\(workout.completedSetCount) completed")
                if workout.totalVolume > 0 {
                    LabeledContent("Volume", value: "\(formatWeight(workout.totalVolume)) \(weightUnit)")
                }
            }

            Section("Notes") {
                TextField("Notes", text: $workout.notes, axis: .vertical)
                    .lineLimit(1...6)
            }

            ForEach(workout.exerciseGroups, id: \.first!.persistentModelID) { group in
                Section {
                    ForEach(group, id: \.persistentModelID) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.name)
                                .font(.headline)
                            ForEach(item.sortedSets, id: \.persistentModelID) { set in
                                HStack {
                                    Text("Set \(item.sortedSets.firstIndex(where: { $0 === set })! + 1)")
                                        .foregroundStyle(.secondary)
                                    Text("\(formatWeight(set.weight)) \(weightUnit) × \(set.reps)")
                                    Spacer()
                                    if set.isCompleted {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.green)
                                    } else {
                                        Image(systemName: "circle.dashed")
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .font(.subheadline)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                } header: {
                    if let sid = group.first?.supersetID, group.count > 1 {
                        Label("Superset \(workout.supersetLabel(for: sid))", systemImage: "link")
                            .font(.caption.bold())
                            .foregroundStyle(workout.supersetColor(for: sid))
                    }
                }
            }
        }
        .navigationTitle(workout.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if workout.isActive {
                        Button {
                            appModel.activeWorkout = workout
                        } label: {
                            Label("Resume Workout", systemImage: "play.fill")
                        }
                    } else {
                        Button {
                            appModel.activeWorkout = workout.duplicated(asTemplate: false, in: modelContext)
                        } label: {
                            Label("Repeat Workout", systemImage: "arrow.counterclockwise")
                        }
                        Button {
                            _ = workout.duplicated(asTemplate: true, in: modelContext)
                            Haptics.success()
                        } label: {
                            Label("Save as Template", systemImage: "square.on.square")
                        }
                    }
                    Divider()
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Delete Workout", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .confirmationDialog("Delete this workout?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete Workout", role: .destructive) {
                modelContext.delete(workout)
                dismiss()
            }
        }
    }
}
