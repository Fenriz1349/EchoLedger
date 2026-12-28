//
//  YearlyExportButton.swift
//  EchoLedger
//
//  Created by Julien Cotte on 25/12/2026.
//

import SwiftUI

/// Toolbar button sharing the CSV of a year. A spinner shows while the file is being prepared.
/// - Parameters:
///   - viewModel: Prepares the file.
///   - year: The displayed year, the file is rewritten whenever it changes.
struct YearlyExportButton: View {

    let viewModel: YearlyExportViewModel
    let year: Int?

    var body: some View {
        Group {
            if let fileURL = viewModel.fileURL {
                ShareLink(item: fileURL) { label }
            } else {
                // Disabled placeholder with the same label, so the toolbar does not jump.
                Button {} label: { label }
                    .disabled(true)
            }
        }
        .accessibilityIdentifier("button.yearlyExport")
        // `id:` restarts the task, and cancels the previous one, each time the year changes.
        .task(id: year) { await viewModel.prepare(year: year) }
    }

    private var label: some View {
        HStack(spacing: 6) {
            if viewModel.isPreparing {
                ProgressView().controlSize(.small)
            }
            Text("Exporter")
        }
    }
}
