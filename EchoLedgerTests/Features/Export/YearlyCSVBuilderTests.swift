//
//  YearlyCSVBuilderTests.swift
//  EchoLedgerTests
//
//  Created by Julien Cotte on 25/12/2026.
//

import XCTest
@testable import EchoLedger

@MainActor
final class YearlyCSVBuilderTests: XCTestCase {

    // MARK: Helpers

    /// - Parameters:
    ///   - month: The month number, 1 to 12.
    ///   - expenses: Expense totals by category.
    ///   - income: Income totals by category.
    /// - Returns: The 2026 pie data of that month.
    private func pieData(month: Int,
                         expenses: [TransactionCategory: Double] = [:],
                         income: [TransactionCategory: Double] = [:]) -> MonthlyPieData {
        MonthlyPieData(
            month: Calendar.current.date(from: DateComponents(year: 2026, month: month, day: 1)) ?? Date(),
            expenses: expenses.map { CategorySlice(category: $0.key, total: $0.value, percentage: 0) },
            income: income.map { CategorySlice(category: $0.key, total: $0.value, percentage: 0) }
        )
    }

    /// - Parameter data: The pie data to export.
    /// - Returns: The CSV lines of the year 2026.
    private func lines(of data: [MonthlyPieData]) -> [String] {
        YearlyCSVBuilder.build(monthlyPieData: data, year: 2026).components(separatedBy: "\n")
    }

    // MARK: build

    func test_build_headerListsTwelveMonthsAndTotal() {
        let header = lines(of: [])[0]

        XCTAssertEqual(header, "Bilan 2026;Jan;Fév;Mar;Avr;Mai;Juin;Juil;Aoû;Sep;Oct;Nov;Déc;Total")
    }

    func test_build_placesAmountsInTheirMonthWithDecimalComma() {
        let data = [pieData(month: 1, expenses: [.grocery: 10.5]),
                    pieData(month: 3, expenses: [.grocery: 20])]

        let line = lines(of: data).first { $0.hasPrefix("Courses") }

        XCTAssertEqual(line, "Courses;10,50;0,00;20,00;0,00;0,00;0,00;0,00;0,00;0,00;0,00;0,00;0,00;30,50")
    }

    func test_build_sortsCategoriesByYearlyTotalDescending() {
        let data = [pieData(month: 1, expenses: [.grocery: 10, .rent: 500])]

        let output = lines(of: data)

        let rentIndex = output.firstIndex { $0.hasPrefix("Loyer") }
        let groceryIndex = output.firstIndex { $0.hasPrefix("Courses") }
        XCTAssertNotNil(rentIndex)
        XCTAssertLessThan(rentIndex ?? .max, groceryIndex ?? .min)
    }

    func test_build_addsTotalsAndDifferenceLines() {
        let data = [pieData(month: 1, expenses: [.grocery: 40], income: [.salary: 100])]

        let output = lines(of: data)

        XCTAssertTrue(output.contains { $0.hasPrefix("Total dépenses;40,00;") && $0.hasSuffix(";40,00") })
        XCTAssertTrue(output.contains { $0.hasPrefix("Total revenus;100,00;") && $0.hasSuffix(";100,00") })
        XCTAssertTrue(output.contains { $0.hasPrefix("Différence;60,00;") && $0.hasSuffix(";60,00") })
    }

    func test_build_emptyYear_hasZeroTotals() {
        let zeros = Array(repeating: "0,00", count: 13).joined(separator: ";")

        XCTAssertTrue(lines(of: []).contains("Total dépenses;" + zeros))
    }

    // MARK: escaped

    func test_escaped_plainFieldIsUnchanged() {
        XCTAssertEqual(YearlyCSVBuilder.escaped("Courses"), "Courses")
    }

    func test_escaped_fieldWithSeparatorOrQuoteIsQuoted() {
        XCTAssertEqual(YearlyCSVBuilder.escaped("a;b"), "\"a;b\"")
        XCTAssertEqual(YearlyCSVBuilder.escaped("dit \"oui\""), "\"dit \"\"oui\"\"\"")
    }

    // MARK: format

    func test_format_usesTwoDecimalsWithCommaAndNoGrouping() {
        XCTAssertEqual(YearlyCSVBuilder.format(1234.5), "1234,50")
    }
}
