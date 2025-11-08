//
//  ContentView.swift
//  Apple-test-1
//
//  Created by Mr David on 08/11/2025.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \LoanEntry.createdAt, order: .reverse) private var entries: [LoanEntry]

    @State private var filter: LoanFilter = .active
    @State private var activeSheet: ActiveSheet?
    @State private var searchText = ""

    private let currencyCode = Locale.current.currency?.identifier ?? "USD"

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                SummaryHeader(
                    totalYouOwe: totalYouOwe,
                    totalOwedToYou: totalOwedToYou,
                    overdueCount: overdueCount,
                    settledCount: settledCount,
                    currencyCode: currencyCode
                )
                .padding(.horizontal)

                FilterPicker(filter: $filter)
                    .padding(.horizontal)
            }
            .padding(.top, 16)

            List {
                if !displayedEntries.isEmpty {
                    ForEach(LoanEntry.Direction.allCases) { direction in
                        let items = entries(for: direction)
                        if !items.isEmpty {
                            Section(direction.title) {
                                ForEach(items) { entry in
                    NavigationLink {
                                        LoanDetailView(
                                            entry: entry,
                                            currencyCode: currencyCode,
                                            onEdit: { activeSheet = .edit(entry) },
                                            onToggleStatus: { toggleStatus(for: entry) }
                                        )
                                    } label: {
                                        LoanRow(entry: entry, currencyCode: currencyCode)
                                    }
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button {
                                            toggleStatus(for: entry)
                                        } label: {
                                            Label(
                                                entry.status == .open ? "Mark settled" : "Reopen",
                                                systemImage: entry.status == .open ? "checkmark.circle" : "arrow.uturn.backward.circle"
                                            )
                                        }
                                        .tint(entry.status == .open ? .green : .orange)

                                        Button(role: .destructive) {
                                            delete(entry)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                    .contextMenu {
                                        Button("Edit") { activeSheet = .edit(entry) }
                                        Button(entry.status == .open ? "Mark as settled" : "Reopen") {
                                            toggleStatus(for: entry)
                                        }
                                        Divider()
                                        Button(role: .destructive) {
                                            delete(entry)
                    } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                }
                                .onDelete { offsets in
                                    deleteItems(at: offsets, in: items)
                                }
                            }
                        }
                    }
                }
            }
            .overlay {
                if displayedEntries.isEmpty {
                    ContentUnavailableView(
                        "No records yet",
                        systemImage: "tray",
                        description: Text("Start by tracking who owes who. Tap the plus button to add your first record."))
                    .padding()
                }
            }
#if os(iOS)
            .listStyle(.insetGrouped)
#endif
            .navigationTitle("Agakarine")
            .toolbar {
#if os(iOS)
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        activeSheet = .new
                    } label: {
                        Label("New entry", systemImage: "plus")
                    }
                }
#else
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        activeSheet = .new
                    } label: {
                        Label("New entry", systemImage: "plus")
                    }
                }
#endif
            }
            .searchable(text: $searchText)
        }
        .sheet(item: $activeSheet) { item in
            switch item {
            case .new:
                LoanEntryEditor(mode: .create) { entry in
                    modelContext.insert(entry)
                }
            case .edit(let entry):
                LoanEntryEditor(mode: .edit(entry)) { _ in }
            }
        }
    }
}

private extension ContentView {
    enum ActiveSheet: Identifiable {
        case new
        case edit(LoanEntry)

        var id: String {
            switch self {
            case .new:
                return "new"
            case .edit(let entry):
                return String(describing: entry.persistentModelID)
            }
        }
    }

    var displayedEntries: [LoanEntry] {
        entries
            .filter { entry in
                switch filter {
                case .active:
                    return entry.status == .open
                case .overdue:
                    return entry.isOverdue
                case .settled:
                    return entry.status == .settled
                case .all:
                    return true
                }
            }
            .filter { entry in
                guard !searchText.isEmpty else { return true }
                let haystack = "\(entry.personName) \(entry.note)".lowercased()
                return haystack.contains(searchText.lowercased())
            }
    }

    func entries(for direction: LoanEntry.Direction) -> [LoanEntry] {
        displayedEntries.filter { $0.direction == direction }
    }

    var totalYouOwe: Double {
        entries
            .filter { $0.direction == .youOwe && $0.status == .open }
            .reduce(0) { $0 + $1.amount }
    }

    var totalOwedToYou: Double {
        entries
            .filter { $0.direction == .owedToYou && $0.status == .open }
            .reduce(0) { $0 + $1.amount }
    }

    var overdueCount: Int {
        entries.filter { $0.isOverdue }.count
    }

    var settledCount: Int {
        entries.filter { $0.status == .settled }.count
    }

