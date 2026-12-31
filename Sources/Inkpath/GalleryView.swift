import InkpathCore
import InkpathPrint
import SwiftUI

struct GalleryView: View {
    let open: (String) -> Void
    @Environment(Journal.self) private var journal
    @AppStorage(Setting.style) private var style = Style.ink
    @AppStorage(Setting.units) private var units = Units.system
    @State private var deleting: String?
    @State private var problem: String?
    /// Today is drawn as it was when the gallery opened, not again every few seconds.
    @State private var revision = 0

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 230, maximum: 340), spacing: 32)], spacing: 34) {
                ForEach(Month.split(journal.days)) { month in
                    Section {
                        ForEach(month.days, id: \.self) { name in
                            Button { open(name) } label: {
                                VStack(alignment: .leading, spacing: 10) {
                                    Thumbnail(name: name, revision: name == journal.today ? revision : 0, style: style, units: units)
                                        .shadow(color: .black.opacity(0.10), radius: 1, y: 1)
                                        .shadow(color: .black.opacity(0.16), radius: 10, y: 6)
                                    Text(label(name)).font(.system(.callout, design: .serif)).foregroundStyle(.secondary)
                                }
                            }
                            .buttonStyle(Frame())
                            .accessibilityLabel(label(name))
                            .contextMenu { Button("Delete This Day…", role: .destructive) { deleting = name } }
                        }
                    } header: {
                        MonthHeader(month: month, units: units)
                    }
                }
            }
            .padding(36)
        }
        .onAppear { journal.flush(); revision = journal.revision }
        .overlay {
            if journal.days.isEmpty {
                ContentUnavailableView("No prints yet", systemImage: "square.grid.2x2", description: Text("Your first day will hang here."))
            }
        }
        .confirmationDialog("Delete \(deleting.map(label) ?? "this day")?", isPresented: Binding { deleting != nil } set: { if !$0 { deleting = nil } }, presenting: deleting) { name in
            Button("Delete", role: .destructive) { do { try journal.delete([name]) } catch { problem = error.localizedDescription } }
        } message: { _ in
            Text("Its drawing and numbers are gone for good.")
        }
        .alert("That didn't work", isPresented: .constant(problem != nil)) { Button("OK") { problem = nil } } message: { Text(problem ?? "") }
    }

    private func label(_ name: String) -> String {
        if name == journal.today { return "Today" }
        guard let date = DayStore.date(of: name) else { return name }
        let isThisYear = Calendar.current.isDate(date, equalTo: .now, toGranularity: .year)
        return date.formatted(isThisYear ? .dateTime.weekday(.wide).month(.wide).day() : .dateTime.month(.wide).day().year())
    }

    /// By itself, so that only this follows today's numbers, not every picture.
    private struct MonthHeader: View {
        let month: Month
        let units: Units
        @Environment(Journal.self) private var journal

        var body: some View {
            let sum = month.days.compactMap(journal.numbers).reduce(Numbers(), +)
            HStack(alignment: .firstTextBaseline) {
                Text(DayStore.date(of: month.id + "-01")?.formatted(.dateTime.month(.wide).year()) ?? month.id).font(.system(.title2, design: .serif))
                Spacer()
                Text("\(units.distance(sum.millimeters)), \(sum.clicks.formatted()) \(sum.clicks == 1 ? "click" : "clicks")")
                    .font(.callout).monospacedDigit().foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        }
    }

    private struct Frame: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label.contentShape(.rect).scaleEffect(configuration.isPressed ? 0.98 : 1).animation(.snappy(duration: 0.15), value: configuration.isPressed)
        }
    }
}
