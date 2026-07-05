import SwiftUI
import SwiftData
import Charts

struct StatsView: View {
    @Query(filter: #Predicate<Workout> { $0.endTime != nil && $0.isTemplate == false },
           sort: \Workout.date, order: .reverse)
    private var finished: [Workout]

    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @AppStorage("weightUnit") private var weightUnit = "lb"

    private var calendar: Calendar { Calendar.current }

    // MARK: - Derived stats

    private var workoutsThisWeek: Int {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: .now) else { return 0 }
        return finished.filter { week.contains($0.date) }.count
    }

    private var workoutsThisMonth: Int {
        guard let month = calendar.dateInterval(of: .month, for: .now) else { return 0 }
        return finished.filter { month.contains($0.date) }.count
    }

    /// Consecutive weeks (including this one) with at least one workout.
    private var weekStreak: Int {
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: .now)?.start else { return 0 }
        let weekStarts = Set(finished.compactMap {
            calendar.dateInterval(of: .weekOfYear, for: $0.date)?.start
        })
        var streak = 0
        var week = thisWeek
        while weekStarts.contains(week) {
            streak += 1
            guard let previous = calendar.date(byAdding: .weekOfYear, value: -1, to: week) else { break }
            week = previous
        }
        return streak
    }

    private struct WeekVolume: Identifiable {
        let weekStart: Date
        let volume: Double
        var id: Date { weekStart }
    }

    private var weeklyVolume: [WeekVolume] {
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: .now)?.start else { return [] }
        var weeks: [WeekVolume] = []
        for offset in (0..<8).reversed() {
            guard let weekStart = calendar.date(byAdding: .weekOfYear, value: -offset, to: thisWeek),
                  let weekEnd = calendar.date(byAdding: .weekOfYear, value: 1, to: weekStart) else { continue }
            let volume = finished
                .filter { $0.date >= weekStart && $0.date < weekEnd }
                .reduce(0) { $0 + $1.totalVolume }
            weeks.append(WeekVolume(weekStart: weekStart, volume: volume))
        }
        return weeks
    }

    private struct PRRecord: Identifiable {
        let exercise: Exercise
        let weight: Double
        let reps: Int
        var id: PersistentIdentifier { exercise.persistentModelID }
    }

    private var personalRecords: [PRRecord] {
        exercises
            .compactMap { exercise in
                exercise.personalRecord.map {
                    PRRecord(exercise: exercise, weight: $0.weight, reps: $0.reps)
                }
            }
            .sorted { $0.weight > $1.weight }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        statCard(value: "\(workoutsThisWeek)", label: "This Week")
                        statCard(value: "\(workoutsThisMonth)", label: "This Month")
                        statCard(value: "\(weekStreak)", label: "Week Streak")
                        statCard(value: "\(finished.count)", label: "All Time")
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                    .listRowBackground(Color.clear)
                }

                Section("Volume — last 8 weeks (\(weightUnit))") {
                    if weeklyVolume.allSatisfy({ $0.volume == 0 }) {
                        Text("Finish a workout to see volume here.")
                            .foregroundStyle(.secondary)
                    } else {
                        Chart(weeklyVolume) { week in
                            BarMark(
                                x: .value("Week", week.weekStart, unit: .weekOfYear),
                                y: .value("Volume", week.volume)
                            )
                            .foregroundStyle(Color.accentColor)
                            .cornerRadius(4)
                        }
                        .frame(height: 180)
                        .padding(.vertical, 8)
                    }
                }

                Section("Personal Records") {
                    if personalRecords.isEmpty {
                        Text("Complete sets with weight to start tracking PRs.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(personalRecords.prefix(15)) { record in
                            NavigationLink {
                                ExerciseStatsView(exercise: record.exercise)
                            } label: {
                                HStack {
                                    Text(record.exercise.name)
                                    Spacer()
                                    Text("\(formatWeight(record.weight)) \(weightUnit) × \(record.reps)")
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Stats")
        }
    }

    private func statCard(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2.weight(.bold))
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Per-exercise history & progress

struct ExerciseStatsView: View {
    let exercise: Exercise

    @AppStorage("weightUnit") private var weightUnit = "lb"

    private struct DataPoint: Identifiable {
        let date: Date
        let weight: Double
        var id: Date { date }
    }

    /// One point per finished workout: the heaviest completed set that day.
    private var history: [WorkoutExercise] {
        exercise.usages
            .filter { item in
                guard let workout = item.workout else { return false }
                return !workout.isTemplate
                    && workout.endTime != nil
                    && item.sets.contains(where: \.isCompleted)
            }
            .sorted { ($0.workout?.date ?? .distantPast) > ($1.workout?.date ?? .distantPast) }
    }

    private var progressPoints: [DataPoint] {
        history.compactMap { item in
            guard let date = item.workout?.date,
                  let best = item.sets.filter(\.isCompleted).map(\.weight).max(),
                  best > 0 else { return nil }
            return DataPoint(date: date, weight: best)
        }
        .sorted { $0.date < $1.date }
    }

    var body: some View {
        List {
            if let pr = exercise.personalRecord {
                Section {
                    LabeledContent("Personal Record",
                                   value: "\(formatWeight(pr.weight)) \(weightUnit) × \(pr.reps)")
                }
            }

            if progressPoints.count >= 2 {
                Section("Top set over time (\(weightUnit))") {
                    Chart(progressPoints) { point in
                        LineMark(
                            x: .value("Date", point.date),
                            y: .value("Weight", point.weight)
                        )
                        .foregroundStyle(Color.accentColor)
                        PointMark(
                            x: .value("Date", point.date),
                            y: .value("Weight", point.weight)
                        )
                        .foregroundStyle(Color.accentColor)
                    }
                    .frame(height: 180)
                    .padding(.vertical, 8)
                }
            }

            Section("History") {
                if history.isEmpty {
                    Text("No logged sessions yet.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(history, id: \.persistentModelID) { item in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.workout?.date.formatted(date: .abbreviated, time: .omitted) ?? "—")
                                .font(.subheadline.weight(.semibold))
                            Text(
                                item.sortedSets
                                    .filter(\.isCompleted)
                                    .map { "\(formatWeight($0.weight))×\($0.reps)" }
                                    .joined(separator: ", ")
                            )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
