//
//  PaymentModels.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Sprint 3 · F5 Booking
//
//  Everything behind the payment step:
//  - CardValidator checks a card before paying (Luhn check, expiry, CVV).
//  - PaymentSimulator pretends to be a payment company. No real money
//    moves. Test cards decide the result (see `testCards`).
//  - CardStore saves cards in the iPhone Keychain, the phone's secure
//    storage. Only the name, brand, last 4 digits and expiry are saved;
//    the full card number and the CVV are never stored, as the card
//    industry's rules (PCI DSS) require.
//

import Foundation
import Observation
import Security

// MARK: - Card brands

enum CardBrand: String, Codable, CaseIterable {
    case visa = "Visa"
    case mastercard = "Mastercard"
    case amex = "Amex"
    case other = "Card"

    /// Works out the brand from the first digits of the number.
    init(number: String) {
        let digits = CardValidator.digits(number)
        if digits.hasPrefix("4") {
            self = .visa
        } else if let two = Int(digits.prefix(2)), (51...55).contains(two) {
            self = .mastercard
        } else if let four = Int(digits.prefix(4)), (2221...2720).contains(four) {
            self = .mastercard
        } else if digits.hasPrefix("34") || digits.hasPrefix("37") {
            self = .amex
        } else {
            self = .other
        }
    }

    /// Amex cards have 15 digits and a 4-digit CVV; the others 16 and 3.
    var numberLength: Int { self == .amex ? 15 : 16 }
    var cvvLength: Int { self == .amex ? 4 : 3 }

    var symbol: String {
        switch self {
        case .visa, .mastercard, .amex: return "creditcard.fill"
        case .other: return "creditcard"
        }
    }
}

// MARK: - Saved cards and receipts

/// A card saved for next time. It has no full number and no CVV.
struct SavedCard: Identifiable, Hashable, Codable {
    let id: UUID
    let holderName: String
    let brand: CardBrand
    let last4: String
    let expiryMonth: Int
    let expiryYear: Int      // 4 digits, e.g. 2028

    /// e.g. "Visa •••• 4242"
    var title: String { "\(brand.rawValue) •••• \(last4)" }
    /// e.g. "Expires 08/28"
    var expiryText: String { String(format: "Expires %02d/%02d", expiryMonth, expiryYear % 100) }
}

/// What a successful payment returns.
struct PaymentReceipt: Hashable {
    let brand: CardBrand
    let last4: String
    let reference: String
    let amount: Double
}

// MARK: - Checking a card

/// A problem with what the user typed.
enum CardProblem: Error, Equatable {
    case name, number, expiry, cvv

    var message: String {
        switch self {
        case .name: return "Enter the name on the card."
        case .number: return "That card number isn't valid."
        case .expiry: return "Enter a valid expiry date (MM/YY) that hasn't passed."
        case .cvv: return "Enter the 3-digit code on the back (4 for Amex)."
        }
    }
}

enum CardValidator {
    /// Keeps only the digits, e.g. "4242 4242" → "42424242".
    static func digits(_ text: String) -> String {
        text.filter(\.isNumber)
    }

    /// Shows the number in groups of 4 as the user types, e.g. "4242 4242 4242 4242".
    static func formatNumber(_ text: String) -> String {
        let limited = String(digits(text).prefix(CardBrand(number: text).numberLength))
        var result = ""
        for (index, digit) in limited.enumerated() {
            if index > 0 && index % 4 == 0 { result += " " }
            result.append(digit)
        }
        return result
    }

    /// Adds the slash in the expiry as the user types, e.g. "0828" → "08/28".
    static func formatExpiry(_ text: String) -> String {
        let limited = String(digits(text).prefix(4))
        guard limited.count > 2 else { return limited }
        return String(limited.prefix(2)) + "/" + String(limited.dropFirst(2))
    }

    /// The Luhn check that every real card number passes. It catches most
    /// typing mistakes: from the right, double every second digit, subtract
    /// 9 from anything over 9, and the total must end in 0.
    static func passesLuhn(_ number: String) -> Bool {
        let values = digits(number).reversed().compactMap { $0.wholeNumberValue }
        guard values.count >= 12 else { return false }
        var sum = 0
        for (index, value) in values.enumerated() {
            if index % 2 == 1 {
                let doubled = value * 2
                sum += doubled > 9 ? doubled - 9 : doubled
            } else {
                sum += value
            }
        }
        return sum % 10 == 0
    }

