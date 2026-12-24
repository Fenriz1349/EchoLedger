//
//  DashboardView.swift
//  EchoLedger
//
//  Created by Julien Cotte on 26/03/2026.
//

import SwiftUI

/// Displays the main dashboard: total balance, monthly flow chart, and expense/income charts.
struct DashboardView: View {

    let coordinator: AppCoordinator

    var body: some View {
        NavigationStack {
            Group {
                List {
                    if coordinator.userProfileViewModel.isAnonymous {
                        AnonymousHeaderView(dayInDemo: coordinator.userProfileViewModel.daysRemainingInDemo)
                    }

                    // MARK: Total balance
                    Section {
                        HStack {
                            Text("Solde total")
                            Spacer()
                            AnimatedAmountView(value: coordinator.dashboardViewModel.graphsViewModel.totalBalance)
                        }
                        .font(.headline)
                    }
                    .listRowBackground(Color.echoCard)

                    YearlyChartsSections(graphsViewModel: coordinator.dashboardViewModel.graphsViewModel)
                }
                .refreshable {
                    await coordinator.dashboardViewModel.refresh()
                }
                .navigationTitle("Tableau de bord")
            }
            .echoBackground()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
            #if CLOUD_TARGET
                Button {
                    Task { await coordinator.dashboardViewModel.refresh() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                #else
                SyncButton(syncManager: coordinator.syncManager)
                #endif
            }
            if coordinator.authSession.isAnonymous {
                ToolbarItem(placement: .topBarLeading) {
                    Text("Démo")
                        .font(.caption.bold())
                        .foregroundColor(.orange)
                        .fixedSize()
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.orange.opacity(0.15))
                        .clipShape(Capsule())
                }
            }
        }
        .overlay {
            if coordinator.dashboardViewModel.isLoading {
                EchoProgressView()
            }
        }
    }
}

#Preview {
    DashboardView(coordinator: PreviewHelpers.appCoordinator)
        .environment(PreviewHelpers.container)
}
