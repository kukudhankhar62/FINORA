
import SwiftUI
import Combine
import Charts
import Supabase

// MARK: - Transaction Model

struct Transaction: Identifiable, Codable {
    var id = UUID()
    var title: String
    var category: String
    var amount: Double
    var type: String
    var date: Date = Date()
}

// MARK: - Finance Manager

class FinanceManager: ObservableObject {
    @Published var transactions: [Transaction] = [] {
        didSet {
            saveTransactions()
        }
    }

    private let storageKey = "finora_transactions"

    init() {
        loadTransactions()
    }

    var income: Double {
        transactions.filter { $0.type == "Income" }
            .reduce(0) { $0 + $1.amount }
    }

    var expense: Double {
        transactions.filter { $0.type == "Expense" }
            .reduce(0) { $0 + $1.amount }
    }

    var balance: Double {
        income - expense
    }

    func addTransaction(title: String, category: String, amount: Double, type: String) {
        let transaction = Transaction(
            title: title,
            category: category,
            amount: amount,
            type: type
        )
        transactions.insert(transaction, at: 0)
    }

    func updateTransaction(id: UUID, title: String, category: String, amount: Double, type: String) {
        guard let index = transactions.firstIndex(where: { $0.id == id }) else { return }

        transactions[index].title = title
        transactions[index].category = category
        transactions[index].amount = amount
        transactions[index].type = type
    }

    func deleteTransaction(id: UUID) {
        transactions.removeAll { $0.id == id }
    }

    private func saveTransactions() {
        if let data = try? JSONEncoder().encode(transactions) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func loadTransactions() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([Transaction].self, from: data) else {
            return
        }
        transactions = saved
    }
}

// MARK: - Main Dashboard

struct ContentView: View {
    @StateObject private var manager = FinanceManager()
    @State private var showingAdd = false
    @State private var selectedTransaction: Transaction?
    @State private var showingAnalytics = false

    private let background = Color(red: 0.035, green: 0.055, blue: 0.12)
    private let cyan = Color(red: 0.15, green: 0.85, blue: 0.95)

