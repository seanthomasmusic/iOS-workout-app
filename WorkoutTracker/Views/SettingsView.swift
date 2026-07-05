import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @AppStorage("weightUnit") private var weightUnit = "lb"
    @AppStorage("restDuration") private var restDuration = 90
    @AppStorage("autoStartRest") private var autoStartRest = true

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Weight unit", selection: $weightUnit) {
                        Text("lb").tag("lb")
                        Text("kg").tag("kg")
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Units")
                } footer: {
                    Text("Weights are stored as entered — switching units changes the label, it does not convert existing numbers.")
                }

                Section("Rest Timer") {
                    Stepper(value: $restDuration, in: 15...300, step: 15) {
                        HStack {
                            Text("Rest duration")
                            Spacer()
                            Text(formatRestTime(restDuration))
                                .foregroundStyle(.secondary)
                        }
                    }
                    Toggle("Start automatically after a set", isOn: $autoStartRest)
                }

                Section("About") {
                    LabeledContent("Version", value: "1.0")
                    Text("All data is stored on-device with SwiftData. No account, no network.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
