//
//  MonthlyFlowChartView.swift
//  EchoLedger
//
//  Created by Julien Cotte on 12/06/2026.
//

import SwiftUI
import Charts

/// Grouped bar chart of one year: two bars per month (income vs expense).
/// `data` holds the 12 months of the year (see `ChartDataCalculator.monthlyFlows`);
/// months without data render no bar.
struct MonthlyFlowChartView: View {

    let data: [MonthlyFlow]

    @State private var animator = StaggeredRevealAnimator()

    /// Year of the charted months, or an empty string without data.
    private var yearLabel: String {
        data.first.map { String(Calendar.current.component(.year, from: $0.month)) } ?? ""
    }

    private let revealDelay = 0.1
    private let revealAnimation = Animation.easeOut(duration: 0.8)

    var body: some View {
        // Must be read here, not inside the Chart closure: the closure is not tracked, so the chart
        // would stay frozen on its initial values while the animator updates.
        let visibleItems = animator.visibleCount

        VStack(alignment: .leading, spacing: 8) {
            Text("Revenus & dépenses \(yearLabel)")
                .font(.headline)

            Chart(Array(data.enumerated()), id: \.element.id) { index, flow in
                BarMark(
                    x: .value("Mois", flow.month, unit: .month),
                    y: .value(
                        "Montant",
                        index < visibleItems ? flow.income : 0
                    )
                )
                .foregroundStyle(by: .value("Série", "Revenus"))
                .position(by: .value("Série", "Revenus"))

                BarMark(
                    x: .value("Mois", flow.month, unit: .month),
                    y: .value(
                        "Montant",
                        index < visibleItems ? flow.expense : 0
                    )
                )
                .foregroundStyle(by: .value("Série", "Dépenses"))
                .position(by: .value("Série", "Dépenses"))

            }
            .chartForegroundStyleScale([
                "Revenus": Color.green,
                "Dépenses": Color.red
            ])
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { value in
                    AxisGridLine()
                    if let date = value.as(Date.self) {
                        AxisValueLabel { Text(Calendar.current.shortMonthLabel(for: date)) }
                    }
                }
            }
            .frame(height: 240)
            .modifier(
                VisibilityObserver {
                    animator.start(for: data.count, delay: revealDelay, animation: revealAnimation)
                }
            )
        }
        .padding(.vertical, 4)
        .onChange(of: data) { _, newData in
            guard animator.hasStarted else { return }
            animator.start(for: newData.count, delay: revealDelay, animation: revealAnimation)
        }
    }
}

#Preview {
    List {
        Section {
            MonthlyFlowChartView(
                data: ChartDataCalculator.monthlyFlows(PreviewData.chartTransactions)
            )
        }
    }
}
