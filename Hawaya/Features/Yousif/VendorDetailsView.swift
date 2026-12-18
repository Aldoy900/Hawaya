//
//  VendorDetailsView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 3 · Feature F1 (vendor verification)
//
//  After a Provider signs up, they enter their business details. These are saved
//  in Firestore ("vendors/{uid}", status "pending"), Firebase emails them a link
//  to verify their email, and a supervisor then approves or rejects them.
//  A rejected provider comes back here to fix their details and send them again.
//

import SwiftUI

struct VendorDetailsView: View {
    @State private var session = UserSession.shared

    @State private var businessName = ""
    @State private var crNumber = ""
    @State private var phone = ""
    @State private var category = SampleData.interests.first ?? "Pottery"
    @State private var governorate = "Capital"
    @State private var about = ""
    @State private var showErrors = false
    @State private var serverError: String?
    @State private var isLoading = false

    private var isResubmitting: Bool { session.isEditingVendor }

    // MARK: Validation

    private var nameError: String? { Validate.required(businessName, "Enter your business or studio name.") }

    /// Bahrain CR numbers are digits, sometimes with a dash and branch number, e.g. 123456-1.
    private var crError: String? {
        let digits = crNumber.filter(\.isNumber)
        let allowed = crNumber.allSatisfy { $0.isNumber || $0 == "-" }
        return allowed && (5...10).contains(digits.count) ? nil : "Enter your CR number, e.g. 123456-1."
    }

    /// Bahrain numbers have 8 digits (without +973).
    private var phoneError: String? {
        var digits = phone.filter(\.isNumber)
        if digits.hasPrefix("973") && digits.count == 11 { digits.removeFirst(3) }
        return digits.count == 8 ? nil : "Enter an 8-digit Bahrain number."
    }

    private var aboutError: String? {
        about.trimmingCharacters(in: .whitespacesAndNewlines).count >= 20 ? nil : "Write at least 20 characters."
    }

    private var isValid: Bool { [nameError, crError, phoneError, aboutError].allSatisfy { $0 == nil } }

    // MARK: Screen

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                AuthHeader(title: "Your business",
                           subtitle: "A Hawaya supervisor checks these details before you can list activities",
                           icon: "storefront")

                if isResubmitting, let note = session.vendor?.reviewNote, !note.isEmpty {
                    FormErrorBanner(message: "Supervisor's note: \(note)")
                }
                if let serverError { FormErrorBanner(message: serverError) }

                AuthField(label: "Business name", icon: "storefront", text: $businessName,
                          error: showErrors ? nameError : nil)
                AuthField(label: "CR number", icon: "doc.text", text: $crNumber, kind: .number,
                          error: showErrors ? crError : nil)
                AuthField(label: "Phone", icon: "phone", text: $phone, kind: .phone,
                          error: showErrors ? phoneError : nil)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Main activity").font(.subheadline.weight(.semibold))
                    Picker("Main activity", selection: $category) {
                        ForEach(SampleData.interests, id: \.self) { Text($0) }
                    }
                    .pickerStyle(.menu)
                    .tint(Color.hawayaTeal)
                    .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                    .padding(.horizontal, 8)
                    .background(Color.hawayaSurface, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.hawayaBorder, lineWidth: 1.5))
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Governorate").font(.subheadline.weight(.semibold))
                    Picker("Governorate", selection: $governorate) {
                        ForEach(SampleData.governorates, id: \.self) { Text($0) }
                    }
                    .pickerStyle(.segmented)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("About your business").font(.subheadline.weight(.semibold))
                    TextField("What do you offer, and who is it for?", text: $about, axis: .vertical)
                        .lineLimit(3...6)
                        .padding(16)
                        .background(Color.hawayaSurface, in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16)
                            .stroke(showErrors && aboutError != nil ? Color.hawayaError : Color.hawayaBorder, lineWidth: 1.5))
                    if showErrors, let aboutError {
                        Label(aboutError, systemImage: "exclamationmark.circle")
                            .font(.footnote)
                            .foregroundStyle(Color.hawayaError)
                    }
                }

                LoadingButton(title: isResubmitting ? "Send for review again" : "Submit for review",
                              isLoading: isLoading, action: submit)
                    .padding(.top, 4)

                if !session.isEmailVerified {
                    Text("We'll also email a link to \(session.email) to verify your account.")
                        .font(.footnote)
                        .foregroundStyle(Color.hawayaMuted)
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(20)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.hawayaBackground)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                if isResubmitting {
                    Button("Cancel") { session.isEditingVendor = false }
                } else if session.hasFinishedOnboarding {
                    // Came here by switching role in Profile: go back to the Explorer side.
                    Button("Back") { session.changeRole(to: .explorer) }
                } else {
                    Button("Sign out") { session.signOut() }
                }
            }
        }
        .onAppear(perform: fillInSavedDetails)
    }

    /// When fixing a rejected request, start from what was sent before.
    private func fillInSavedDetails() {
        guard let saved = session.vendor else { return }
        businessName = saved.businessName
        crNumber = saved.crNumber
        phone = saved.phone
        category = saved.category
        governorate = saved.governorate
        about = saved.about
    }

    private func submit() {
        showErrors = true
        serverError = nil
        guard isValid else { return }
        isLoading = true
        let details = VendorDetails(
            businessName: businessName.trimmingCharacters(in: .whitespaces),
            crNumber: crNumber.trimmingCharacters(in: .whitespaces),
            phone: String(phone.filter(\.isNumber).suffix(8)),
            category: category,
            governorate: governorate,
            about: about.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        Task {
            do {
                try await session.submitVendor(details)   // AppRootView then moves to the next step
            } catch {
                serverError = error.localizedDescription
            }
            isLoading = false
        }
    }
}

#Preview {
    NavigationStack { VendorDetailsView() }
}
