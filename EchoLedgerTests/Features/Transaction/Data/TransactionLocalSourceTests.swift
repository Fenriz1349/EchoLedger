//
//  TransactionLocalSourceTests.swift
//  EchoLedgerTests
//
//  Created by Julien Cotte on 29/12/2026.
//

import XCTest
import SwiftData
@testable import EchoLedger

/// Tests TransactionLocalSource against a real SwiftData store kept in memory.
@MainActor
final class TransactionLocalSourceTests: XCTestCase {

    // MARK: Properties
    private var container: ModelContainer!
    private var source: TransactionLocalSource!
    private let userId = UUID()
    private let attachmentURL = "https://example.com/receipt.pdf"
    private let attachmentContentType = "application/pdf"

    // MARK: Setup
    override func setUp() async throws {
        try await super.setUp()
        let schema = Schema([TransactionModel.self, TransactionSplitModel.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        container = try ModelContainer(for: schema, configurations: configuration)
        source = TransactionLocalSource(context: container.mainContext)
    }

    override func tearDown() async throws {
        source = nil
        container = nil
        try await super.tearDown()
    }

    // MARK: Helpers

    /// Builds a transaction with one split, owned by the test user.
    /// - Parameters:
    ///   - id: The transaction identifier.
    ///   - attachmentURL: The attachment URL, nil for none.
    ///   - attachmentContentType: The attachment MIME type, nil for none.
    /// - Returns: A domain Transaction.
    private func makeTransaction(id: UUID = UUID(),
                                 attachmentURL: String? = nil,
                                 attachmentContentType: String? = nil) -> Transaction {
        Transaction(id: id,
                    userId: userId,
                    label: "Courses",
                    date: Date(),
                    totalAmount: 30,
                    note: nil,
                    isExpense: true,
                    category: .other,
                    splits: [TransactionSplit(accountId: UUID(), amount: 30)],
                    attachmentURL: attachmentURL,
                    attachmentContentType: attachmentContentType)
    }

    // MARK: Tests

    /// Verifies that saving a transaction stores its attachment.
    func test_save_withAttachment_keepsAttachment() throws {
        let transaction = makeTransaction(attachmentURL: attachmentURL,
                                          attachmentContentType: attachmentContentType)

        try source.save(transaction)

        let stored = try source.fetch(by: transaction.id)
        XCTAssertEqual(stored.attachmentURL, attachmentURL)
        XCTAssertEqual(stored.attachmentContentType, attachmentContentType)
    }

    /// Verifies that inserting through upsert, as a sync pull does, stores the attachment.
    func test_upsert_newTransaction_keepsAttachment() throws {
        let transaction = makeTransaction(attachmentURL: attachmentURL,
                                          attachmentContentType: attachmentContentType)

        try source.upsert(transaction)

        let stored = try source.fetch(by: transaction.id)
        XCTAssertEqual(stored.attachmentURL, attachmentURL)
        XCTAssertEqual(stored.attachmentContentType, attachmentContentType)
    }

    /// Verifies that inserting through upsert stores the splits.
    func test_upsert_newTransaction_keepsSplits() throws {
        let transaction = makeTransaction()

        try source.upsert(transaction)

        let stored = try source.fetch(by: transaction.id)
        XCTAssertEqual(stored.splits.map(\.id), transaction.splits.map(\.id))
        XCTAssertEqual(stored.splits.map(\.amount), [30])
    }

    /// Verifies that upserting a known id updates the record instead of adding a second one.
    func test_upsert_existingTransaction_updatesAttachmentWithoutDuplicate() throws {
        let id = UUID()
        try source.save(makeTransaction(id: id))

        try source.upsert(makeTransaction(id: id,
                                          attachmentURL: attachmentURL,
                                          attachmentContentType: attachmentContentType))

        let stored = try source.fetchAll(for: userId)
        XCTAssertEqual(stored.count, 1)
        XCTAssertEqual(stored.first?.attachmentURL, attachmentURL)
        XCTAssertEqual(stored.first?.attachmentContentType, attachmentContentType)
    }
}
