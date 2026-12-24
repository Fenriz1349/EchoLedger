//
//  GraphsViewModelTests.swift
//  EchoLedgerTests
//
//  Created by Julien Cotte on 23/12/2026.
//

import XCTest
@testable import EchoLedger

@MainActor
final class GraphsViewModelTests: XCTestCase {

    private var institutionRepository: InstitutionDouble!
    private var accountRepository: AccountDouble!
    private var transactionRepository: TransactionDouble!
    private var viewModel: GraphsViewModel!
    private let userId = UUID()
    private let institutionId = UUID()
    private let accountId = UUID()
    /// Mid-year day, so that the previous months always belong to the same year.
    private let referenceDate = Calendar.current.date(from: DateComponents(year: 2026, month: 6, day: 15))!

    override func setUp() {
        super.setUp()
        institutionRepository = InstitutionDouble()
        accountRepository = AccountDouble()
        transactionRepository = TransactionDouble()
        let getChartData = GetChartData(
            getInstitutions: GetInstitutions(repository: institutionRepository),
            getAccounts: GetAccounts(repository: accountRepository),
            getTransactions: GetTransactions(repository: transactionRepository),
            userId: userId
        )
        viewModel = GraphsViewModel(getChartData: getChartData)
    }

    override func tearDown() {
        institutionRepository = nil
        accountRepository = nil
        transactionRepository = nil
        viewModel = nil
        super.tearDown()
    }

    // MARK: Helpers

    /// Saves one institution with one account, the minimum the use case needs to return data.
    private func seedAccount() async throws {
        try await institutionRepository.save(TestData.institution(id: institutionId, userId: userId))
        try await accountRepository.save(TestData.account(id: accountId, institutionId: institutionId))
    }

    /// Saves an expense dated in a month before the reference date, so it shows up as its own month in the pie data.
    /// - Parameters:
    ///   - amount: The expense amount.
    ///   - monthsAgo: How many months before the reference date the expense is dated.
    private func seedExpense(amount: Double, monthsAgo: Int) async throws {
        let date = Calendar.current.date(byAdding: .month, value: -monthsAgo, to: referenceDate)!
        let transaction = Transaction(userId: userId, label: "T", date: date,
                                      totalAmount: amount, isExpense: true, category: .restaurant,
                                      splits: [TransactionSplit(accountId: accountId, amount: amount)])
        try await transactionRepository.save(transaction)
    }

    /// Seeds one expense in each of the reference month and the two before, then loads the view model.
    private func loadThreeMonths() async throws {
        try await seedAccount()
        try await seedExpense(amount: 10, monthsAgo: 2)
        try await seedExpense(amount: 20, monthsAgo: 1)
        try await seedExpense(amount: 30, monthsAgo: 0)
        try await viewModel.load(referenceDate: referenceDate)
    }

    // MARK: Initial state

    /// Verifies that a new view model has no data and no navigation available.
    func test_init_startsEmpty() {
        XCTAssertTrue(viewModel.monthlyPieData.isEmpty)
        XCTAssertEqual(viewModel.selectedPieIndex, 0)
        XCTAssertFalse(viewModel.canGoPreviousPie)
        XCTAssertFalse(viewModel.canGoNextPie)
    }

    // MARK: load

    /// Verifies that loading without transactions leaves the carousel on its first index.
    func test_load_noTransactions_keepsIndexAtZero() async throws {
        try await seedAccount()
        try await viewModel.load(referenceDate: referenceDate)
        XCTAssertTrue(viewModel.monthlyPieData.isEmpty)
        XCTAssertEqual(viewModel.selectedPieIndex, 0)
    }

    /// Verifies that loading selects the most recent month of the carousel.
    func test_load_withSeveralMonths_selectsMostRecentMonth() async throws {
        try await loadThreeMonths()
        XCTAssertEqual(viewModel.monthlyPieData.count, 3)
        XCTAssertEqual(viewModel.selectedPieIndex, 2)
    }

