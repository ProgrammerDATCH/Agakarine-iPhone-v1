//
//  Item.swift
//  Apple-test-1
//
//  Created by Mr David on 08/11/2025.
//

import Foundation
import SwiftData

@Model
final class LoanEntry {
    enum Direction: String, Codable, CaseIterable, Identifiable {
        case youOwe
        case owedToYou

        var id: String { rawValue }

        var title: String {
            switch self {
            case .youOwe:
                return "You owe"
            case .owedToYou:
                return "Owed to you"
            }
        }

        var systemImageName: String {
            switch self {
            case .youOwe:
                return "arrow.up.circle"
            case .owedToYou:
                return "arrow.down.circle"
            }
        }
    }

    enum Status: String, Codable, CaseIterable, Identifiable {
        case open
        case settled

        var id: String { rawValue }

        var title: String {
            switch self {
            case .open:
                return "Open"
            case .settled:
                return "Settled"
            }
        }
    }

    var createdAt: Date
    var personName: String
    var amount: Double
    var direction: Direction
    var status: Status
    var dueDate: Date?
    var note: String

    init(
        createdAt: Date = Date(),
        personName: String,
        amount: Double,
        direction: Direction,
        status: Status = .open,
        dueDate: Date? = nil,
        note: String = ""
    ) {
        self.createdAt = createdAt
        self.personName = personName
        self.amount = amount
        self.direction = direction
        self.status = status
        self.dueDate = dueDate
        self.note = note
    }

    var isOverdue: Bool {
        guard let dueDate else { return false }
        return status == .open && dueDate < .now
    }
}
