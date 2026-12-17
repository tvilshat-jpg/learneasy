import SwiftUI

@main
struct CardsApp: App {
    var body: some Scene { WindowGroup { HomeView() } }
}

struct Card: Identifiable {
    let id: String   // вся строка из базы
    let front: String
    let back: String
    let note: String
}

func parse(_ text: String) -> [Card] {
    var seen = Set<String>()
    return text.components(separatedBy: .newlines).compactMap { raw -> Card? in
        let line = raw.trimmingCharacters(in: .whitespaces)
        let p = line.split(separator: "/", maxSplits: 2, omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard p.count >= 2, !p[0].isEmpty, !p[1].isEmpty, seen.insert(line).inserted else { return nil }
        return Card(id: line, front: p[0], back: p[1], note: p.count > 2 ? p[2] : "")
    }
}

func ids(_ s: String) -> Set<String> {
    Set(s.split(separator: "\n").map(String.init))
}

struct HomeView: View {
    @AppStorage("base") private var base = ""
    @AppStorage("selected") private var selected = ""
    @State private var studying = false
    @State private var empty = false

    var chosen: [Card] {
        let s = ids(selected)
        return parse(base).filter { s.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            VStack {
                Spacer()
                Button("Начать") {
                    if chosen.isEmpty { empty = true } else { studying = true }
                }
                .font(.title.bold())
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                Spacer()
                NavigationLink("База") { BaseView() }
                    .font(.title2)
                    .padding(.bottom)
            }
            .alert("Нет выбранных слов", isPresented: $empty) {
                Button("Понятно", role: .cancel) {}
            } message: {
                Text("Откройте «Базу» и отметьте слова галочками.")
            }
            .fullScreenCover(isPresented: $studying) {
                StudyView(queue: chosen.shuffled())
            }
        }
    }
}

struct BaseView: View {
    @AppStorage("base") private var base = ""
    @AppStorage("selected") private var selected = ""
    @State private var editing = false
    @State private var draft = ""

    var body: some View {
        let cards = parse(base)
        let marked = ids(selected)
        let lines = base.components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        List {
            Button("Обновить базу") {
                draft = base
                editing = true
            }
            if !cards.isEmpty {
                let all = cards.allSatisfy { marked.contains($0.id) }
                Button(all ? "Снять все" : "Выбрать все") {
                    selected = all ? "" : cards.map(\.id).joined(separator: "\n")
                }
            }
            if lines.count > cards.count {
                Text("Пропущено строк (повторы или нет «/»): \(lines.count - cards.count)")
                    .foregroundColor(.red)
            }
            ForEach(cards) { card in
                Button {
                    var s = marked
                    if s.remove(card.id) == nil { s.insert(card.id) }
                    selected = s.joined(separator: "\n")
                } label: {
                    HStack {
                        Image(systemName: marked.contains(card.id) ? "checkmark.square.fill" : "square")
                        Text("\(card.front): \(card.back)").foregroundColor(.primary)
                    }
                }
            }
        }
        .navigationTitle("База")
        .sheet(isPresented: $editing) {
            NavigationStack {
                VStack(alignment: .leading) {
                    Text("Каждое слово с новой строки:\nexchange/обмен/iksˈCHānj")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    TextEditor(text: $draft)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .border(Color.gray)
                }
                .padding()
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Отмена") { editing = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Сохранить") {
                            base = draft
                            editing = false
                        }
                    }
                }
            }
        }
    }
}

struct StudyView: View {
    @State var queue: [Card]
    @State private var flipped = false
    @State private var drag: CGFloat = 0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Button("Выйти") { dismiss() }
                Spacer()
                Text("Осталось: \(queue.count)")
            }
            Spacer()
            if let card = queue.first {
                VStack(spacing: 14) {
                    Text(flipped ? card.back : card.front)
                        .font(.system(size: 34, weight: .bold))
                    if flipped && !card.note.isEmpty {
                        Text(card.note).font(.title3).foregroundColor(.secondary)
                    }
                }
                .multilineTextAlignment(.center)
                .padding()
                .frame(maxWidth: .infinity, minHeight: 360)
                .background(Color(.secondarySystemBackground))
                .cornerRadius(20)
                .offset(y: drag)
                .onTapGesture { flipped.toggle() }
                .gesture(
                    DragGesture()
                        .onChanged { drag = $0.translation.height }
                        .onEnded { swipe($0.translation.height) }
                )
            }
            Spacer()
            Text("Вверх: запомнил. Вниз: повторить.")
                .font(.footnote)
                .foregroundColor(.secondary)
        }
        .padding()
    }

    func swipe(_ height: CGFloat) {
        drag = 0
        guard abs(height) > 80, !queue.isEmpty else { return }
        let card = queue.removeFirst()
        if height > 0 { queue.append(card) }
        flipped = false
        if queue.isEmpty { dismiss() }
    }
}
