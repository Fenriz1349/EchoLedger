//
//  YearlyChartsSections.swift
//  EchoLedger
//
//  Created by Julien Cotte on 24/12/2026.
//

import SwiftUI

/// The charts of one year, as `List` sections shared by the dashboard and the yearly report.
/// Sections without data are hidden.
/// - Parameter graphsViewModel: The loaded chart state of the year to display.
struct YearlyChartsSections: View {

    let graphsViewModel: GraphsViewModel

    var body: some View {
        monthlyFlowSection
        monthlyPieSection
        categorySection(title: "Dépenses \(graphsViewModel.yearLabel) par catégorie",
                        data: graphsViewModel.expenseTotals)
        categorySection(title: "Revenus \(graphsViewModel.yearLabel) par catégorie",
                        data: graphsViewModel.incomeTotals)
    }

    /// Monthly income and expense bars.
    @ViewBuilder
    private var monthlyFlowSection: some View {
        if graphsViewModel.monthlyFlows.contains(where: { $0.hasData }) {
            Section {
                MonthlyFlowChartView(data: graphsViewModel.monthlyFlows)
            }
            .listRowBackground(Color.echoCard)
        }
    }

    /// Carousel of the category pies, one month at a time.
    @ViewBuilder
    private var monthlyPieSection: some View {
        if !graphsViewModel.monthlyPieData.isEmpty {
            Section {
                MonthlyPieCarouselView(
                    months: graphsViewModel.monthlyPieData,
                    currentIndex: graphsViewModel.selectedPieIndex,
                    onPrevious: { graphsViewModel.goToPreviousPie() },
                    onNext: { graphsViewModel.goToNextPie() },
                    onSwipe: { graphsViewModel.handlePieSwipe($0) }
                )
            }
            .listRowBackground(Color.echoCard)
        }
    }

    /// Category pie over the whole year.
    /// - Parameters:
    ///   - title: The chart title.
    ///   - data: The totals per category.
    /// - Returns: The section, or nothing without data.
    @ViewBuilder
    private func categorySection(title: LocalizedStringKey, data: [CategorySlice]) -> some View {
        if !data.isEmpty {
            Section {
                CategoryPieChartView(title: title, data: data)
                    .id(data.count)
            }
            .listRowBackground(Color.echoCard)
        }
    }
}