    func toggleStatus(for entry: LoanEntry) {
        withAnimation {
            entry.status = entry.status == .open ? .settled : .open
        }
    }

    func delete(_ entry: LoanEntry) {
        withAnimation {
            modelContext.delete(entry)
        }
    }

    func deleteItems(at offsets: IndexSet, in subset: [LoanEntry]) {
            for index in offsets {
            let entry = subset[index]
            delete(entry)
        }
    }
}

struct SummaryHeader: View {
    let totalYouOwe: Double
    let totalOwedToYou: Double
    let overdueCount: Int
    let settledCount: Int
    let currencyCode: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Overview")
                .font(.callout)
                .foregroundStyle(.secondary)

            HStack(spacing: 16) {
                SummaryTile(
                    title: "You owe",
                    value: totalYouOwe,
                    currencyCode: currencyCode,
                    icon: "arrow.up.circle",
                    tint: .orange
                )
                SummaryTile(
                    title: "Owed to you",
                    value: totalOwedToYou,
                    currencyCode: currencyCode,
                    icon: "arrow.down.circle",
                    tint: .green
                )
            }

            HStack(spacing: 16) {
                BadgeTile(title: "Overdue", count: overdueCount, tint: .red, systemImage: "clock.badge.exclamationmark")
                BadgeTile(title: "Settled", count: settledCount, tint: .blue, systemImage: "checkmark.circle")
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct SummaryTile: View {
    let title: String
    let value: Double
    let currencyCode: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon)
                .foregroundStyle(tint)

            Text(value, format: .currency(code: currencyCode))
                .font(.title3.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(tint.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct BadgeTile: View {
    let title: String
    let count: Int
    let tint: Color
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: systemImage)
                .foregroundStyle(tint)
            Text("\(count)")
                .font(.title3.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(tint.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct LoanRow: View {
    let entry: LoanEntry
    let currencyCode: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: entry.direction.systemImageName)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(entry.direction == .youOwe ? .orange : .green)
                .font(.title2)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(entry.personName)
                        .font(.headline)
                    if entry.isOverdue {
                        Text("Overdue")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.red.opacity(0.15), in: Capsule())
                            .foregroundStyle(.red)
                    } else if entry.status == .settled {
                        Text("Settled")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.15), in: Capsule())
                            .foregroundStyle(.blue)
                    }
                    Spacer()
                }

                if !entry.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(entry.note)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Text(entry.createdAt, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(entry.amount, format: .currency(code: currencyCode))
                .font(.headline)
                .foregroundStyle(entry.direction == .youOwe ? .orange : .green)
        }
        .padding(.vertical, 4)
    }
}

struct LoanDetailView: View {
    let entry: LoanEntry
    let currencyCode: String
    var onEdit: () -> Void
    var onToggleStatus: () -> Void

    var body: some View {
        List {
            Section("Summary") {
                LabeledContent("Person") {
                    Text(entry.personName)
                }
                LabeledContent("Amount") {
                    Text(entry.amount, format: .currency(code: currencyCode))
                        .foregroundStyle(entry.direction == .youOwe ? .orange : .green)
                }
                LabeledContent("Direction") {
                    Text(entry.direction.title)
                }
                LabeledContent("Status") {
                    Text(entry.status.title)
                }
                LabeledContent("Created") {
                    Text(entry.createdAt, style: .date)
                }
                if let dueDate = entry.dueDate {
                    LabeledContent("Due") {
                        Text(dueDate, style: .date)
                            .foregroundStyle(entry.isOverdue ? .red : .primary)
                    }
                }
            }

            if !entry.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Section("Notes") {
                    Text(entry.note)
                }
            }
        }
        .navigationTitle(entry.personName)
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
        .toolbar {
#if os(iOS)
            ToolbarItemGroup(placement: .bottomBar) {
                Button(entry.status == .open ? "Mark as settled" : "Reopen") {
                    onToggleStatus()
                }
                .tint(entry.status == .open ? .green : .orange)

                Spacer()

                Button("Edit") {
                    onEdit()
                }
            }
#else
            ToolbarItem {
                Button(entry.status == .open ? "Mark as settled" : "Reopen") {
                    onToggleStatus()
                }
            }

            ToolbarItem {
                Button("Edit") {
                    onEdit()
                }
            }
#endif
        }
    }
}

struct FilterPicker: View {
    @Binding var filter: LoanFilter

    var body: some View {
        Picker("Filter", selection: $filter) {
            ForEach(LoanFilter.allCases) { filter in
                Text(filter.title).tag(filter)
            }
        }
        .pickerStyle(.segmented)
    }
}

enum LoanFilter: String, CaseIterable, Identifiable {
    case active
    case overdue
    case settled
    case all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .active:
            return "Active"
        case .overdue:
            return "Overdue"
        case .settled:
            return "Settled"
        case .all:
            return "All"
        }
    }
}

