//
//  LogEventTracker.swift
//  PhotosList
//

import os

/// Writes events to the system log, where Console and sysdiagnose can read them.
struct LogEventTracker: EventTracking {
    private let logger = Logger(subsystem: "com.m.photosList", category: "events")

    func track(_ event: AppEvent) {
        // `AppEvent` cannot hold what the user searched for, so the whole event may be public.
        logger.log("\(String(describing: event), privacy: .public)")
    }
}
