import SwiftUI
import SwiftData
import Combine

struct ActiveWorkoutView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Bindable var workout: Workout

    @AppStorage("weightUnit") private var weightUnit = "lb"
    @AppStorage("restDuration") private var restDuration = 90
    @AppStorage("autoStartRest") private var autoStartRest = true

    @State private var showExercisePicker = false
    @State private var supersetMode = false
    @State private var selectedIDs: Set<PersistentIdentifier> = []
    @State private var restEndDate: Date?
    @State private var restRemaining = 0
    @State private var showFinishConfirm = false
    @State private var showDiscardConfirm = false
    @State private var showEmptyFinishAlert = false

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            List {
                detailsSection

                ForEach(workout.exerciseGroups, id: \.first!.persistentModelID) { group in
                    Section {
                        ForEach(group, id: \.persistentModelID) { item in
                            ExerciseRows(
                                item: item,
                                unit: weightUnit,
                                supersetMode: supersetMode,
                                isSelected: selectedIDs.contains(item.persistentModelID),
                                onSelect: { toggleSelection(item) },
                                onSetCompleted: { completed in
                                    if completed && autoStartRest {
                                        startRest()
                                    }
                                }
                            )
                        }
                    } header: {
                        groupHeader(for: group)
                    }
                }

                Section {
                    Button {
                        showExercisePicker = true
                    } label: {
                        Label("Add Exercise", systemImage: "plus.circle.fill")
                            .font(.headline)
                    }
                    if workout.exercises.count >= 2 && !supersetMode {
                        Button {
                            supersetMode = true
                            selectedIDs = []
                        } label: {
                            Label("Create Superset", systemImage: "link")
                        }
                    }
                }
            }
            .navigationTitle(workout.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Picker("Workout Type", selection: $workout.type) {
                            ForEach(WorkoutType.allCases) { type in
                                Label(type.rawValue, systemImage: type.icon).tag(type)
                            }
                        }
                        Button {
                            startRest()
                        } label: {
                            Label("Start Rest Timer", systemImage: "timer")
                        }
                        Divider()
                        Button(role: .destructive) {
                            showDiscardConfirm = true
                        } label: {
                            Label("Discard Workout", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 4) {
                        Image(systemName: "stopwatch")
                            .font(.caption)
                        Text(workout.startTime ?? workout.date, style: .timer)
                            .monospacedDigit()
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Finish") {
                        finishTapped()
                    }
                    .fontWeight(.bold)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { hideKeyboard() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                bottomBar
            }
            .sheet(isPresented: $showExercisePicker) {
                ExercisePickerView { exercises, asSuperset in
                    addExercises(exercises, asSuperset: asSuperset)
                }
            }
            .confirmationDialog("Finish workout?", isPresented: $showFinishConfirm, titleVisibility: .visible) {
                Button("Finish Workout") { finish() }
            }
            .confirmationDialog("Discard this workout and all its sets?",
                                isPresented: $showDiscardConfirm, titleVisibility: .visible) {
                Button("Discard Workout", role: .destructive) { discard() }
            }
            .alert("No completed sets", isPresented: $showEmptyFinishAlert) {
                Button("Discard Workout", role: .destructive) { discard() }
                Button("Finish Anyway") { finish() }
                Button("Keep Going", role: .cancel) {}
            } message: {
                Text("You haven't checked off any sets yet.")
            }
            .onReceive(timer) { _ in
                tickRestTimer()
            }
        }
    }

    // MARK: - Sections

    private var detailsSection: some View {
        Section {
            TextField("Workout name (optional)", text: $workout.name)
            TextField("Notes", text: $workout.notes, axis: .vertical)
                .lineLimit(1...4)
        }
    }

    @ViewBuilder
    private func groupHeader(for group: [WorkoutExercise]) -> some View {
        if let sid = group.first?.supersetID, group.count > 1 {
            Label("Superset \(workout.supersetLabel(for: sid))", systemImage: "link")
                .font(.caption.bold())
                .foregroundStyle(workout.supersetColor(for: sid))
        }
    }

    @ViewBuilder
    private var bottomBar: some View {
        if supersetMode {
            HStack {
                Button("Cancel") {
                    supersetMode = false
                    selectedIDs = []
                }
                Spacer()
                Text("Tap exercises to group")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Group \(selectedIDs.count)") {
                    groupSelectedAsSuperset()
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedIDs.count < 2)
            }
            .padding()
            .background(.ultraThinMaterial)
        } else if restEndDate != nil {
            HStack(spacing: 16) {
                Image(systemName: "timer")
                    .foregroundStyle(.orange)
                Text(formatRestTime(restRemaining))
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
                Spacer()
                Button("-15s") { adjustRest(by: -15) }
                    .buttonStyle(.bordered)
                Button("+15s") { adjustRest(by: 15) }
                    .buttonStyle(.bordered)
                Button {
                    restEndDate = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
            .background(.ultraThinMaterial)
        }
    }

    // MARK: - Exercises

    private func addExercises(_ exercises: [Exercise], asSuperset: Bool) {
        let supersetID = (asSuperset && exercises.count >= 2) ? UUID() : nil
        var order = (workout.exercises.map(\.order).max() ?? -1) + 1
        for exercise in exercises {
            let item = WorkoutExercise(order: order, exercise: exercise)
            item.supersetID = supersetID
            item.workout = workout
            modelContext.insert(item)

            // Pre-fill sets from the last time this exercise was performed.
            if let previous = exercise.lastPerformance(excluding: workout) {
                for (index, prevSet) in previous.sortedSets.enumerated() {
                    let set = ExerciseSet(order: index, reps: prevSet.reps, weight: prevSet.weight)
                    set.workoutExercise = item
                    modelContext.insert(set)
                }
            } else {
                let set = ExerciseSet(order: 0)
                set.workoutExercise = item
                modelContext.insert(set)
            }
            order += 1
        }
        Haptics.tap()
    }

    // MARK: - Supersets

    private func toggleSelection(_ item: WorkoutExercise) {
        if selectedIDs.contains(item.persistentModelID) {
            selectedIDs.remove(item.persistentModelID)
        } else {
            selectedIDs.insert(item.persistentModelID)
        }
    }

    private func groupSelectedAsSuperset() {
        let all = workout.sortedExercises
        let selected = all.filter { selectedIDs.contains($0.persistentModelID) }
        guard selected.count >= 2 else { return }

        let supersetID = UUID()
        selected.forEach { $0.supersetID = supersetID }

        // Reorder so the superset members sit next to each other,
        // starting where the first selected exercise was.
        let others = all.filter { !selectedIDs.contains($0.persistentModelID) }
        let firstSelectedIndex = all.firstIndex { selectedIDs.contains($0.persistentModelID) } ?? 0
        let insertPosition = min(firstSelectedIndex, others.count)
        let reordered = Array(others[0..<insertPosition]) + selected + Array(others[insertPosition...])
        for (index, item) in reordered.enumerated() {
            item.order = index
        }

        supersetMode = false
        selectedIDs = []
        Haptics.success()
    }

    // MARK: - Rest timer

    private func startRest() {
        restEndDate = Date().addingTimeInterval(TimeInterval(restDuration))
        restRemaining = restDuration
    }

    private func adjustRest(by seconds: Int) {
        guard let end = restEndDate else { return }
        restEndDate = end.addingTimeInterval(TimeInterval(seconds))
        tickRestTimer()
    }

    private func tickRestTimer() {
        guard let end = restEndDate else { return }
        let remaining = max(0, Int(end.timeIntervalSinceNow.rounded()))
        restRemaining = remaining
        if remaining == 0 {
            restEndDate = nil
            Haptics.success()
        }
    }

    // MARK: - Finish / discard

    private func finishTapped() {
        hideKeyboard()
        if workout.completedSetCount == 0 {
            showEmptyFinishAlert = true
        } else {
            showFinishConfirm = true
        }
    }

    private func finish() {
        workout.endTime = .now
        if workout.startTime == nil {
            workout.startTime = workout.date
        }
        Haptics.success()
        dismiss()
    }

    private func discard() {
        modelContext.delete(workout)
        dismiss()
    }
}

