import ServiceManagement
import SwiftUI
import PerchCore

private enum PerchStyle {
    static let coral = Color(red: 0.84, green: 0.43, blue: 0.32)
    static let mint = Color(red: 0.24, green: 0.68, blue: 0.59)
    static let ink = Color.primary
    static let border = Color.primary.opacity(0.13)
}

struct Dropdown: View {
    @ObservedObject var store: Store
    @State private var open: Set<String> = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var waiting: Int {
        store.sessions.filter { if case .needsYou = $0.state { true } else { false } }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Rectangle().fill(PerchStyle.border).frame(height: 1)
            if store.sessions.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(store.sessions) { session in
                            Card(session: session, expanded: isExpanded(session)) {
                                withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) {
                                    open.formSymmetricDifference([session.id])
                                }
                            }
                        }
                    }
                    .padding(12)
                }
                .frame(height: min(520, max(115, CGFloat(store.sessions.count) * 84 + 115)))
            }
            Rectangle().fill(PerchStyle.border).frame(height: 1)
            footer
        }
        .frame(width: 380)
        .background {
            ZStack {
                Rectangle().fill(.regularMaterial)
                LinearGradient(colors: [PerchStyle.coral.opacity(0.09), .clear, PerchStyle.mint.opacity(0.08)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PERCH / 01").font(.system(size: 10, weight: .bold, design: .monospaced))
                        .tracking(1.4).foregroundStyle(.secondary)
                    Text("Your agents,\nin one place.")
                        .font(.system(size: 25, weight: .bold, design: .rounded))
                        .tracking(-0.8).fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Image(systemName: "bird.fill")
                    .font(.system(size: 19, weight: .bold))
                    .frame(width: 42, height: 42)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 13))
                    .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(PerchStyle.border, lineWidth: 1))
            }
            HStack(spacing: 6) {
                statusPill("\(store.sessions.count) LIVE", color: PerchStyle.mint)
                statusPill(waiting == 0 ? "ALL CLEAR" : "\(waiting) NEED YOU", color: waiting == 0 ? .secondary : PerchStyle.coral)
                Spacer()
                Text("CLAUDE + CODEX").font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(0.6).foregroundStyle(.secondary)
            }
        }
        .padding(16)
    }

    private func statusPill(_ text: String, color: Color) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 5, height: 5)
            Text(text).font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(0.4)
        }
        .padding(.horizontal, 8).padding(.vertical, 6)
        .background(color.opacity(0.12), in: Capsule())
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 9) {
            Image(systemName: "sparkle").font(.system(size: 20)).foregroundStyle(PerchStyle.coral)
            Text("A little quiet up here.").font(.system(size: 16, weight: .bold))
            Text("Your live Claude Code and Codex sessions will show up here.")
                .font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 145, alignment: .leading).padding(.horizontal, 20)
    }

    private var footer: some View {
        HStack {
            Text("LOCAL / LIVE").font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(0.7).foregroundStyle(.secondary)
            Spacer()
            LoginToggle()
            Button("Quit Perch") { NSApp.terminate(nil) }
                .buttonStyle(QuietButtonStyle())
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
    }

    private func isExpanded(_ session: Session) -> Bool {
        let needs = if case .needsYou = session.state { true } else { false }
        return needs != open.contains(session.id)
    }
}

/// Off until you turn it on. macOS lists it under Login Items.
struct LoginToggle: View {
    @State private var on = SMAppService.mainApp.status == .enabled

    var body: some View {
        Toggle("Launch at login", isOn: Binding(get: { on }, set: { wanted in
            do {
                if wanted { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            } catch {
                NSLog("Perch: could not change login item: \(error)")
            }
            on = SMAppService.mainApp.status == .enabled
        }))
        .toggleStyle(.switch).controlSize(.mini).font(.system(size: 11)).foregroundStyle(.secondary)
        .onAppear { on = SMAppService.mainApp.status == .enabled }
    }
}

struct Card: View {
    let session: Session
    let expanded: Bool
    let toggle: () -> Void
    @State private var hover = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var accent: Color { session.agent == .claude ? PerchStyle.coral : PerchStyle.mint }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: toggle) {
                HStack(alignment: .center, spacing: 10) {
                    Image(nsImage: Logo.image(session.agent, size: 26))
                        .frame(width: 38, height: 38)
                        .background(accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 11))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(session.title).font(.system(size: 13, weight: .bold)).lineLimit(1)
                        Text("\(session.folder)  /  \(session.inTerminal ? "Terminal" : "App")")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 2)
                    VStack(alignment: .trailing, spacing: 6) {
                        Circle().fill(color).frame(width: 7, height: 7)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary)
                            .rotationEffect(.degrees(expanded ? 180 : 0))
                    }
                }
                .contentShape(Rectangle())
                .padding(11)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(session.title), \(session.state.label)")
            .accessibilityHint(expanded ? "Collapse session" : "Expand session")

            if expanded {
                VStack(alignment: .leading, spacing: 9) {
                    Rectangle().fill(PerchStyle.border).frame(height: 1)
                    HStack(spacing: 6) {
                        Circle().fill(color).frame(width: 6, height: 6)
                        Text(session.state.label.uppercased())
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(color)
                    }
                    ForEach(Array(session.lines.enumerated()), id: \.offset) { _, line in
                        HStack(alignment: .top, spacing: 8) {
                            Text(prefix(line.kind)).font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(accent).frame(width: 48, alignment: .leading)
                            Text(line.text).font(.system(size: 11, design: line.kind == .tool ? .monospaced : .default))
                                .foregroundStyle(line.kind == .tool ? .secondary : .primary).lineLimit(2)
                        }
                    }
                    Button(action: bringForward) {
                        HStack(spacing: 5) {
                            Text("Open \(appName)")
                            Image(systemName: "arrow.up.right").font(.system(size: 9, weight: .bold))
                        }
                    }
                    .buttonStyle(QuietButtonStyle())
                }
                .padding(.horizontal, 11).padding(.bottom, 11)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 15))
        .background(accent.opacity(hover ? 0.12 : 0.04), in: RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(hover ? accent.opacity(0.45) : PerchStyle.border, lineWidth: 1))
        .shadow(color: .black.opacity(hover ? 0.09 : 0.03), radius: hover ? 10 : 4, y: 3)
        .onHover { value in
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { hover = value }
        }
    }

    private var color: Color {
        switch session.state {
        case .needsYou: PerchStyle.coral
        case .working: PerchStyle.mint
        case .shell: .blue
        case .idle: .secondary
        }
    }

    private func prefix(_ kind: Line.Kind) -> String {
        switch kind {
        case .you: "YOU"
        case .agent: session.agent.rawValue.uppercased()
        case .tool: "TOOL"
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

private struct QuietButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .semibold))
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(.primary.opacity(configuration.isPressed ? 0.15 : 0.07), in: RoundedRectangle(cornerRadius: 8))
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
