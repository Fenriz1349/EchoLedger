//
//  YearlyReportViewModel.swift
//  EchoLedger
//
//  Created by Julien Cotte on 24/12/2026.
//

import Foundation
import Toasty

/// Manages the yearly report: the years on offer, the selected one and its summary.
/// Chart state lives in `graphsViewModel`, errors are surfaced via toasty.
@MainActor
@Observable
final class YearlyReportViewModel {

    // MARK: State

    private(set) var availableYears: [Int] = []
    private(set) var selectedYear: Int?
    private(set) var isLoading = false

    var hasData: Bool { !availableYears.isEmpty }
    var totalIncome: Double { graphsViewModel.incomeTotals.reduce(0) { $0 + $1.total } }
    var totalExpense: Double { graphsViewModel.expenseTotals.reduce(0) { $0 + $1.total } }
    var difference: Double { totalIncome - totalExpense }
    /// Balance on December 31 of a past year, or today's balance for the current year.
    var closingBalance: Double { graphsViewModel.totalBalance }

    // MARK: Dependencies

    private let toasty: ToastyManager
    private let getAvailableYears: GetAvailableYears
    private let currentDate: () -> Date
    let graphsViewModel: GraphsViewModel
    let exportViewModel: YearlyExportViewModel

    // MARK: Init

    /// - Parameters:
    ///   - toasty: Toaster to display error messages to the user.
    ///   - getAvailableYears: UseCase listing the years with data.
    ///   - graphsViewModel: Child VM owning all chart state of the selected year.
    ///   - exportViewModel: Child VM preparing the CSV export of the selected year.
    ///   - currentDate: Gives today's date, replaced in tests.
    init(toasty: ToastyManager,
         getAvailableYears: GetAvailableYears,
         graphsViewModel: GraphsViewModel,
         exportViewModel: YearlyExportViewModel,
         currentDate: @escaping () -> Date = { Date() }) {
        self.toasty = toasty
        self.getAvailableYears = getAvailableYears
        self.graphsViewModel = graphsViewModel
        self.exportViewModel = exportViewModel
        self.currentDate = currentDate
    }

    // MARK: Actions

    /// Refreshes the years on offer, then loads the selected one.
    /// Without a valid selection, picks the most recent past year, or else the current one.
    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            availableYears = try await getAvailableYears.execute(referenceDate: currentDate())
            if let selectedYear, availableYears.contains(selectedYear) {
                try await loadCharts(of: selectedYear)
                return
            }
            let thisYear = year(of: currentDate())
            selectedYear = availableYears.first { $0 < thisYear } ?? availableYears.first
            if let selectedYear {
                try await loadCharts(of: selectedYear)
            }
        } catch {
            toasty.showError(error)
        }
    }

    /// Displays another year. Ignored if that year has no data.
    /// - Parameter year: The year to display.
    func select(year: Int) async {
        guard availableYears.contains(year) else { return }
        selectedYear = year
        do {
            try await loadCharts(of: year)
        } catch {
            toasty.showError(error)
        }
    }

    // MARK: Private

    /// - Parameter year: The year whose charts are loaded.
    private func loadCharts(of year: Int) async throws {
        try await graphsViewModel.load(scope: .global, referenceDate: referenceDate(for: year))
    }

    /// Today for the current year, so that future transactions stay hidden.
    /// - Parameter year: The year being displayed.
    /// - Returns: Today, or December 31 of a past year.
    private func referenceDate(for year: Int) -> Date {
        Calendar.current.reportReferenceDate(forYear: year, today: currentDate())
    }

    /// - Parameter date: The date to read.
    /// - Returns: The calendar year of the date.
    private func year(of date: Date) -> Int {
        Calendar.current.component(.year, from: date)
    }
}
