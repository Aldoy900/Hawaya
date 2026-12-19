//
//  PaymentMethodsView.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Sprint 3 · F5 Booking
//
//  Payment methods: the cards saved in the Keychain. Cards are added from
//  the payment step ("Save this card for next time") and removed here by
//  swiping left.
//

import SwiftUI

struct PaymentMethodsView: View {
    @State private var cardStore = CardStore.shared

    var body: some View {
        Group {
            if cardStore.cards.isEmpty {
                ContentUnavailableView(
                    "No saved cards",
                    systemImage: "creditcard",
                    description: Text("Tick \"Save this card for next time\" when you pay, and it will show up here.")
                )
            } else {
                List {
                    Section {
                        ForEach(cardStore.cards) { card in
                            HStack(spacing: 12) {
                                Image(systemName: card.brand.symbol)
                                    .font(.title2)
                                    .foregroundStyle(Color.hawayaTeal)
                                    .frame(width: 36)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(card.title)
                                        .font(.headline)
                                        .foregroundStyle(Color.hawayaInk)
                                    Text("\(card.holderName) · \(card.expiryText)")
                                        .font(.caption)
                                        .foregroundStyle(Color.hawayaMuted)
                                }
                            }
                            .padding(.vertical, 4)
                            .listRowBackground(Color.hawayaSurface)
                        }
                        .onDelete { offsets in
                            cardStore.delete(at: offsets)
                        }
                    } footer: {
                        Label("Saved securely in the iPhone Keychain. Only the last 4 digits are kept; the full number and CVV are never stored.",
                              systemImage: "lock.shield")
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .background(Color.hawayaBackground)
        .navigationTitle("Payment methods")
        .onAppear { cardStore.reload() }
    }
}

#Preview {
    NavigationStack { PaymentMethodsView() }
}
