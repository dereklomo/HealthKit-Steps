//
//  ContentView.swift
//  StepsWrite
//
//  Created by Bassem (NextGLabs) on 21/03/2021.
//

import SwiftUI

struct ContentView: View {
    let healthStore = HealthStore()

    @State private var valueToAdd: String = ""
    @State private var startDate: Date = Date()
    @State private var alertPresented = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var statusMessage = ""

    var body: some View {
        let isDisabled = valueToAdd.isEmpty

        NavigationStack {
            Form {
                Section {
                    TextField("Enter Steps/Distance To Add...", text: $valueToAdd)
                        .keyboardType(.decimalPad)
                    DatePicker("Start Date", selection: $startDate)
                }

                Section {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(isDisabled ? Color.gray : Color.blue)
                        Button("ADD STEPS", action: logSteps)
                            .disabled(isDisabled)
                    }
                }

                Section {
                    HStack {
                        Image(systemName: "figure.outdoor.cycle.circle.fill")
                            .foregroundStyle(isDisabled ? Color.gray : Color.blue)
                        Button("ADD CYCLING") {
                            logWorkout(type: .outdoorCycling, duration: 120.0)
                        }
                        .disabled(isDisabled)
                    }

                    HStack {
                        Image(systemName: "figure.run.circle.fill")
                            .foregroundStyle(isDisabled ? Color.gray : Color.blue)
                        Button("ADD RUNNING") {
                            logWorkout(type: .outdoorRunning, duration: 90.0)
                        }
                        .disabled(isDisabled)
                    }
                }

                if !statusMessage.isEmpty {
                    Section {
                        Text(statusMessage)
                            .foregroundStyle(statusMessage.contains("Error") ? Color.red : Color.green)
                    }
                }
            }
            .navigationTitle("StepsWrite")
            .alert(alertTitle, isPresented: $alertPresented) {
                Button("Dismiss", role: .cancel) {}
            } message: {
                Text(alertMessage)
            }
        }
        .task {
            await requestHealthKitAuthorization()
        }
    }

    private func requestHealthKitAuthorization() async {
        do {
            try await healthStore.requestAuthorization()
        } catch {
            statusMessage = "Error: Authorization failed: \(error.localizedDescription)"
        }
    }

    private func logSteps() {
        guard let stepsValue = Double(valueToAdd) else {
            statusMessage = "Error: Invalid input"
            return
        }

        let stepsText = valueToAdd
        let start = startDate
        Task {
            do {
                try await healthStore.writeSteps(startDate: start, stepsToAdd: stepsValue)
                statusMessage = "Steps logged successfully: \(stepsText) steps."
                presentAlert(
                    title: "Success",
                    message: "Successfully added \(stepsText) steps to Health data"
                )
                valueToAdd = ""
            } catch {
                statusMessage = "Error: \(error.localizedDescription)"
                presentAlert(title: "Error", message: error.localizedDescription)
            }
        }
    }

    private func logWorkout(type: WorkoutType, duration: Double) {
        guard let distanceValue = Double(valueToAdd) else {
            statusMessage = "Error: Invalid input"
            return
        }

        let start = startDate
        Task {
            do {
                try await healthStore.addWorkout(
                    type: type,
                    date: start,
                    distance: distanceValue,
                    duration: duration
                )
                let message = "\(type) workout logged successfully: \(distanceValue) km in \(duration) minutes."
                statusMessage = message
                presentAlert(title: "Success", message: message)
                valueToAdd = ""
            } catch {
                statusMessage = "Error: \(error.localizedDescription)"
                presentAlert(title: "Error", message: error.localizedDescription)
            }
        }
    }

    private func presentAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        alertPresented = true
    }
}

#Preview {
    ContentView()
}
