//
//  MetricsReporter.swift
//  PhotosList
//

import MetricKit
import os

/// Logs the daily reports of MetricKit: crashes, hangs, launch time and memory.
final class MetricsReporter: NSObject, MXMetricManagerSubscriber {
    private let logger = Logger(subsystem: "com.m.photosList", category: "metrics")

    func start() {
        MXMetricManager.shared.add(self)
    }

    func didReceive(_ payloads: [MXMetricPayload]) {
        for payload in payloads {
            log(payload.jsonRepresentation(), kind: "metrics")
        }
    }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        for payload in payloads {
            logger.error("Crashes: \(payload.crashDiagnostics?.count ?? 0), hangs: \(payload.hangDiagnostics?.count ?? 0)")
            log(payload.jsonRepresentation(), kind: "diagnostics")
        }
    }

    private func log(_ report: Data, kind: String) {
        logger.log("\(kind, privacy: .public): \(String(bytes: report, encoding: .utf8) ?? "", privacy: .public)")
    }
}
