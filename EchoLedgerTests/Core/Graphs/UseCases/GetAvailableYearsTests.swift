//
//  GetAvailableYearsTests.swift
//  EchoLedgerTests
//
//  Created by Julien Cotte on 24/12/2026.
//

import XCTest
@testable import EchoLedger

@MainActor
final class GetAvailableYearsTests: XCTestCase {

    private var repository: TransactionDouble!
    private var useCase: GetAvailableYears!
    private let userId = UUID()
    private let referenceDate = Calendar.current.date(from: DateComponents(year: 2026, month: 6, day: 15))!

    override func setUp() {
        super.setUp()
        repository = TransactionDouble()
        useCase = GetAvailableYears(getTransactions: GetTransactions(repository: repository), userId: userId)
    }

    override func tearDown() {
        repository = nil
        useCase = nil
        super.tearDown()
    }

    // MARK: Helpers

    /// Saves a transaction dated in the middle of March of the given year.
    /// - Parameters:
    ///   - year: The year of the transaction.
    ///   - category: The category of the transaction.
    private func seedTransaction(year: Int, category: TransactionCategory = .other) async throws {
        let date = Calendar.current.date(from: DateComponents(year: year, month: 3, day: 15))!
        let transaction = Transaction(userId: userId, label: "T", date: date,
                                      totalAmount: 10, isExpense: true, category: category,
                                      splits: [TransactionSplit(accountId: UUID(), amount: 10)])
        try await repository.save(transaction)
    }

    // MARK: Tests

    /// Verifies that no year is offered without any transaction.
    func test_execute_noTransactions_returnsEmpty() async throws {
        let years = try await useCase.execute(referenceDate: referenceDate)
        XCTAssertTrue(years.isEmpty)
    }

    /// Verifies that each year appears once, most recent first.
    func test_execute_severalYears_returnsThemOnceMostRecentFirst() async throws {
        try await seedTransaction(year: 2024)
        try await seedTransaction(year: 2026)
        try await seedTransaction(year: 2024)
        let years = try await useCase.execute(referenceDate: referenceDate)
        XCTAssertEqual(years, [2026, 2024])
    }

    /// Verifies that a year holding only future transactions is not offered.
    func test_execute_futureYear_isIgnored() async throws {
        try await seedTransaction(year: 2027)
        let years = try await useCase.execute(referenceDate: referenceDate)
        XCTAssertTrue(years.isEmpty)
    }

    /// Verifies that a year without anything to chart is not offered.
    func test_execute_onlyInternalCategories_returnsEmpty() async throws {
        try await seedTransaction(year: 2025, category: .initialBalance)
        try await seedTransaction(year: 2025, category: .transfer)
        let years = try await useCase.execute(referenceDate: referenceDate)
        XCTAssertTrue(years.isEmpty)
    }
}