    /// Reads "MM/YY" as a month and a 4-digit year, if it hasn't passed.
    static func expiry(from text: String) -> (month: Int, year: Int)? {
        let parts = digits(text)
        guard parts.count == 4,
              let month = Int(parts.prefix(2)), (1...12).contains(month),
              let shortYear = Int(parts.suffix(2)) else { return nil }
        let year = 2000 + shortYear
        let now = Calendar.current.dateComponents([.year, .month], from: .now)
        let isPast = year < now.year! || (year == now.year! && month < now.month!)
        return isPast ? nil : (month, year)
    }

    /// Checks everything and returns the first problem, or nil if it's fine.
    static func problem(name: String, number: String, expiry: String, cvv: String) -> CardProblem? {
        let brand = CardBrand(number: number)
        if name.trimmingCharacters(in: .whitespaces).count < 2 { return .name }
        if digits(number).count != brand.numberLength || !passesLuhn(number) { return .number }
        if self.expiry(from: expiry) == nil { return .expiry }
        if digits(cvv).count != brand.cvvLength { return .cvv }
        return nil
    }
}

// MARK: - The simulated payment

/// Why a simulated payment failed.
enum PaymentError: Error {
    case declined
    case insufficientFunds

    var message: String {
        switch self {
        case .declined: return "Your bank declined this card. Try another card."
        case .insufficientFunds: return "This card doesn't have enough funds. Try another card."
        }
    }
}

enum PaymentSimulator {
    /// Test cards for the demo. Any other valid card number is accepted.
    static let testCards = [
        ("4242 4242 4242 4242", "Payment succeeds"),
        ("4000 0000 0000 0002", "Card declined"),
        ("4000 0000 0000 9995", "Not enough funds")
    ]

    /// Pretends to send the payment to a bank: waits about 2 seconds, then
    /// succeeds or fails depending on the card's last 4 digits.
    static func charge(amount: Double, brand: CardBrand, last4: String) async throws -> PaymentReceipt {
        try await Task.sleep(for: .seconds(2))
        switch last4 {
        case "0002": throw PaymentError.declined
        case "9995": throw PaymentError.insufficientFunds
        default: return PaymentReceipt(brand: brand, last4: last4, reference: makeReference(), amount: amount)
        }
    }

    /// A short payment reference, e.g. "HWY-7F3A9C".
    static func makeReference() -> String {
        "HWY-" + UUID().uuidString.prefix(6)
    }
}

// MARK: - Saved cards in the Keychain

/// Saves and reads data in the iPhone Keychain. Keychain items are
/// encrypted by iOS and, with this setting, only readable on this phone
/// while it is unlocked.
enum Keychain {
    private static let service = "bh.hawaya.payments"

    static func save(_ data: Data, for account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)        // replace any old copy
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }

    static func load(for account: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }
}

/// The user's saved cards. Shared by every screen through `CardStore.shared`.
@Observable
final class CardStore {
    static let shared = CardStore()

    private(set) var cards: [SavedCard] = []

    /// Each signed-in user gets their own saved cards.
    private var account: String {
        let uid = UserSession.shared.uid
        return "cards." + (uid.isEmpty ? "guest" : uid)
    }

    private init() {
        reload()
    }

    /// Reads the cards for whoever is signed in now.
    func reload() {
        if let data = Keychain.load(for: account),
           let saved = try? JSONDecoder().decode([SavedCard].self, from: data) {
            cards = saved
        } else {
            cards = []
        }
    }

    /// Saves a card, unless the same card is already saved.
    func add(_ card: SavedCard) {
        let isDuplicate = cards.contains {
            $0.last4 == card.last4 && $0.expiryMonth == card.expiryMonth && $0.expiryYear == card.expiryYear
        }
        guard !isDuplicate else { return }
        cards.append(card)
        save()
    }

    func delete(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) {
            cards.remove(at: index)
        }
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(cards) {
            Keychain.save(data, for: account)
        }
    }
}
