//
//  ExportYearlyCSVTests.swift
//  EchoLedgerTests
//
//  Created by Julien Cotte on 25/12/2026.
//

import XCTest
@testable import EchoLedger

@MainActor
final class ExportYearlyCSVTests: XCTestCase {

    private var transactionRepository: TransactionDouble!
    private var directory: URL!
    private var useCase: ExportYearlyCSV!
    private let userId = UUID()
    private let institutionId = UUID()
    private let accountId = UUID()

    override func setUp() async throws {
        try await super.setUp()
        transactionRepository = TransactionDouble()
        let institutionRepository = InstitutionDouble()
        let accountRepository = AccountDouble()
        try await institutionRepository.save(TestData.institution(id: institutionId, userId: userId))
        try await accountRepository.save(TestData.account(id: accountId, institutionId: institutionId))
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let getChartData = GetChartData(
            getInstitutions: GetInstitutions(repository: institutionRepository),
            getAccounts: GetAccounts(repository: accountRepository),
            getTransactions: GetTransactions(repository: transactionRepository),
            userId: userId
        )
        useCase = ExportYearlyCSV(getChartData: getChartData, directory: directory)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
        transactionRepository = nil
        directory = nil
        useCase = nil
        try await super.tearDown()
    }

    // MARK: Helpers

    /// - Parameters:
    ///   - year: The year of the date.
    ///   - month: The month of the date.
    /// - Returns: The 15th of that month.
    private func date(year: Int, month: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: 15))!
    }

    /// Saves a grocery expense on the test account.
    /// - Parameters:
    ///   - amount: The expense amount.
    ///   - year: The year of the expense.
    private func seedExpense(amount: Double, year: Int) async throws {
        let transaction = Transaction(userId: userId, label: "T", date: date(year: year, month: 3),
                                      totalAmount: amount, isExpense: true, category: .grocery,
                                      splits: [TransactionSplit(accountId: accountId, amount: amount)])
        try await transactionRepository.save(transaction)
    }

    /// - Parameter url: The exported file.
    /// - Returns: Its content as text.
    private func content(of url: URL) throws -> String {
        try String(contentsOf: url, encoding: .utf8)
    }

    // MARK: execute

    /// Verifies that the file is named after the year and written in the given directory.
    func test_execute_writesFileNamedAfterYear() async throws {
        try await seedExpense(amount: 10, year: 2025)

        let url = try await useCase.execute(year: 2025, today: date(year: 2026, month: 6))

        XCTAssertEqual(url.lastPathComponent, "EchoLedger-2025.csv")
        XCTAssertEqual(url.deletingLastPathComponent().standardizedFileURL, directory.standardizedFileURL)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
    }

    /// Verifies that the file starts with a UTF-8 byte order mark, which Excel needs for accents.
    func test_execute_fileStartsWithByteOrderMark() async throws {
        try await seedExpense(amount: 10, year: 2025)

        let url = try await useCase.execute(year: 2025, today: date(year: 2026, month: 6))

        let bytes = try Data(contentsOf: url).prefix(3)
        XCTAssertEqual(Array(bytes), [0xEF, 0xBB, 0xBF])
    }

    /// Verifies that only the requested year ends up in the file.
    func test_execute_otherYears_areLeftOut() async throws {
        try await seedExpense(amount: 10, year: 2025)
        try await seedExpense(amount: 99, year: 2026)

        let url = try await useCase.execute(year: 2025, today: date(year: 2026, month: 6))

        let text = try content(of: url)
        XCTAssertTrue(text.contains("Courses;0,00;0,00;10,00;"))
        XCTAssertFalse(text.contains("99,00"))
    }
}
