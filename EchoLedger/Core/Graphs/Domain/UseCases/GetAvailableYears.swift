//
//  GetAvailableYears.swift
//  EchoLedger
//
//  Created by Julien Cotte on 24/12/2026.
//

import Foundation

/// Lists the years that have something to chart, to offer them in the yearly report.
final class GetAvailableYears {

    private let getTransactions: GetTransactions
    private let userId: UUID

    /// - Parameters:
    ///   - getTransactions: UseCase fetching all of the user's transactions.
    ///   - userId: The identifier of the current user.
    init(getTransactions: GetTransactions, userId: UUID) {
        self.getTransactions = getTransactions
        self.userId = userId
    }

    /// Only effective and reportable transactions count, as only those appear in charts.
    /// - Parameter referenceDate: The day after which transactions are ignored. Defaults to now.
    /// - Returns: The years with data, most recent first.
    /// - Throws: `TransactionError` if the fetch fails.
    func execute(referenceDate: Date = Date()) async throws -> [Int] {
        let years = try await getTransactions.execute(for: userId)
            .filter { $0.isEffective(asOf: referenceDate) && $0.category.isReportable }
            .map { Calendar.current.component(.year, from: $0.date) }
        return Set(years).sorted(by: >)
    }
}
