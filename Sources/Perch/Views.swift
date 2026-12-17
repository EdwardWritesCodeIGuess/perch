import SwiftUI
import PerchCore

struct Dropdown: View {
    @ObservedObject var store: Store
    @State private var open: Set<String> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if store.sessions.isEmpty {
                Text("No live sessions").foregroundStyle(.secondary).padding(20).frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(store.sessions) { session in
                            Card(session: session, expanded: isExpanded(session)) {
                                withAnimation(.snappy(duration: 0.2)) { open.formSymmetricDifference([session.id]) }
                            }
                        }
                    }
                    .padding(8)
                }
                .frame(height: min(520, CGFloat(store.sessions.count) * 62 + 140))
            }
            Divider()
            Button("Quit Perch") { NSApp.terminate(nil) }
                .buttonStyle(.plain).foregroundStyle(.secondary).padding(10)
        }
        .frame(width: 360)
    }

    /// Sessions that need you start open; clicking flips any card.
    private func isExpanded(_ session: Session) -> Bool {
        let needs = if case .needsYou = session.state { true } else { false }
        return needs != open.contains(session.id)
    }
}

struct Card: View {
    let session: Session
    let expanded: Bool
    let toggle: () -> Void
    @State private var hover = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(nsImage: Logo.image(session.agent, size: 22))
                VStack(alignment: .leading, spacing: 1) {
                    Text(session.title).font(.system(size: 13, weight: .medium)).lineLimit(1)
                    Text("\(session.folder) · \(session.inTerminal ? "Terminal" : "App")")
                        .font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 4)
                Circle().fill(color).frame(width: 8, height: 8).help(session.state.label)
            }
            if expanded {
                Text(session.state.label).font(.system(size: 11, weight: .semibold)).foregroundStyle(color)
                ForEach(Array(session.lines.enumerated()), id: \.offset) { _, line in
                    Text("\(prefix(line.kind)) \(line.text)")
                        .font(.system(size: 11, design: line.kind == .tool ? .monospaced : .default))
                        .foregroundStyle(line.kind == .tool ? .secondary : .primary)
                        .lineLimit(2)
                }
                Button("Open \(appName)", action: bringForward).controlSize(.small)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.primary.opacity(hover ? 0.09 : 0.05), in: RoundedRectangle(cornerRadius: 10))
        .contentShape(Rectangle())
        .onTapGesture(perform: toggle)
        .onHover { hover = $0 }
    }

    private var color: Color {
        switch session.state {
        case .needsYou: .orange
        case .working: .blue
        case .shell: .teal
        case .idle: .gray
        }
    }

    private func prefix(_ kind: Line.Kind) -> String {
        switch kind {
        case .you: "You:"
        case .agent: "\(session.agent.rawValue):"
        case .tool: "›"
        }
    }

    private var appName: String {
        session.inTerminal ? "Terminal" : (session.agent == .claude ? "Claude" : "ChatGPT")
    }

    private func bringForward() {
        let path = session.inTerminal ? "/System/Applications/Utilities/Terminal.app" : "/Applications/\(appName).app"
        NSWorkspace.shared.openApplication(at: URL(filePath: path), configuration: .init())
    }
}
