//
//  YearlyReportViewModelTests.swift
//  EchoLedgerTests
//
//  Created by Julien Cotte on 24/12/2026.
//

import XCTest
import Toasty
@testable import EchoLedger

@MainActor
final class YearlyReportViewModelTests: XCTestCase {

    private var transactionRepository: TransactionDouble!
    private var institutionRepository: InstitutionDouble!
    private var accountRepository: AccountDouble!
    private var viewModel: YearlyReportViewModel!
    private let userId = UUID()
    private let institutionId = UUID()
    private let accountId = UUID()

    override func setUp() async throws {
        try await super.setUp()
        transactionRepository = TransactionDouble()
        institutionRepository = InstitutionDouble()
        accountRepository = AccountDouble()
        try await institutionRepository.save(TestData.institution(id: institutionId, userId: userId))
        try await accountRepository.save(TestData.account(id: accountId, institutionId: institutionId))
        viewModel = makeViewModel()
    }

    override func tearDown() async throws {
        transactionRepository = nil
        institutionRepository = nil
        accountRepository = nil
        viewModel = nil
        try await super.tearDown()
    }

    // MARK: Helpers

    /// - Returns: A view model for which today is June 15, 2026.
    private func makeViewModel() -> YearlyReportViewModel {
        let getTransactions = GetTransactions(repository: transactionRepository)
        let getChartData = GetChartData(
            getInstitutions: GetInstitutions(repository: institutionRepository),
            getAccounts: GetAccounts(repository: accountRepository),
            getTransactions: getTransactions,
            userId: userId
        )
        let today = date(year: 2026, month: 6)
        return YearlyReportViewModel(
            toasty: ToastyManager(),
            getAvailableYears: GetAvailableYears(getTransactions: getTransactions, userId: userId),
            graphsViewModel: GraphsViewModel(getChartData: getChartData),
            exportViewModel: YearlyExportViewModel(
                toasty: ToastyManager(),
                exportYearlyCSV: ExportYearlyCSV(getChartData: getChartData)
            ),
            currentDate: { today }
        )
    }

    /// - Parameters:
    ///   - year: The year of the date.
    ///   - month: The month of the date.
    /// - Returns: The 15th of that month.
    private func date(year: Int, month: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: 15))!
    }

    /// Saves a transaction on the test account.
    /// - Parameters:
    ///   - amount: The transaction amount.
    ///   - year: The year of the transaction.
    ///   - month: The month of the transaction.
    ///   - isExpense: Whether it is an expense or an income.
    private func seed(amount: Double, year: Int, month: Int = 3, isExpense: Bool = false) async throws {
        let transaction = Transaction(userId: userId, label: "T", date: date(year: year, month: month),
                                      totalAmount: amount, isExpense: isExpense, category: .other,
                                      splits: [TransactionSplit(accountId: accountId, amount: amount)])
        try await transactionRepository.save(transaction)
    }

    // MARK: load

    /// Verifies that nothing is selected without data.
    func test_load_noData_selectsNothing() async {
        await viewModel.load()
        XCTAssertFalse(viewModel.hasData)
        XCTAssertNil(viewModel.selectedYear)
    }

    /// Verifies that the most recent past year is selected by default.
    func test_load_withPastYears_selectsMostRecentPastYear() async throws {
        try await seed(amount: 10, year: 2024)
        try await seed(amount: 10, year: 2025)
        try await seed(amount: 10, year: 2026)
        await viewModel.load()
        XCTAssertEqual(viewModel.selectedYear, 2025)
    }

    /// Verifies that the current year is selected when it is the only one.
    func test_load_onlyCurrentYear_selectsIt() async throws {
        try await seed(amount: 10, year: 2026)
        await viewModel.load()
        XCTAssertEqual(viewModel.selectedYear, 2026)
    }

    /// Verifies that reloading keeps the year chosen by the user.
    func test_load_calledAgain_keepsSelection() async throws {
        try await seed(amount: 10, year: 2024)
        try await seed(amount: 10, year: 2025)
        await viewModel.load()
        await viewModel.select(year: 2024)
        await viewModel.load()
        XCTAssertEqual(viewModel.selectedYear, 2024)
    }

    // MARK: select

    /// Verifies the summary of a past year, its balance stopping on December 31.
    func test_select_pastYear_computesSummaryAtYearEnd() async throws {
        try await seed(amount: 100, year: 2025, month: 12)
        try await seed(amount: 30, year: 2025, isExpense: true)
        try await seed(amount: 500, year: 2026)
        await viewModel.load()
        await viewModel.select(year: 2025)
        XCTAssertEqual(viewModel.totalIncome, 100)
        XCTAssertEqual(viewModel.totalExpense, 30)
        XCTAssertEqual(viewModel.difference, 70)
        XCTAssertEqual(viewModel.closingBalance, 70)
    }

    /// Verifies that future transactions of the current year stay hidden.
    func test_select_currentYear_ignoresFutureTransactions() async throws {
        try await seed(amount: 100, year: 2026)
        try await seed(amount: 50, year: 2026, month: 9)
        await viewModel.load()
        XCTAssertEqual(viewModel.totalIncome, 100)
        XCTAssertEqual(viewModel.closingBalance, 100)
    }

    /// Verifies that a year without data cannot be selected.
    func test_select_unavailableYear_isIgnored() async throws {
        try await seed(amount: 10, year: 2025)
        await viewModel.load()
        await viewModel.select(year: 2019)
        XCTAssertEqual(viewModel.selectedYear, 2025)
    }
}
