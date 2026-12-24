//
//  UserProfileView.swift
//  EchoLedger
//
//  Created by Julien Cotte on 24/04/2026.
//

import SwiftUI

/// Displays the user profile with options to view and edit info, sign out, or delete the account.
struct UserProfileView: View {

    @Bindable var viewModel: UserProfileViewModel
    let yearlyReportViewModel: YearlyReportViewModel

    var body: some View {

        NavigationStack {
            ScrollView {
                UserProfileHeaderView(
                    user: viewModel.user,
                    avatarData: viewModel.avatarData,
                    onImageSelected: { data in Task { await viewModel.uploadAvatar(data: data) } },
                    onRemoveAvatar: { Task { await viewModel.removeAvatar() } },
                    onEditBlocked: DocumentError.isSimulator ? { viewModel.showSimulatorWarning() } : nil,
                )
                .padding(.top, 30)
                if viewModel.isEditing {
                    UserProfileFormContent(viewModel: viewModel)
                        .padding(.horizontal, 24)
                }
                Divider()
                YearlyReportButton(viewModel: yearlyReportViewModel)
                    .padding(.horizontal, 24)
                UserProfileActionsView(viewModel: viewModel)
                    .padding(.horizontal, 24)
            }
            .navigationTitle("Mon profil")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    editButton
                }
            }
            .alert("Supprimer le profil", isPresented: $viewModel.showDeleteAlert) {
                Button("Supprimer", role: .destructive) {
                    Task { await viewModel.deleteUserProfile() }
                }
                Button("Annuler", role: .cancel) {}
            } message: {
                Text("Cette action est irréversible. Toutes vos données seront supprimées.")
            }
            .echoBackground()
        }
        .overlay {
            if viewModel.isLoading || viewModel.isUploadingAvatar {
                EchoProgressView()
            }
        }
    }

    /// Toggles between the read and edit modes of the profile.
    private var editButton: some View {
        Button {
            if viewModel.isEditing {
                viewModel.cancelEdit()
            } else {
                viewModel.startEditing()
            }
        } label: {
            Image(systemName: viewModel.isEditing ? "xmark" : "pencil")
        }
    }
}

#Preview("Logged in") {
    let viewModel = PreviewHelpers.makeUserProfileViewModel()
    viewModel.user = PreviewData.user
    return UserProfileView(viewModel: viewModel,
                           yearlyReportViewModel: PreviewHelpers.container.makeYearlyReportViewModel())
        .environment(PreviewHelpers.container)
}