    /// Verifies that the total balance is exposed from the loaded data.
    func test_load_setsTotalBalance() async throws {
        try await seedAccount()
        try await seedExpense(amount: 40, monthsAgo: 0)
        try await viewModel.load(referenceDate: referenceDate)
        XCTAssertEqual(viewModel.totalBalance, -40)
    }

    /// Verifies that loading again brings the carousel back to the most recent month.
    func test_load_calledAgain_reselectsMostRecentMonth() async throws {
        try await loadThreeMonths()
        viewModel.goToPreviousPie()
        try await viewModel.load(referenceDate: referenceDate)
        XCTAssertEqual(viewModel.selectedPieIndex, 2)
    }

    /// Verifies that the year of the reference date is exposed for the chart titles.
    func test_load_setsYearLabel() async throws {
        try await viewModel.load(referenceDate: referenceDate)
        XCTAssertEqual(viewModel.yearLabel, "2026")
    }

    // MARK: Navigation limits

    /// Verifies that previous navigation is available once the carousel is past its first month.
    func test_canGoPreviousPie_afterLoad_isTrue() async throws {
        try await loadThreeMonths()
        XCTAssertTrue(viewModel.canGoPreviousPie)
    }

    /// Verifies that next navigation is unavailable on the most recent month.
    func test_canGoNextPie_onLastMonth_isFalse() async throws {
        try await loadThreeMonths()
        XCTAssertFalse(viewModel.canGoNextPie)
    }

    // MARK: goToPreviousPie / goToNextPie

    /// Verifies that going to the previous month decrements the index.
    func test_goToPreviousPie_decrementsIndex() async throws {
        try await loadThreeMonths()
        viewModel.goToPreviousPie()
        XCTAssertEqual(viewModel.selectedPieIndex, 1)
    }

    /// Verifies that going to the previous month does nothing on the first month.
    func test_goToPreviousPie_onFirstMonth_doesNothing() async throws {
        try await loadThreeMonths()
        viewModel.goToPreviousPie()
        viewModel.goToPreviousPie()
        viewModel.goToPreviousPie()
        XCTAssertEqual(viewModel.selectedPieIndex, 0)
    }

    /// Verifies that going to the next month increments the index.
    func test_goToNextPie_incrementsIndex() async throws {
        try await loadThreeMonths()
        viewModel.goToPreviousPie()
        viewModel.goToNextPie()
        XCTAssertEqual(viewModel.selectedPieIndex, 2)
    }

    /// Verifies that going to the next month does nothing on the last month.
    func test_goToNextPie_onLastMonth_doesNothing() async throws {
        try await loadThreeMonths()
        viewModel.goToNextPie()
        XCTAssertEqual(viewModel.selectedPieIndex, 2)
    }

    // MARK: handlePieSwipe

    /// Verifies that swiping left moves to the next month.
    func test_handlePieSwipe_leftSwipe_goesToNextMonth() async throws {
        try await loadThreeMonths()
        viewModel.goToPreviousPie()
        viewModel.handlePieSwipe(CGSize(width: -100, height: 0))
        XCTAssertEqual(viewModel.selectedPieIndex, 2)
    }

    /// Verifies that swiping right moves to the previous month.
    func test_handlePieSwipe_rightSwipe_goesToPreviousMonth() async throws {
        try await loadThreeMonths()
        viewModel.handlePieSwipe(CGSize(width: 100, height: 0))
        XCTAssertEqual(viewModel.selectedPieIndex, 1)
    }

    /// Verifies that a swipe shorter than the threshold is ignored.
    func test_handlePieSwipe_shortSwipe_isIgnored() async throws {
        try await loadThreeMonths()
        viewModel.handlePieSwipe(CGSize(width: 29, height: 0))
        XCTAssertEqual(viewModel.selectedPieIndex, 2)
    }

    /// Verifies that a mostly vertical drag is ignored, so scrolling the list does not change the month.
    func test_handlePieSwipe_verticalDrag_isIgnored() async throws {
        try await loadThreeMonths()
        viewModel.handlePieSwipe(CGSize(width: 100, height: 300))
        XCTAssertEqual(viewModel.selectedPieIndex, 2)
    }
}
