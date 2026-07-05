import SwiftUI
import SwiftData

struct CalendarView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(filter: #Predicate<Workout> { $0.isTemplate == false },
           sort: \Workout.date)
    private var workouts: [Workout]

    @State private var displayedMonth: Date = Calendar.current.dateInterval(of: .month, for: .now)!.start
    @State private var selectedDate: Date = Calendar.current.startOfDay(for: .now)

    private var calendar: Calendar { Calendar.current }

    private var workoutsByDay: [Date: [Workout]] {
        Dictionary(grouping: workouts) { calendar.startOfDay(for: $0.date) }
    }

    private var selectedWorkouts: [Workout] {
        (workoutsByDay[selectedDate] ?? []).sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                monthHeader
                weekdayHeader
                monthGrid
                Divider()
                    .padding(.top, 8)
                dayList
            }
            .navigationTitle("Calendar")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Month navigation

    private var monthHeader: some View {
        HStack {
            Button {
                shiftMonth(-1)
            } label: {
                Image(systemName: "chevron.left")
            }
            Spacer()
            Text(displayedMonth.formatted(.dateTime.month(.wide).year()))
                .font(.headline)
            Spacer()
            Button {
                shiftMonth(1)
            } label: {
                Image(systemName: "chevron.right")
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }

    private func shiftMonth(_ delta: Int) {
        if let newMonth = calendar.date(byAdding: .month, value: delta, to: displayedMonth) {
            displayedMonth = newMonth
        }
    }

    private var weekdayHeader: some View {
        HStack {
            ForEach(calendar.veryShortStandaloneWeekdaySymbols.indices, id: \.self) { index in
                // Rotate symbols to match the calendar's first weekday.
                let symbolIndex = (index + calendar.firstWeekday - 1) % 7
                Text(calendar.veryShortStandaloneWeekdaySymbols[symbolIndex])
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 8)
    }

    // MARK: - Grid

    private var daysInMonth: [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: displayedMonth),
              let dayRange = calendar.range(of: .day, in: .month, for: displayedMonth) else {
            return []
        }
        let firstWeekday = calendar.component(.weekday, from: monthInterval.start)
        let leadingBlanks = (firstWeekday - calendar.firstWeekday + 7) % 7

        var days: [Date?] = Array(repeating: nil, count: leadingBlanks)
        for day in dayRange {
            days.append(calendar.date(byAdding: .day, value: day - 1, to: monthInterval.start))
        }
        return days
    }

    private var monthGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
            let days = daysInMonth
            ForEach(days.indices, id: \.self) { index in
                if let day = days[index] {
                    dayCell(for: day)
                } else {
                    Color.clear.frame(height: 44)
                }
            }
        }
        .padding(.horizontal, 8)
    }

    private func dayCell(for day: Date) -> some View {
        let dayStart = calendar.startOfDay(for: day)
        let dayWorkouts = workoutsByDay[dayStart] ?? []
        let isSelected = dayStart == selectedDate
        let isToday = calendar.isDateInToday(day)

        return Button {
            selectedDate = dayStart
        } label: {
            VStack(spacing: 3) {
                Text("\(calendar.component(.day, from: day))")
                    .font(.callout.weight(isToday ? .bold : .regular))
                    .foregroundStyle(isToday ? Color.accentColor : .primary)
                HStack(spacing: 3) {
                    ForEach(dayWorkouts.prefix(3), id: \.persistentModelID) { workout in
                        Circle()
                            .fill(workout.type.color)
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.accentColor.opacity(0.15) : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Selected day

    private var dayList: some View {
        List {
            Section(selectedDate.formatted(date: .complete, time: .omitted)) {
                if selectedWorkouts.isEmpty {
                    Text("No workouts")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(selectedWorkouts) { workout in
                        NavigationLink {
                            WorkoutDetailView(workout: workout)
                        } label: {
                            HStack {
                                Image(systemName: workout.type.icon)
                                    .foregroundStyle(workout.type.color)
                                    .frame(width: 28)
                                VStack(alignment: .leading) {
                                    Text(workout.displayName)
                                    HStack(spacing: 8) {
                                        if workout.isActive {
                                            Text("In progress")
                                                .foregroundStyle(.green)
                                        } else {
                                            Text("\(workout.completedSetCount) sets")
                                            if let duration = workout.duration {
                                                Text(formatDuration(duration))
                                            }
                                        }
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onDelete { offsets in
                        for offset in offsets {
                            modelContext.delete(selectedWorkouts[offset])
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}