    var body: some View {
        NavigationStack {
            ZStack {
                background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        header

                        balanceCard

                        HStack(spacing: 14) {
                            summaryCard(
                                title: "Income",
                                amount: manager.income,
                                icon: "arrow.down.left",
                                color: .green
                            )

                            summaryCard(
                                title: "Expense",
                                amount: manager.expense,
                                icon: "arrow.up.right",
                                color: .red
                            )
                        }

                        Button {
                            showingAnalytics = true
                        } label: {
                            HStack {
                                Image(systemName: "chart.bar.xaxis")
                                Text("View Analytics")
                                Spacer()
                                Image(systemName: "arrow.right")
                            }
                            .font(.headline)
                            .foregroundStyle(.white)
                            .padding()
                            .background(
                                LinearGradient(
                                    colors: [.blue, cyan],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }

                        transactionSection
                    }
                    .padding()
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showingAdd) {
                TransactionEditorView(manager: manager, transaction: nil)
            }
            .sheet(item: $selectedTransaction) { transaction in
                TransactionEditorView(manager: manager, transaction: transaction)
            }
            .sheet(isPresented: $showingAnalytics) {
                AnalyticsView(manager: manager)
            }
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text("FINORA")
                    .font(.largeTitle.bold())
                    .foregroundStyle(cyan)

                Text("Your Money. Your Control.")
                    .font(.caption)
                    .foregroundStyle(.gray)
            }

            Spacer()

            Button {
                showingAdd = true
            } label: {
                Image(systemName: "plus")
                    .font(.title2.bold())
                    .foregroundStyle(.black)
                    .frame(width: 48, height: 48)
                    .background(cyan)
                    .clipShape(Circle())
            }
        }
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("TOTAL BALANCE")
                .font(.caption.bold())
                .foregroundStyle(.white.opacity(0.7))

            Text(manager.balance, format: .currency(code: "INR"))
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            Text("Your financial overview")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(
            LinearGradient(
                colors: [Color.blue.opacity(0.8), Color.cyan.opacity(0.55)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private func summaryCard(title: String, amount: Double, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.title2)

            Text(title)
                .foregroundStyle(.gray)
                .font(.subheadline)

            Text(amount, format: .currency(code: "INR"))
                .font(.headline)
                .foregroundStyle(.white)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var transactionSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Recent Transactions")
                    .font(.title3.bold())
                    .foregroundStyle(.white)

                Spacer()

                Button("Add New") {
                    showingAdd = true
                }
                .foregroundStyle(cyan)
            }

            if manager.transactions.isEmpty {
                Text("No transactions yet. Tap + to add one.")
                    .foregroundStyle(.gray)
                    .padding(.vertical, 20)
            } else {
                ForEach(manager.transactions) { transaction in
                    Button {
                        selectedTransaction = transaction
                    } label: {
                        TransactionRow(transaction: transaction)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - Transaction Row

struct TransactionRow: View {
    let transaction: Transaction

    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: transaction.type == "Income" ? "arrow.down.left" : "arrow.up.right")
                .foregroundStyle(transaction.type == "Income" ? .green : .red)
                .frame(width: 42, height: 42)
                .background(Color.white.opacity(0.08))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(transaction.title)
                    .font(.headline)
                    .foregroundStyle(.white)

                Text(transaction.category)
                    .font(.caption)
                    .foregroundStyle(.gray)
            }

            Spacer()

            Text("\(transaction.type == "Income" ? "+" : "-")₹\(transaction.amount, specifier: "%.2f")")
                .font(.subheadline.bold())
                .foregroundStyle(transaction.type == "Income" ? .green : .red)
        }
        .padding()
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }
}

// MARK: - Add / Edit Transaction

struct TransactionEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var manager: FinanceManager

    let transaction: Transaction?

    @State private var title = ""
    @State private var amount = ""
    @State private var category = "Food"
    @State private var type = "Expense"
    @State private var showDeleteAlert = false

    private let categories = [
        "Food", "Travel", "Shopping", "Bills",
        "Salary", "Health", "Entertainment", "Other"
    ]

    var isEditing: Bool {
        transaction != nil
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.035, green: 0.055, blue: 0.12)
                    .ignoresSafeArea()

                Form {
                    Section("Transaction Type") {
                        Picker("Type", selection: $type) {
                            Text("Expense").tag("Expense")
                            Text("Income").tag("Income")
                        }
                        .pickerStyle(.segmented)
                    }

                    Section("Details") {
                        TextField("Description", text: $title)

                        TextField("Amount (₹)", text: $amount)
                            .keyboardType(.decimalPad)

                        Picker("Category", selection: $category) {
                            ForEach(categories, id: \.self) { item in
                                Text(item).tag(item)
                            }
                        }
                    }

                    Section {
                        Button(isEditing ? "Update Transaction" : "Save Transaction") {
                            saveTransaction()
                        }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || (Double(amount) ?? 0) <= 0)
                        .frame(maxWidth: .infinity)
                    }

                    if isEditing {
                        Section {
                            Button("Delete Transaction", role: .destructive) {
                                showDeleteAlert = true
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle(isEditing ? "Edit Transaction" : "Add Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
            .alert("Delete Transaction?", isPresented: $showDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    if let transaction {
                        manager.deleteTransaction(id: transaction.id)
                    }
                    dismiss()
                }
            } message: {
                Text("This transaction will be permanently deleted.")
            }
            .onAppear {
                if let transaction {
                    title = transaction.title
                    amount = String(transaction.amount)
                    category = transaction.category
                    type = transaction.type
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func saveTransaction() {
        guard let value = Double(amount), value > 0 else { return }

        if let transaction {
            manager.updateTransaction(
                id: transaction.id,
                title: title,
                category: category,
                amount: value,
                type: type
            )
        } else {
            manager.addTransaction(
                title: title,
                category: category,
                amount: value,
                type: type
            )
        }

        dismiss()
    }
}

// MARK: - Analytics

enum AnalyticsPeriod: String, CaseIterable {
    case daily = "Daily"
    case weekly = "Weekly"
    case monthly = "Monthly"
}

struct AnalyticsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var manager: FinanceManager

    @State private var selectedPeriod: AnalyticsPeriod = .monthly

    private let cyan = Color(red: 0.15, green: 0.85, blue: 0.95)

    private var filteredTransactions: [Transaction] {
        let calendar = Calendar.current
        let now = Date()

        return manager.transactions.filter { transaction in
            switch selectedPeriod {
            case .daily:
                return calendar.isDate(transaction.date, inSameDayAs: now)
            case .weekly:
                return calendar.dateInterval(of: .weekOfYear, for: now)?
                    .contains(transaction.date) ?? false
            case .monthly:
                return calendar.isDate(transaction.date, equalTo: now, toGranularity: .month)
            }
        }
    }

    private var filteredIncome: Double {
        filteredTransactions.filter { $0.type == "Income" }
            .reduce(0) { $0 + $1.amount }
    }

    private var filteredExpense: Double {
        filteredTransactions.filter { $0.type == "Expense" }
            .reduce(0) { $0 + $1.amount }
    }

    private var categoryTotals: [(name: String, amount: Double)] {
        let expenses = filteredTransactions.filter { $0.type == "Expense" }
        let grouped = Dictionary(grouping: expenses, by: { $0.category })

        return grouped.map { key, values in
            (name: key, amount: values.reduce(0) { $0 + $1.amount })
        }
        .sorted { $0.amount > $1.amount }
    }

    private var monthlyChartData: [MonthlyChartItem] {
        let calendar = Calendar.current
        let now = Date()

        return (0..<6).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .month, value: -offset, to: now) else {
                return nil
            }

            let monthTransactions = manager.transactions.filter {
                calendar.isDate($0.date, equalTo: date, toGranularity: .month)
            }

            return MonthlyChartItem(
                month: date.formatted(.dateTime.month(.abbreviated)),
                income: monthTransactions.filter { $0.type == "Income" }.reduce(0) { $0 + $1.amount },
                expense: monthTransactions.filter { $0.type == "Expense" }.reduce(0) { $0 + $1.amount }
            )
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.035, green: 0.055, blue: 0.12)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        Text("Your financial performance")
                            .font(.subheadline)
                            .foregroundStyle(.gray)

                        periodPicker

                        HStack(spacing: 12) {
                            analyticsCard(title: "Income", amount: filteredIncome, color: .green)
                            analyticsCard(title: "Expense", amount: filteredExpense, color: .red)
                        }

                        analyticsCard(
                            title: "Savings",
                            amount: filteredIncome - filteredExpense,
                            color: cyan
                        )

                        monthlyChart

                        categoryChart
                    }
                    .padding()
                }
            }
            .navigationTitle("Analytics")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(cyan)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var periodPicker: some View {
        Picker("Period", selection: $selectedPeriod) {
            ForEach(AnalyticsPeriod.allCases, id: \.self) { period in
                Text(period.rawValue).tag(period)
            }
        }
        .pickerStyle(.segmented)
    }

    private func analyticsCard(title: String, amount: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.gray)

            Text(amount, format: .currency(code: "INR"))
                .font(.headline)
                .foregroundStyle(color)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var monthlyChart: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Income vs Expense")
                .font(.headline)
                .foregroundStyle(.white)

            Chart(monthlyChartData) { item in
                BarMark(
                    x: .value("Month", item.month),
                    y: .value("Amount", item.income)
                )
                .foregroundStyle(.green)
                .position(by: .value("Type", "Income"))

                BarMark(
                    x: .value("Month", item.month),
                    y: .value("Amount", item.expense)
                )
                .foregroundStyle(.red)
                .position(by: .value("Type", "Expense"))
            }
            .frame(height: 220)

            HStack {
                Label("Income", systemImage: "circle.fill")
                    .foregroundStyle(.green)
                Spacer()
                Label("Expense", systemImage: "circle.fill")
                    .foregroundStyle(.red)
            }
            .font(.caption)
        }
        .padding()
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var categoryChart: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Expense by Category")
                .font(.headline)
                .foregroundStyle(.white)

            if categoryTotals.isEmpty {
                Text("No expenses in this period.")
                    .foregroundStyle(.gray)
                    .padding(.vertical, 20)
            } else {
                Chart(categoryTotals, id: \.name) { item in
                    BarMark(
                        x: .value("Amount", item.amount),
                        y: .value("Category", item.name)
                    )
                    .foregroundStyle(cyan)
                    .cornerRadius(5)
                }
                .frame(height: CGFloat(max(140, categoryTotals.count * 42)))

                ForEach(categoryTotals, id: \.name) { item in
                    HStack {
                        Text(item.name)
                            .foregroundStyle(.white)
                        Spacer()
                        Text(item.amount, format: .currency(code: "INR"))
                            .foregroundStyle(cyan)
                    }
                    .font(.subheadline)
                }
            }
        }
        .padding()
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - Chart Data

struct MonthlyChartItem: Identifiable {
    var id: String { month }
    let month: String
    let income: Double
    let expense: Double
}

#Preview {
    ContentView()
}
