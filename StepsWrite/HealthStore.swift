//
//  HealthStore.swift
//  StepsWrite
//
//  Created by Bassem (NextGLabs) on 21/03/2021.
//

import Foundation
import HealthKit

enum WorkoutType {
    case outdoorCycling
    case outdoorRunning
}

final class HealthStore {

    private let healthStore: HKHealthStore

    init() {
        guard HKHealthStore.isHealthDataAvailable() else {
            fatalError("HealthKit only available in iOS, iPadOS, and watchOS")
        }
        healthStore = HKHealthStore()
    }

    func requestAuthorization() async throws {
        let sampleTypes: Set<HKSampleType> = [
            HKObjectType.workoutType(),
            HKQuantityType(.stepCount),
            HKQuantityType(.activeEnergyBurned),
            HKQuantityType(.distanceCycling),
            HKQuantityType(.distanceWalkingRunning)
        ]
        let readTypes = Set(sampleTypes.map { $0 as HKObjectType })
        try await healthStore.requestAuthorization(toShare: sampleTypes, read: readTypes)
    }

    func writeSteps(startDate: Date, stepsToAdd: Double) async throws {
        let stepType = HKQuantityType(.stepCount)
        let endDate = startDate.addingTimeInterval(60 * 60)
        let stepsSample = HKQuantitySample(
            type: stepType,
            quantity: HKQuantity(unit: .count(), doubleValue: stepsToAdd),
            start: startDate,
            end: endDate
        )
        try await healthStore.save(stepsSample)
    }

    /// Adds a workout to Apple Health.
    /// - Parameters:
    ///   - type: The workout type.
    ///   - date: The start date of the workout.
    ///   - distance: Distance in kilometers.
    ///   - duration: Duration in minutes.
    func addWorkout(type: WorkoutType, date: Date, distance: Double, duration: Double) async throws {
        let distanceType: HKQuantityType = type == .outdoorCycling
            ? HKQuantityType(.distanceCycling)
            : HKQuantityType(.distanceWalkingRunning)

        let configuration = HKWorkoutConfiguration()
        configuration.activityType = type == .outdoorCycling ? .cycling : .running
        configuration.locationType = .outdoor

        let builder = HKWorkoutBuilder(healthStore: healthStore, configuration: configuration, device: .local())
        let end = date.addingTimeInterval(duration * 60)
        let distanceQuantity = HKQuantity(unit: HKUnit.meterUnit(with: .kilo), doubleValue: distance)
        let samples: [HKSample] = [
            HKQuantitySample(type: distanceType, quantity: distanceQuantity, start: date, end: end)
        ]

        try await builder.beginCollection(at: date)
        try await builder.addSamples(samples)
        try await builder.endCollection(at: end)
        try await builder.finishWorkout()
    }
}
