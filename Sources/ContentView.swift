import SwiftUI
import UIKit

struct ScrollEntry: Identifiable, Codable {
    var id = UUID()
    let appName: String
    let minutes: Int
    let taxAmount: Double
    let date: Date
}

struct ContentView: View {
    @ObservedObject var store: StoreManager
    @AppStorage("scrolltax_rate_per_15m") private var ratePer15m: Double = 2.0
    @AppStorage("scrolltax_daily_budget") private var dailyBudgetMinutes: Int = 45
    @AppStorage("scrolltax_entries_json") private var entriesJSON: String = "[]"
    @AppStorage("scrolltax_saved_total") private var savedTotal: Double = 24.0

    @State private var entries: [ScrollEntry] = []
    @State private var selectedApp: String = "TikTok"
    @State private var minutesToAdd: Int = 15
    @State private var showPaywall = false
    @State private var showTouchGrass = false
    @State private var breatheSeconds = 60
    @State private var timerActive = false

    private let freeApps = ["TikTok", "Instagram", "YouTube Shorts"]
    private let proApps = ["TikTok", "Instagram", "YouTube Shorts", "X / Twitter", "Reddit", "Snapchat"]

    private var availableApps: [String] {
        store.isPro ? proApps : freeApps
    }

    private var todayEntries: [ScrollEntry] {
        entries.filter { Calendar.current.isDateInToday($0.date) }
    }

    private var todayMinutes: Int {
        todayEntries.reduce(0) { $0 + $1.minutes }
    }

    private var todayTax: Double {
        todayEntries.reduce(0) { $0 + $1.taxAmount }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    // Dopamine Debt Card
                    VStack(spacing: 12) {
                        HStack {
                            Text("TODAY'S DOPAMINE DEBT")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button {
                                showPaywall = true
                            } label: {
                                Label(store.isPro ? "PRO" : "UPGRADE", systemImage: "crown.fill")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.red.opacity(0.2), in: Capsule())
                                    .foregroundStyle(.red)
                            }
                        }

                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(String(format: "$%.2f", todayTax))
                                .font(.system(size: 46, weight: .black, design: .rounded))
                                .foregroundStyle(todayMinutes > dailyBudgetMinutes ? .red : .white)
                            Text("owed")
                                .font(.headline)
                                .foregroundStyle(.secondary)
                            Spacer()
                        }

                        ProgressView(value: min(Double(todayMinutes), Double(dailyBudgetMinutes)), total: Double(max(dailyBudgetMinutes, 1)))
                            .tint(todayMinutes > dailyBudgetMinutes ? .red : .orange)

                        HStack {
                            Text("\(todayMinutes)m / \(dailyBudgetMinutes)m budget")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(String(format: "Saved: $%.0f", savedTotal))
                                .font(.caption.bold())
                                .foregroundStyle(.green)
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20))

                    // Quick Log Scroll Session
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Log Scroll Session")
                            .font(.headline)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(availableApps, id: \.self) { app in
                                    Button(app) {
                                        selectedApp = app
                                    }
                                    .font(.subheadline.bold())
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(selectedApp == app ? Color.red : Color(.tertiarySystemBackground), in: Capsule())
                                    .foregroundStyle(.white)
                                }
                                if !store.isPro {
                                    Button("+ More Apps") {
                                        showPaywall = true
                                    }
                                    .font(.subheadline.bold())
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Color.yellow.opacity(0.2), in: Capsule())
                                    .foregroundStyle(.yellow)
                                }
                            }
                        }

                        Stepper("Duration: \(minutesToAdd) min", value: $minutesToAdd, in: 5...180, step: 5)

                        Button {
                            logScroll()
                        } label: {
                            let tax = (Double(minutesToAdd) / 15.0) * ratePer15m
                            Text(String(format: "Pay $%.2f Tax & Log", tax))
                                .font(.headline.bold())
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red, in: RoundedRectangle(cornerRadius: 14))
                                .foregroundStyle(.white)
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20))

                    // Touch Grass Reset
                    Button {
                        breatheSeconds = 60
                        timerActive = true
                        showTouchGrass = true
                    } label: {
                        HStack {
                            Image(systemName: "leaf.fill")
                                .font(.title2)
                                .foregroundStyle(.green)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Emergency Touch Grass Reset")
                                    .font(.headline)
                                Text("60s dopamine detox · Earn +$2.00 saved")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20))
                    }
                    .buttonStyle(.plain)

                    // Settings & History
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Recent Taxes")
                            .font(.headline)
                        if entries.isEmpty {
                            Text("No scroll taxes logged yet. Stay locked in.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(entries.prefix(6)) { item in
                                HStack {
                                    Text(item.appName)
                                        .font(.subheadline.bold())
                                    Text("· \(item.minutes)m")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text(String(format: "-$%.2f", item.taxAmount))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.red)
                                }
                                Divider()
                            }
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20))
                }
                .padding()
            }
            .navigationTitle("ScrollTax")
            .onAppear(perform: loadEntries)
            .sheet(isPresented: $showPaywall) {
                PaywallView(store: store)
            }
            .sheet(isPresented: $showTouchGrass) {
                TouchGrassSheet(seconds: $breatheSeconds, active: $timerActive) {
                    savedTotal += 2.0
                }
            }
        }
    }

    private func logScroll() {
        let tax = (Double(minutesToAdd) / 15.0) * ratePer15m
        let entry = ScrollEntry(appName: selectedApp, minutes: minutesToAdd, taxAmount: tax, date: Date())
        entries.insert(entry, at: 0)
        saveEntries()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func loadEntries() {
        guard let data = entriesJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([ScrollEntry].self, from: data) else { return }
        entries = decoded
    }

    private func saveEntries() {
        if let data = try? JSONEncoder().encode(entries),
           let str = String(data: data, encoding: .utf8) {
            entriesJSON = str
        }
    }
}

private struct TouchGrassSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var seconds: Int
    @Binding var active: Bool
    var onComplete: () -> Void
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 24) {
            Text("Put the phone down.")
                .font(.title.bold())
            Text("Look at something 20 feet away and breathe.")
                .foregroundStyle(.secondary)
            ZStack {
                Circle()
                    .stroke(Color.green.opacity(0.25), lineWidth: 14)
                    .frame(width: 180, height: 180)
                Text("\(seconds)s")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(.green)
            }
            Button("Close") {
                active = false
                dismiss()
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .onReceive(timer) { _ in
            guard active else { return }
            if seconds > 1 {
                seconds -= 1
            } else {
                active = false
                onComplete()
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                dismiss()
            }
        }
    }
}
