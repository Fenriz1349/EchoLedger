//
//  YearlyCSVBuilder.swift
//  EchoLedger
//
//  Created by Julien Cotte on 25/12/2026.
//

import Foundation

/// Pure, stateless builder turning a year of monthly category totals into CSV text.
/// Made for French Excel: `;` separator, decimal comma, no thousands grouping.
enum YearlyCSVBuilder {

    private static let separator = ";"
    private static let lineBreak = "\n"
    private static let monthCount = 12

    /// One table line: a label and one value per month.
    private struct Row {
        let label: String
        let values: [Double]
        var total: Double { values.reduce(0, +) }
    }

    // MARK: Build

    /// - Parameters:
    ///   - monthlyPieData: The category totals of each month with data, as charted.
    ///   - year: The year being exported, shown in the header.
    ///   - calendar: Used to place each month in its column.
    /// - Returns: The CSV text: expenses, income, then the difference, by month with a total column.
    static func build(monthlyPieData: [MonthlyPieData], year: Int, calendar: Calendar = .current) -> String {
        let expenseRows = rows(from: monthlyPieData, side: \.expenses, calendar: calendar)
        let incomeRows = rows(from: monthlyPieData, side: \.income, calendar: calendar)
        let expenseTotals = columnTotals(of: expenseRows)
        let incomeTotals = columnTotals(of: incomeRows)
        let difference = zip(incomeTotals, expenseTotals).map { $0 - $1 }

        var lines = [header(year: year, calendar: calendar)]
        lines += section("Dépenses", rows: expenseRows, totalLabel: "Total dépenses", totals: expenseTotals)
        lines.append("")
        lines += section("Revenus", rows: incomeRows, totalLabel: "Total revenus", totals: incomeTotals)
        lines.append("")
        lines.append(line(of: Row(label: "Différence", values: difference)))
        return lines.joined(separator: lineBreak) + lineBreak
    }

    // MARK: Formatting

    /// - Parameter field: The raw text of one cell.
    /// - Returns: The field, quoted if it holds a separator, a quote or a line break.
    static func escaped(_ field: String) -> String {
        guard field.contains(where: { [";", "\"", "\n", "\r"].contains($0) }) else { return field }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    /// - Parameter amount: The amount to format.
    /// Formats without any locale, which could add a thousands separator depending on the Foundation version.
    /// - Returns: Two decimals with a comma, for example `1234,50`.
    static func format(_ amount: Double) -> String {
        String(format: "%.2f", amount).replacingOccurrences(of: ".", with: ",")
    }

    // MARK: Private

    /// - Parameters:
    ///   - year: The exported year.
    ///   - calendar: Gives the short month labels.
    /// - Returns: The header line: title, twelve months, total.
    private static func header(year: Int, calendar: Calendar) -> String {
        let months = calendar.months(ofYear: year).map { calendar.shortMonthLabel(for: $0) }
        return ([escaped("Bilan \(year)")] + months + ["Total"]).joined(separator: separator)
    }

    /// - Parameters:
    ///   - title: The section title line.
    ///   - rows: The category rows.
    ///   - totalLabel: The label of the totals line.
    ///   - totals: The sum of each month.
    /// - Returns: The title, the category lines, then the totals line.
    private static func section(_ title: String, rows: [Row], totalLabel: String, totals: [Double]) -> [String] {
        [escaped(title)] + rows.map { line(of: $0) } + [line(of: Row(label: totalLabel, values: totals))]
    }

    /// - Parameter row: The row to write.
    /// - Returns: The label, twelve amounts and the row total, separated.
    private static func line(of row: Row) -> String {
        let cells = [escaped(row.label)] + row.values.map { format($0) } + [format(row.total)]
        return cells.joined(separator: separator)
    }

    /// - Parameters:
    ///   - monthlyPieData: The category totals of each month with data.
    ///   - side: Which breakdown to read, expenses or income.
    ///   - calendar: Gives the month of each entry.
    /// - Returns: One row per category, the biggest yearly total first.
    private static func rows(from monthlyPieData: [MonthlyPieData],
                             side: KeyPath<MonthlyPieData, [CategorySlice]>,
                             calendar: Calendar) -> [Row] {
        var valuesByCategory: [TransactionCategory: [Double]] = [:]
        for data in monthlyPieData {
            let index = calendar.component(.month, from: data.month) - 1
            guard (0..<monthCount).contains(index) else { continue }
            for slice in data[keyPath: side] {
                valuesByCategory[slice.category, default: Array(repeating: 0, count: monthCount)][index] += slice.total
            }
        }
        return valuesByCategory
            .map { Row(label: $0.key.name, values: $0.value) }
            .sorted { $0.total == $1.total ? $0.label < $1.label : $0.total > $1.total }
    }

    /// - Parameter rows: The category rows to add up.
    /// - Returns: The sum of each month across the rows, twelve zeros without rows.
    private static func columnTotals(of rows: [Row]) -> [Double] {
        (0..<monthCount).map { index in rows.reduce(0) { $0 + $1.values[index] } }
    }
}
