//
//  YearlyExportViewModel.swift
//  EchoLedger
//
//  Created by Julien Cotte on 25/12/2026.
//

import Foundation
import Toasty

/// Prepares the CSV file of the displayed year, so that the share button has a file ready.
/// Errors are surfaced via toasty.
@MainActor
@Observable
final class YearlyExportViewModel {

    // MARK: State

    private(set) var fileURL: URL?
    private(set) var isPreparing = false

    // MARK: Dependencies

    private let toasty: ToastyManager
    private let exportYearlyCSV: ExportYearlyCSV

    // MARK: Init

    /// - Parameters:
    ///   - toasty: Toaster to display error messages to the user.
    ///   - exportYearlyCSV: UseCase writing the CSV file of a year.
    init(toasty: ToastyManager, exportYearlyCSV: ExportYearlyCSV) {
        self.toasty = toasty
        self.exportYearlyCSV = exportYearlyCSV
    }

    // MARK: Actions

    /// Writes the file of a year. The previous file is dropped first, so a stale year is never shared.
    /// - Parameter year: The year to export, or `nil` while none is selected.
    func prepare(year: Int?) async {
        fileURL = nil
        guard let year else { return }
        isPreparing = true
        // A cancelled run must not stop the spinner of the run that replaced it.
        defer { if !Task.isCancelled { isPreparing = false } }
        do {
            let url = try await exportYearlyCSV.execute(year: year)
            // A newer year may have been requested meanwhile: the task is then cancelled.
            guard !Task.isCancelled else { return }
            fileURL = url
        } catch {
            guard !Task.isCancelled else { return }
            toasty.showError(error)
        }
    }
}
