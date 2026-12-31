//
//  ApprovalPendingView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 3 · Feature F1 (vendor verification)
//
//  Step 3 for a Provider: their email is verified and a supervisor must now
//  approve the business. Shows "Waiting for approval", or "Not approved" with
//  the supervisor's note and a way to fix the details and send them again.
//

import SwiftUI

struct ApprovalPendingView: View {
    @State private var session = UserSession.shared
    @State private var isChecking = false
    @State private var stillWaiting = false

    private var status: VendorStatus { session.vendor?.status ?? .pending }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                AuthHeader(
                    title: status == .rejected ? "Not approved yet" : "Waiting for approval",
                    subtitle: status == .rejected
                        ? "A supervisor asked you to change something"
                        : "Step 3 of 3: a Hawaya supervisor is checking your business",
                    icon: status == .rejected ? "exclamationmark.bubble" : "person.badge.shield.checkmark"
                )

                if let vendor = session.vendor {
                    VStack(alignment: .leading, spacing: 10) {
                        VendorStatusBadge(status: vendor.status)
                        if vendor.status == .rejected, !vendor.reviewNote.isEmpty {
                            Text("Supervisor's note: \(vendor.reviewNote)")
                                .foregroundStyle(Color.hawayaError)
                        }
                        Divider()
                        LabeledContent("Business", value: vendor.businessName)
                        LabeledContent("CR number", value: vendor.crNumber)
                        LabeledContent("Phone", value: "+973 " + vendor.phone)
                        LabeledContent("Main activity", value: vendor.category)
                        LabeledContent("Governorate", value: vendor.governorate)
                        LabeledContent("Email", value: session.email)
                    }
                    .font(.subheadline)
                    .hawayaCard()
                }

                if stillWaiting {
                    Text("No decision yet. You can close the app; we'll show Listings once you're approved.")
                        .font(.footnote)
                        .foregroundStyle(Color.hawayaMuted)
                }

                if status == .rejected {
                    Button("Fix my details") { session.isEditingVendor = true }
                        .buttonStyle(.hawayaPrimary)
                } else {
                    LoadingButton(title: "Check again", isLoading: isChecking, action: check)
                }
            }
            .padding(20)
            .readableWidth()
        }
        .background(Color.hawayaBackground)
        .refreshable { await session.refreshApproval() }
        .task { await session.refreshApproval() }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Sign out") { session.signOut() }
            }
        }
    }

    private func check() {
        isChecking = true
        Task {
            await session.refreshApproval()   // AppRootView opens Listings once approved
            stillWaiting = session.vendor?.status == .pending
            isChecking = false
        }
    }
}

#Preview {
    NavigationStack { ApprovalPendingView() }
}
