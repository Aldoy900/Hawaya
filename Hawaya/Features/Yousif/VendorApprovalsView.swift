//
//  VendorApprovalsView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 3 · Feature F1 (vendor verification)
//
//  The supervisor's screen (Admin role): every provider waiting for a decision.
//  The supervisor checks the business details and approves or rejects with a
//  note. Approve only works once the provider has verified their email.
//  Isa can move this into his F10 Admin dashboard in Sprint 4.
//

import SwiftUI

struct VendorApprovalsView: View {
    @State private var requests: [VendorRecord] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var rejecting: VendorRecord?
    @State private var rejectNote = ""

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                if let errorMessage { FormErrorBanner(message: errorMessage) }

                if requests.isEmpty && !isLoading {
                    ContentUnavailableView("No requests",
                                           systemImage: "checkmark.seal",
                                           description: Text("New providers waiting for approval appear here."))
                        .padding(.top, 60)
                }

                ForEach(requests) { request in
                    VStack(alignment: .leading, spacing: 14) {
                        requestDetails(request)
                        HStack(spacing: 12) {
                            Button {
                                rejectNote = ""
                                rejecting = request
                            } label: {
                                Text("Reject")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity, minHeight: 52)
                                    .foregroundStyle(Color.hawayaError)
                                    .background(Color.hawayaErrorLight, in: Capsule())
                            }
                            .buttonStyle(.plain)

                            Button("Approve") { decide(request, .approved, note: "") }
                                .buttonStyle(.hawayaPrimary)
                                .disabled(!request.emailVerified)
                        }
                    }
                    .hawayaCard()
                }
            }
            .padding(20)
            .readableWidth()
        }
        .background(Color.hawayaBackground)
        .overlay { if isLoading && requests.isEmpty { ProgressView() } }
        .navigationTitle("Vendor requests")
        .refreshable { await load() }
        .task { await load() }
        .alert("Reject this provider?", isPresented: Binding(
            get: { rejecting != nil },
            set: { if !$0 { rejecting = nil } }
        ), presenting: rejecting) { request in
            TextField("Reason, e.g. CR number not found", text: $rejectNote)
            Button("Reject", role: .destructive) {
                decide(request, .rejected, note: rejectNote.isEmpty ? "Please check your details." : rejectNote)
            }
            Button("Cancel", role: .cancel) { }
        } message: { request in
            Text("\(request.details.businessName) will see your reason and can fix their details.")
        }
    }

    private func requestDetails(_ request: VendorRecord) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(request.details.businessName).font(.headline)
            Text(request.email).font(.subheadline).foregroundStyle(Color.hawayaMuted)
            Label(request.emailVerified ? "Email verified" : "Email not verified yet",
                  systemImage: request.emailVerified ? "checkmark.circle.fill" : "envelope.badge")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(request.emailVerified ? Color.hawayaSuccess : Color.hawayaMuted)
            Group {
                LabeledContent("CR number", value: request.details.crNumber)
                LabeledContent("Phone", value: "+973 " + request.details.phone)
                LabeledContent("Main activity", value: request.details.category)
                LabeledContent("Governorate", value: request.details.governorate)
            }
            .font(.subheadline)
            Text(request.details.about)
                .font(.subheadline)
                .foregroundStyle(Color.hawayaInk)
        }
        .padding(.vertical, 4)
    }

    private func load() async {
        isLoading = true
        do {
            requests = try await AuthService.pendingVendors()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func decide(_ request: VendorRecord, _ status: VendorStatus, note: String) {
        Task {
            do {
                try await AuthService.setVendorStatus(uid: request.uid, status: status, note: note)
                requests.removeAll { $0.uid == request.uid }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

#Preview {
    NavigationStack { VendorApprovalsView() }
}
