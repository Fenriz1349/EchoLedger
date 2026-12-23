//
//  CategoryPieChartView.swift
//  EchoLedger
//
//  Created by Julien Cotte on 23/12/2026.
//

import SwiftUI
import Charts

/// Pie chart showing the distribution of expenses or income by category, as a share of the total.
/// Slices ≥ 5% are labelled directly on the chart; the legend below lists every category.
struct CategoryPieChartView: View {

    let title: LocalizedStringKey
    let data: [CategorySlice]

    @State private var animator = StaggeredRevealAnimator()

    private var total: Double {
        data.reduce(0) { $0 + $1.total }
    }

    var body: some View {
        // Must be read here, not inside the Chart closure: the closure is not tracked, so the chart
        // would stay frozen on its initial values while the animator updates.
        let visibleCount = animator.visibleCount

        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)

            Chart(Array(data.enumerated()), id: \.element.id) { index, item in
                SectorMark(
                    angle: .value("Montant", index < visibleCount ? item.total : 0),
                    innerRadius: .ratio(0.5),
                    angularInset: 1.5
                )
                .foregroundStyle(item.category.color)
                .cornerRadius(4)
                .annotation(position: .overlay) {
                    if item.percentage >= 5 {
                        VStack(spacing: 1) {
                            Text(item.category.name)
                            Text("\(Int(item.percentage.rounded())) %")
                        }
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    }
                }
            }
            .frame(height: 220)
            .modifier(
                VisibilityObserver {
                    animator.start(for: data.count)
                }
            )

            // Full legend — every category with its share.
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                ForEach(data, id: \.category) { item in
                    HStack(spacing: 6) {
                        Circle()
                            .fill(item.category.color)
                            .frame(width: 10, height: 10)
                        Text(item.category.name)
                            .font(.caption)
                            .lineLimit(1)
                        Spacer()
                        AnimatedAmountView(value: item.total, color: .secondary)
                            .font(.caption)
                    }
                }
            }

            Divider()

            HStack {
                Text("Total")
                    .font(.caption.weight(.medium))
                Spacer()
                AnimatedAmountView(value: total)
                    .font(.caption.weight(.medium))
            }
        }
        .padding(.vertical, 4)
        .onChange(of: data) { _, newData in
            guard animator.hasStarted else { return }
            animator.start(for: newData.count)
        }
    }
}

#Preview("Expenses") {
    List {
        Section {
            CategoryPieChartView(
                title: "Dépenses par catégorie",
                data: ChartDataCalculator.categoryBreakdown(PreviewData.chartTransactions, isExpense: true)
            )
        }
    }
}

#Preview("Income") {
    List {
        Section {
            CategoryPieChartView(
                title: "Revenus par catégorie",
                data: ChartDataCalculator.categoryBreakdown(PreviewData.chartTransactions, isExpense: false)
            )
        }
    }
}
