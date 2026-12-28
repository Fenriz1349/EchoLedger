//
//  YearlyReportView.swift
//  EchoLedger
//
//  Created by Julien Cotte on 24/12/2026.
//

import SwiftUI
import CustomLabels

/// Profile button opening the yearly report, hidden while there is no data.
/// - Parameter viewModel: The state of the yearly report.
struct YearlyReportButton: View {

    let viewModel: YearlyReportViewModel

    @State private var isPresented = false

    var body: some View {
        // The container stays in the hierarchy without data, so that the task always runs.
        VStack {
            if viewModel.hasData {
                Button {
                    isPresented = true
                } label: {
                    CustomButtonLabel(message: "Bilans annuels", color: .accentColor, isSelected: false)
                }
                .accessibilityIdentifier("button.yearlyReport")
            }
        }
        .task { await viewModel.load() }
        .sheet(isPresented: $isPresented) {
            YearlyReportView(viewModel: viewModel)
        }
    }
}

/// Modal showing the summary and the charts of a chosen year.
/// - Parameter viewModel: The state of the yearly report.
struct YearlyReportView: View {

    let viewModel: YearlyReportViewModel

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                yearSection
                summarySection
                YearlyChartsSections(graphsViewModel: viewModel.graphsViewModel)
            }
            .navigationTitle("Bilan annuel")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    YearlyExportButton(viewModel: viewModel.exportViewModel, year: viewModel.selectedYear)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fermer") { dismiss() }
                }
            }
            .echoBackground()
        }
        .overlay {
            if viewModel.isLoading {
                EchoProgressView()
            }
        }
    }

    /// Choice of the displayed year among those with data.
    private var yearSection: some View {
        Section {
            Picker("Année", selection: yearSelection) {
                ForEach(viewModel.availableYears, id: \.self) { year in
                    Text(String(year)).tag(Optional(year))
                }
            }
            .pickerStyle(.menu)
        }
        .listRowBackground(Color.echoCard)
    }

    /// Totals of the year and its closing balance.
    private var summarySection: some View {
        Section {
            amountRow("Revenus", value: viewModel.totalIncome, color: .green)
            amountRow("Dépenses", value: viewModel.totalExpense, color: .red)
            amountRow("Différence", value: viewModel.difference)
            amountRow(balanceTitle, value: viewModel.closingBalance)
                .font(.headline)
        }
        .listRowBackground(Color.echoCard)
    }

    private var balanceTitle: LocalizedStringKey {
        guard let year = viewModel.selectedYear,
              year < Calendar.current.component(.year, from: Date()) else { return "Solde actuel" }
        return "Solde au 31 décembre \(String(year))"
    }

    private var yearSelection: Binding<Int?> {
        Binding(
            get: { viewModel.selectedYear },
            set: { year in
                guard let year else { return }
                Task { await viewModel.select(year: year) }
            }
        )
    }

    /// - Parameters:
    ///   - title: The label of the amount.
    ///   - value: The amount to display.
    ///   - color: The amount color, or `nil` to follow its sign.
    /// - Returns: A labelled amount row.
    private func amountRow(_ title: LocalizedStringKey, value: Double, color: Color? = nil) -> some View {
        HStack {
            Text(title)
            Spacer()
            AnimatedAmountView(value: value, color: color)
        }
    }
}