// MARK: - Rows for one exercise (header + sets + add set)

private struct ExerciseRows: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var item: WorkoutExercise
    let unit: String
    let supersetMode: Bool
    let isSelected: Bool
    let onSelect: () -> Void
    let onSetCompleted: (Bool) -> Void

    var body: some View {
        headerRow
        ForEach(item.sortedSets, id: \.persistentModelID) { set in
            SetRow(set: set, unit: unit, onComplete: onSetCompleted)
        }
        .onDelete(perform: deleteSets)
        Button {
            addSet()
        } label: {
            Label("Add Set", systemImage: "plus")
                .font(.subheadline)
        }
    }

    private var headerRow: some View {
        HStack {
            if supersetMode {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                    .font(.title3)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.headline)
                if let last = lastSummary {
                    Text(last)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            if !supersetMode {
                Menu {
                    Button {
                        move(-1)
                    } label: {
                        Label("Move Up", systemImage: "arrow.up")
                    }
                    Button {
                        move(1)
                    } label: {
                        Label("Move Down", systemImage: "arrow.down")
                    }
                    if item.supersetID != nil {
                        Button {
                            removeFromSuperset()
                        } label: {
                            Label("Remove from Superset", systemImage: "link.badge.plus")
                        }
                    }
                    Divider()
                    Button(role: .destructive) {
                        modelContext.delete(item)
                    } label: {
                        Label("Remove Exercise", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if supersetMode { onSelect() }
        }
    }

    private var lastSummary: String? {
        guard let previous = item.exercise?.lastPerformance(excluding: item.workout),
              let date = previous.workout?.date else { return nil }
        let sets = previous.sortedSets
            .filter(\.isCompleted)
            .map { "\(formatWeight($0.weight))×\($0.reps)" }
            .joined(separator: ", ")
        guard !sets.isEmpty else { return nil }
        return "Last (\(date.formatted(date: .abbreviated, time: .omitted))): \(sets) \(unit)"
    }

    private func addSet() {
        let lastSet = item.sortedSets.last
        let set = ExerciseSet(
            order: (item.sets.map(\.order).max() ?? -1) + 1,
            reps: lastSet?.reps ?? 10,
            weight: lastSet?.weight ?? 0
        )
        set.workoutExercise = item
        modelContext.insert(set)
    }

    private func deleteSets(at offsets: IndexSet) {
        let sorted = item.sortedSets
        for offset in offsets {
            modelContext.delete(sorted[offset])
        }
    }

    private func move(_ delta: Int) {
        guard let workout = item.workout else { return }
        var list = workout.sortedExercises
        guard let index = list.firstIndex(where: { $0 === item }) else { return }
        let target = index + delta
        guard list.indices.contains(target) else { return }
        list.swapAt(index, target)
        for (newOrder, exercise) in list.enumerated() {
            exercise.order = newOrder
        }
    }

    private func removeFromSuperset() {
        guard let workout = item.workout, let sid = item.supersetID else { return }
        item.supersetID = nil
        // Dissolve the superset if only one member remains.
        let remaining = workout.exercises.filter { $0.supersetID == sid }
        if remaining.count < 2 {
            remaining.forEach { $0.supersetID = nil }
        }
    }
}

// MARK: - One set row

private struct SetRow: View {
    @Bindable var set: ExerciseSet
    let unit: String
    let onComplete: (Bool) -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text("\((set.workoutExercise?.sortedSets.firstIndex(where: { $0 === set }) ?? 0) + 1)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 24)

            TextField("0", value: $set.weight, format: .number.precision(.fractionLength(0...2)))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .textFieldStyle(.roundedBorder)
                .frame(width: 72)
            Text(unit)
                .font(.caption)
                .foregroundStyle(.secondary)

            TextField("0", value: $set.reps, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .textFieldStyle(.roundedBorder)
                .frame(width: 56)
            Text("reps")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            Button {
                set.isCompleted.toggle()
                if set.isCompleted { Haptics.tap() }
                onComplete(set.isCompleted)
            } label: {
                Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(set.isCompleted ? .green : .secondary)
            }
            .buttonStyle(.borderless)
        }
        .listRowBackground(
            set.isCompleted
                ? Color.green.opacity(0.12)
                : Color(.secondarySystemGroupedBackground)
        )
    }
}
