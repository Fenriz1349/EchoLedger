//
//  ExportYearlyCSV.swift
//  EchoLedger
//
//  Created by Julien Cotte on 25/12/2026.
//

import Foundation

/// Writes the categories-by-month table of one year to a CSV file, ready to be shared.
/// It reads the same data as the yearly charts, so the export always matches the report.
final class ExportYearlyCSV {

    private let getChartData: GetChartData
    private let directory: URL

    /// - Parameters:
    ///   - getChartData: UseCase providing the monthly category totals.
    ///   - directory: Where the file is written, the temporary directory by default.
    init(getChartData: GetChartData, directory: URL = FileManager.default.temporaryDirectory) {
        self.getChartData = getChartData
        self.directory = directory
    }

    /// - Parameters:
    ///   - year: The year to export.
    ///   - today: Today's date, so that future transactions of the current year stay out.
    /// - Returns: The URL of the written file, named `EchoLedger-<year>.csv`.
    func execute(year: Int, today: Date = Date()) async throws -> URL {
        let referenceDate = Calendar.current.reportReferenceDate(forYear: year, today: today)
        let bundle = try await getChartData.execute(scope: .global, referenceDate: referenceDate)
        let csv = YearlyCSVBuilder.build(monthlyPieData: bundle.monthlyPieData, year: year)
        let url = directory.appendingPathComponent("EchoLedger-\(year).csv")
        // The byte order mark tells Excel the file is UTF-8, otherwise accents are garbled.
        try Data(("\u{FEFF}" + csv).utf8).write(to: url, options: .atomic)
        return url
    }
}