struct LoanEntryEditor: View {
    enum Mode {
        case create
        case edit(LoanEntry)
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let mode: Mode
    let onCreate: (LoanEntry) -> Void

    @State private var personName: String
    @State private var amount: Double
    @State private var direction: LoanEntry.Direction
    @State private var status: LoanEntry.Status
    @State private var hasDueDate: Bool
    @State private var dueDate: Date
    @State private var note: String

    private let currencyCode = Locale.current.currency?.identifier ?? "USD"

    init(mode: Mode, onCreate: @escaping (LoanEntry) -> Void) {
        self.mode = mode
        self.onCreate = onCreate

        switch mode {
        case .create:
            _personName = State(initialValue: "")
            _amount = State(initialValue: 0)
            _direction = State(initialValue: .youOwe)
            _status = State(initialValue: .open)
            let defaultDue = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now
            _dueDate = State(initialValue: defaultDue)
            _hasDueDate = State(initialValue: false)
            _note = State(initialValue: "")
        case .edit(let entry):
            _personName = State(initialValue: entry.personName)
            _amount = State(initialValue: entry.amount)
            _direction = State(initialValue: entry.direction)
            _status = State(initialValue: entry.status)
            _dueDate = State(initialValue: entry.dueDate ?? .now)
            _hasDueDate = State(initialValue: entry.dueDate != nil)
            _note = State(initialValue: entry.note)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Relationship") {
                    TextField("Who is this with?", text: $personName)
#if os(iOS)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled(false)
#endif

                    Picker("Type", selection: $direction) {
                        ForEach(LoanEntry.Direction.allCases) { direction in
                            Text(direction.title).tag(direction)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Amount") {
                    TextField("Amount", value: $amount, format: .currency(code: currencyCode))
#if os(iOS)
                        .keyboardType(.decimalPad)
#endif
                }

                Section("Status & due date") {
                    Picker("Status", selection: $status) {
                        ForEach(LoanEntry.Status.allCases) { status in
                            Text(status.title).tag(status)
                        }
                    }
                    .pickerStyle(.segmented)

                    Toggle("Add due date", isOn: $hasDueDate.animation())
                    if hasDueDate {
                        DatePicker("Due date", selection: $dueDate, displayedComponents: .date)
                    }
                }

                Section("Notes") {
                    TextEditor(text: $note)
                        .frame(minHeight: 100)
                }

                if case .edit(let entry) = mode {
                    Section {
                        Button(role: .destructive) {
                            modelContext.delete(entry)
                            dismiss()
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
            .toolbar {
#if os(iOS)
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!isValid)
                }
#else
                ToolbarItem {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem {
                    Button("Save") { save() }
                        .disabled(!isValid)
                }
#endif
            }
        }
        .navigationTitle(navigationTitle)
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
    }

    private var isValid: Bool {
        !personName.trimmingCharacters(in: .whitespaces).isEmpty && amount > 0
    }

    private var navigationTitle: String {
        switch mode {
        case .create:
            return "New entry"
        case .edit:
            return "Edit entry"
        }
    }

    private func save() {
        switch mode {
        case .create:
            let newEntry = LoanEntry(
                personName: personName.trimmingCharacters(in: .whitespacesAndNewlines),
                amount: amount,
                direction: direction,
                status: status,
                dueDate: hasDueDate ? dueDate : nil,
                note: note.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            onCreate(newEntry)
        case .edit(let entry):
            entry.personName = personName.trimmingCharacters(in: .whitespacesAndNewlines)
            entry.amount = amount
            entry.direction = direction
            entry.status = status
            entry.dueDate = hasDueDate ? dueDate : nil
            entry.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        dismiss()
    }
}

#Preview {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: LoanEntry.self, configurations: configuration)

    let sampleEntries = SampleDataFactory.makePreviewEntries()
    sampleEntries.forEach { container.mainContext.insert($0) }

    return ContentView()
        .modelContainer(container)
}

private enum SampleDataFactory {
    static func makePreviewEntries() -> [LoanEntry] {
        [
            LoanEntry(
                personName: "Awa Diop",
                amount: 120_000,
                direction: .youOwe,
                dueDate: Calendar.current.date(byAdding: .day, value: -2, to: .now),
                note: "Groceries and household items"
            ),
            LoanEntry(
                personName: "Kofi Mensah",
                amount: 80_000,
                direction: .owedToYou,
                note: "Short-term business loan"
            ),
            LoanEntry(
                personName: "Mama Lea",
                amount: 45_000,
                direction: .youOwe,
                status: .settled,
                note: "Settled on Tuesday"
            )
        ]
    }
}
