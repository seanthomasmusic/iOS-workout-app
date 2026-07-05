import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppModel.self) private var appModel

    @Query(filter: #Predicate<Workout> { $0.endTime == nil && $0.isTemplate == false },
           sort: \Workout.date, order: .reverse)
    private var unfinished: [Workout]

    @Query(filter: #Predicate<Workout> { $0.isTemplate == true },
           sort: \Workout.name)
    private var templates: [Workout]

    @Query(filter: #Predicate<Workout> { $0.endTime != nil && $0.isTemplate == false },
           sort: \Workout.date, order: .reverse)
    private var finished: [Workout]

    @State private var showSettings = false

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        NavigationStack {
            List {
                if let active = unfinished.first {
                    Section {
                        Button {
                            appModel.activeWorkout = active
                        } label: {
                            HStack {
                                Image(systemName: "play.circle.fill")
                                    .font(.title)
                                    .foregroundStyle(.green)
                                VStack(alignment: .leading) {
                                    Text("Resume \(active.displayName)")
                                        .font(.headline)
                                    Text("Started \(active.date.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    } header: {
                        Text("In Progress")
                    }
                }

                Section {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(WorkoutType.allCases) { type in
                            Button {
                                startWorkout(type: type)
                            } label: {
                                HStack {
                                    Image(systemName: type.icon)
                                        .foregroundStyle(type.color)
                                        .frame(width: 28)
                                    Text(type.rawValue)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(.primary)
                                    Spacer(minLength: 0)
                                }
                                .padding(.vertical, 12)
                                .padding(.horizontal, 10)
                                .background(type.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                    .listRowBackground(Color.clear)
                } header: {
                    Text("Start a Workout")
                }

                if !templates.isEmpty {
                    Section {
                        ForEach(templates) { template in
                            Button {
                                startFromTemplate(template)
                            } label: {
                                HStack {
                                    Image(systemName: template.type.icon)
                                        .foregroundStyle(template.type.color)
                                        .frame(width: 28)
                                    VStack(alignment: .leading) {
                                        Text(template.displayName)
                                            .foregroundStyle(.primary)
                                        Text("\(template.exercises.count) exercises")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "play.fill")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .contextMenu {
                                Button(role: .destructive) {
                                    modelContext.delete(template)
                                } label: {
                                    Label("Delete Template", systemImage: "trash")
                                }
                            }
                        }
                    } header: {
                        Text("Templates")
                    }
                }

                if !finished.isEmpty {
                    Section {
                        ForEach(finished.prefix(5)) { workout in
                            NavigationLink {
                                WorkoutDetailView(workout: workout)
                            } label: {
                                HStack {
                                    Image(systemName: workout.type.icon)
                                        .foregroundStyle(workout.type.color)
                                        .frame(width: 28)
                                    VStack(alignment: .leading) {
                                        Text(workout.displayName)
                                        Text(workout.date.formatted(date: .abbreviated, time: .omitted))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text("\(workout.completedSetCount) sets")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .contextMenu {
                                Button {
                                    appModel.activeWorkout = workout.duplicated(asTemplate: false, in: modelContext)
                                } label: {
                                    Label("Repeat Workout", systemImage: "arrow.counterclockwise")
                                }
                            }
                        }
                    } header: {
                        Text("Recent")
                    }
                }
            }
            .navigationTitle("Workout")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
    }

    private func startWorkout(type: WorkoutType) {
        let workout = Workout(date: .now, type: type)
        workout.startTime = .now
        modelContext.insert(workout)
        Haptics.tap()
        appModel.activeWorkout = workout
    }

    private func startFromTemplate(_ template: Workout) {
        Haptics.tap()
        appModel.activeWorkout = template.duplicated(asTemplate: false, in: modelContext)
    }
}
