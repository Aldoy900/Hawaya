//
//  PaymentView.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Sprint 3 · F5 Booking
//
//  The payment step between "Confirm booking" and "You're booked!".
//  The user sees what they're paying for, picks a saved card or types a
//  new one, and taps Pay. The payment is simulated (no real money), with
//  a "Processing…" wait, and success or a clear error.
//

import SwiftUI

struct PaymentView: View {
    let activity: Activity
    let slot: TimeSlot
    let people: Int
    /// Called with the receipt once the payment goes through.
    let onPaid: (PaymentReceipt) async -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var cardStore = CardStore.shared

    /// The saved card picked, or nil for "new card".
    @State private var selectedCardID: UUID?
    // New card fields
    @State private var holderName = ""
    @State private var cardNumber = ""
    @State private var expiry = ""
    @State private var cvv = ""
    @State private var saveCard = true

    @State private var isProcessing = false
    @State private var errorMessage: String?

    private var total: Double { activity.price * Double(people) }
    private var totalText: String { "BD " + total.formatted(.number.precision(.fractionLength(0...2))) }
    private var usingNewCard: Bool { selectedCardID == nil }
    private var brand: CardBrand { CardBrand(number: cardNumber) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    summaryCard
                    if !cardStore.cards.isEmpty { savedCardsSection }
                    if usingNewCard { newCardSection }
                    testCardsNote
                }
                .padding(20)
                .readableWidth()
            }
            .background(Color.hawayaBackground)
            .navigationTitle("Payment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(isProcessing)
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 12) {
                    // Next to the button, so it can't be missed below the screen.
                    if let errorMessage {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(Color.hawayaError)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.hawayaErrorLight, in: RoundedRectangle(cornerRadius: 12))
                    }
                    Button(action: pay) {
                        if isProcessing {
                            HStack(spacing: 10) {
                                ProgressView().tint(Color.white)
                                Text("Processing payment…")
                            }
                        } else {
                            Label("Pay \(totalText)", systemImage: "lock.fill")
                        }
                    }
                    .buttonStyle(.hawayaPrimary)
                    .disabled(isProcessing)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.hawayaBackground)
            }
            .interactiveDismissDisabled(isProcessing)
            .onAppear {
                cardStore.reload()
                selectedCardID = cardStore.cards.first?.id   // use the first saved card if there is one
            }
            // Format the fields as the user types.
            .onChange(of: cardNumber) { _, new in
                let formatted = CardValidator.formatNumber(new)
                if formatted != new { cardNumber = formatted }
            }
            .onChange(of: expiry) { _, new in
                let formatted = CardValidator.formatExpiry(new)
                if formatted != new { expiry = formatted }
            }
            .onChange(of: cvv) { _, new in
                let limited = String(CardValidator.digits(new).prefix(brand.cvvLength))
                if limited != new { cvv = limited }
            }
        }
    }

    // MARK: - Sections

    /// What the user is paying for.
    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: activity.symbol)
                    .foregroundStyle(Color.hawayaDarkInk)
                    .frame(width: 44, height: 44)
                    .background(Color(hex: activity.colorHex), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text(activity.title)
                        .font(.headline)
                        .foregroundStyle(Color.hawayaInk)
                    Text(slot.start, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
                        .font(.subheadline)
                        .foregroundStyle(Color.hawayaMuted)
                }
            }
            Divider()
            row("\(people) × \(activity.priceText)", totalText)
            row("Booking fee", "BD 0")
            HStack {
                Text("Total").font(.headline)
                Spacer()
                Text(totalText).font(.title3.bold())
            }
            .foregroundStyle(Color.hawayaInk)
        }
        .hawayaCard()
    }

    /// The user's saved cards, plus "Use a new card".
    private var savedCardsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pay with")
                .font(.headline)
                .foregroundStyle(Color.hawayaInk)
            ForEach(cardStore.cards) { card in
                choiceRow(
                    title: card.title,
                    detail: card.expiryText,
                    symbol: card.brand.symbol,
                    isOn: selectedCardID == card.id
                ) { selectedCardID = card.id }
            }
            choiceRow(title: "Use a new card", detail: nil, symbol: "plus.circle", isOn: usingNewCard) {
                selectedCardID = nil
            }
        }
    }

    /// The new card form.
    private var newCardSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Card details")
                .font(.headline)
                .foregroundStyle(Color.hawayaInk)

            field("Name on card") {
                TextField("e.g. Hussain Abbass", text: $holderName)
                    .textContentType(.creditCardName)
                    .textInputAutocapitalization(.words)
            }
            field("Card number") {
                HStack {
                    TextField("1234 5678 9012 3456", text: $cardNumber)
                        .keyboardType(.numberPad)
                        .textContentType(.creditCardNumber)
                    Text(brand == .other ? "" : brand.rawValue)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.hawayaTeal)
                }
            }
            HStack(spacing: 12) {
                field("Expiry") {
                    TextField("MM/YY", text: $expiry)
                        .keyboardType(.numberPad)
                }
                field("CVV") {
                    SecureField(brand == .amex ? "1234" : "123", text: $cvv)
                        .keyboardType(.numberPad)
                }
            }

            Toggle("Save this card for next time", isOn: $saveCard)
                .tint(Color.hawayaTeal)
                .foregroundStyle(Color.hawayaInk)
            Label("Only the last 4 digits are saved, in the iPhone's secure Keychain. The full number and CVV are never stored.",
                  systemImage: "lock.shield")
                .font(.caption)
                .foregroundStyle(Color.hawayaMuted)
        }
    }

    /// Test cards, so the demo can show success and failure.
    private var testCardsNote: some View {
        DisclosureGroup("Demo test cards") {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(PaymentSimulator.testCards, id: \.0) { number, result in
                    Button {
                        selectedCardID = nil
                        cardNumber = number
                        if holderName.isEmpty { holderName = "Test User" }
                        if expiry.isEmpty { expiry = "12/30" }
                        if cvv.isEmpty { cvv = "123" }
                    } label: {
                        HStack {
                            Text(number).font(.subheadline.monospacedDigit())
                            Spacer()
                            Text(result).font(.caption)
                        }
                    }
                    .foregroundStyle(Color.hawayaInk)
                }
                Text("This is a simulated payment. No real money is charged.")
                    .font(.caption)
                    .foregroundStyle(Color.hawayaMuted)
            }
            .padding(.top, 6)
        }
        .tint(Color.hawayaTeal)
        .hawayaCard(padding: 12)
    }

    // MARK: - Paying

    private func pay() {
        errorMessage = nil

        // Work out which card to charge.
        let chargeBrand: CardBrand
        let chargeLast4: String
        var cardToSave: SavedCard?

        if let id = selectedCardID, let card = cardStore.cards.first(where: { $0.id == id }) {
            chargeBrand = card.brand
            chargeLast4 = card.last4
        } else {
            if let problem = CardValidator.problem(name: holderName, number: cardNumber, expiry: expiry, cvv: cvv) {
                errorMessage = problem.message
                return
            }
            chargeBrand = brand
            chargeLast4 = String(CardValidator.digits(cardNumber).suffix(4))
            if saveCard, let date = CardValidator.expiry(from: expiry) {
                cardToSave = SavedCard(
                    id: UUID(), holderName: holderName.trimmingCharacters(in: .whitespaces),
                    brand: brand, last4: chargeLast4, expiryMonth: date.month, expiryYear: date.year
                )
            }
        }

        isProcessing = true
        Task {
            do {
                let receipt = try await PaymentSimulator.charge(amount: total, brand: chargeBrand, last4: chargeLast4)
                if let cardToSave { cardStore.add(cardToSave) }
                cvv = ""                      // never keep the CVV after paying
                await onPaid(receipt)
                isProcessing = false
            } catch let error as PaymentError {
                isProcessing = false
                errorMessage = error.message
            } catch {
                isProcessing = false
                errorMessage = "Something went wrong. Please try again."
            }
        }
    }

    // MARK: - Small pieces

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(Color.hawayaMuted)
            Spacer()
            Text(value).foregroundStyle(Color.hawayaInk)
        }
        .font(.subheadline)
    }

    /// A labelled white input box.
    private func field<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.hawayaMuted)
            content()
                .padding(.horizontal, 14)
                .frame(minHeight: 50)
                .background(Color.hawayaSurface, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.hawayaBorder, lineWidth: 1.5))
        }
        .frame(maxWidth: .infinity)
    }

    /// A tappable option with a radio circle, for picking a card.
    private func choiceRow(title: String, detail: String?, symbol: String, isOn: Bool,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .foregroundStyle(Color.hawayaTeal)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).foregroundStyle(Color.hawayaInk)
                    if let detail {
                        Text(detail).font(.caption).foregroundStyle(Color.hawayaMuted)
                    }
                }
                Spacer()
                Image(systemName: isOn ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isOn ? Color.hawayaTeal : Color.hawayaBorder)
                    .font(.title3)
            }
            .padding(14)
            .background(isOn ? Color.hawayaTealTint : Color.hawayaSurface, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(isOn ? Color.hawayaTeal : Color.hawayaBorder, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

#Preview {
    PaymentView(activity: SampleData.activities[0], slot: SampleData.activities[0].slots[0], people: 2) { _ in }
}
