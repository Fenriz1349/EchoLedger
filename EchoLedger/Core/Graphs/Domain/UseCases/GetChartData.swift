//
//  GetChartData.swift
//  EchoLedger
//
//  Created by Julien Cotte on 12/06/2026.
//

import Foundation

/// What the chart data covers: the whole portfolio, or a single account.
enum ChartScope: Equatable {
    case global
    case account(UUID)
}

/// All chart datasets for a scope, computed from a single fetch.
struct ChartBundle {
    let totalBalance: Double
    let accountBalances: [AccountBalance]
    let monthlyFlows: [MonthlyFlow]
    let expenseTotals: [CategorySlice]
    let incomeTotals: [CategorySlice]
    let monthlyPieData: [MonthlyPieData]
}

/// Fetches the data the charts need in a single pass, then delegates all
/// computation to `ChartDataCalculator`. Future-dated transactions are excluded.
/// Balances use the whole history, charts only the current year.
final class GetChartData {

    private let getInstitutions: GetInstitutions
    private let getAccounts: GetAccounts
    private let getTransactions: GetTransactions
    private let userId: UUID

    init(getInstitutions: GetInstitutions,
         getAccounts: GetAccounts,
         getTransactions: GetTransactions,
         userId: UUID) {
        self.getInstitutions = getInstitutions
        self.getAccounts = getAccounts
        self.getTransactions = getTransactions
        self.userId = userId
    }

    /// - Parameters:
    ///   - scope: `.global` for the whole portfolio, `.account(id)` for one account.
    ///   - referenceDate: The day giving the charted year. Defaults to now.
    /// - Returns: A bundle with every chart dataset for that scope.
    func execute(scope: ChartScope = .global, referenceDate: Date = Date()) async throws -> ChartBundle {
        // All accounts across all institutions — archived accounts still hold real money and
        // real history, so they count in balances and charts (only excluded from pickers).
        let institutions = try await getInstitutions.execute(for: userId)
        var allAccounts: [Account] = []
        for institution in institutions {
            let accounts = try await getAccounts.execute(for: institution.id, filter: .all)
            allAccounts.append(contentsOf: accounts)
        }

        // Single fetch, shared by the all-time balances and the yearly charts.
        let transactions = try await getTransactions.execute(for: userId)
            .filter { $0.isEffective(asOf: referenceDate) }
        let yearTransactions = transactions.filter { $0.isEffectiveInYear(asOf: referenceDate) }
        let year = Calendar.current.component(.year, from: referenceDate)

        // Narrow to a single account when scoped.
        let accountId: UUID?
        let scopedAccounts: [Account]
        switch scope {
        case .global:
            accountId = nil
            scopedAccounts = allAccounts
        case .account(let id):
            accountId = id
            scopedAccounts = allAccounts.filter { $0.id == id }
        }

        let balances = ChartDataCalculator.balancePerAccount(transactions, accounts: scopedAccounts)

        return ChartBundle(
            totalBalance: balances.reduce(0) { $0 + $1.balance },
            accountBalances: balances,
            monthlyFlows: ChartDataCalculator.monthlyFlows(yearTransactions, accountId: accountId, year: year),
            expenseTotals: ChartDataCalculator.categoryBreakdown(
                yearTransactions, isExpense: true, accountId: accountId),
            incomeTotals: ChartDataCalculator.categoryBreakdown(
                yearTransactions, isExpense: false, accountId: accountId),
            monthlyPieData: ChartDataCalculator.monthlyPieBreakdown(yearTransactions, accountId: accountId)
        )
    }
}
