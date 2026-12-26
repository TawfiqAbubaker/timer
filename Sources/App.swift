import AppKit
import SwiftUI

@MainActor
final class TimerModel: ObservableObject {
    enum Phase { case editing, running, paused, done }

    @Published private(set) var phase = Phase.editing
    @Published private(set) var remaining: Double = 0
    @Published private(set) var rejected = 0
    @Published var text = ""

    private(set) var total: Double = 1
    private var end = Date()
    private var ticker: Timer?
    private var activity: NSObjectProtocol?
    private let chime = NSSound(named: "Glass")

    var clock: String { formatDuration(Int(remaining.rounded(.up))) }

    func start() {
        guard let seconds = parseDuration(text) else { rejected += 1; return }
        total = Double(seconds)
        remaining = total
        run()
    }

    func togglePause() {
        if phase == .running {
            tick()
            guard phase == .running else { return }
            stopTicking()
            phase = .paused
        } else if phase == .paused {
            run()
        }
    }

    func reset() {
        stopTicking()
        text = ""
        phase = .editing
    }

    private func run() {
        end = Date().addingTimeInterval(remaining)
        phase = .running
        // Keeps App Nap from delaying the chime while in the background.
        activity = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep, reason: "Timer running")
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    private func tick() {
        remaining = max(0, end.timeIntervalSinceNow)
        guard remaining == 0 else { return }
        stopTicking()
        phase = .done
        chime?.play()
        NSApp.windows.first?.orderFrontRegardless()
    }

    private func stopTicking() {
        ticker?.invalidate()
        ticker = nil
        if let activity { ProcessInfo.processInfo.endActivity(activity) }
        activity = nil
    }
}

struct Shake: GeometryEffect {
    var animatableData: CGFloat
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 5 * sin(animatableData * .pi * 4), y: 0))
    }
}

struct TimerView: View {
    @ObservedObject var model: TimerModel
    @FocusState private var focused: Bool

    var body: some View {
        content
            .font(.system(size: 22, weight: .medium, design: .rounded))
            .monospacedDigit()
            .padding(.horizontal, 20)
            .frame(width: 220, height: 56)
            .contentShape(.capsule)
            .glassEffect(.clear.tint(.black.opacity(0.2)), in: .capsule)
            .gesture(WindowDragGesture())
            .modifier(Shake(animatableData: CGFloat(model.rejected)))
            .animation(.linear(duration: 0.3), value: model.rejected)
            .padding(20)
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .editing:
            HStack(spacing: 8) {
                TextField("3 min", text: $model.text)
                    .textFieldStyle(.plain)
                    .focused($focused)
                    .onSubmit { model.start() }
                    .onAppear { focused = true }
                    .accessibilityLabel("Duration")
                if let seconds = parseDuration(model.text) {
                    Text(formatDuration(seconds))
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .fixedSize()
                }
            }
        case .running, .paused:
            HStack {
                Text(model.clock)
                    .opacity(model.phase == .paused ? 0.45 : 1)
                Spacer()
                Button { model.togglePause() } label: {
                    ZStack {
                        Circle().stroke(.primary.opacity(0.15), lineWidth: 2.5)
                        Circle()
                            .trim(from: 0, to: model.remaining / model.total)
                            .stroke(.primary, style: .init(lineWidth: 2.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Image(systemName: model.phase == .paused ? "play.fill" : "pause.fill")
                            .font(.system(size: 9))
                    }
                    .frame(width: 26, height: 26)
                    .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(model.phase == .paused ? "Resume" : "Pause")
            }
        case .done:
            Button { model.reset() } label: {
                Text("Done").frame(maxWidth: .infinity).contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }
}

final class GlassWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = TimerModel()
    private var window: NSWindow!
    private var keyMonitor: Any?

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()
        window = GlassWindow(contentRect: NSRect(x: 0, y: 0, width: 260, height: 96),
                             styleMask: .borderless, backing: .buffered, defer: false)
        window.title = "Timer"
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.contentView = NSHostingView(rootView: TimerView(model: model))
        window.center()
        window.setFrameAutosaveName("Timer")
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) ?? false } ? nil : event
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    /// Returns true when the key was consumed.
    private func handle(_ event: NSEvent) -> Bool {
        guard !event.modifierFlags.contains(.command) else { return false }
        let (escape, space, enter, keypadEnter): (UInt16, UInt16, UInt16, UInt16) = (53, 49, 36, 76)
        switch model.phase {
        case .editing:
            guard event.keyCode == escape else { return false }
            model.text = ""
        case .running, .paused:
            if event.keyCode == escape { model.reset() }
            else if [space, enter, keypadEnter].contains(event.keyCode), !event.isARepeat { model.togglePause() }
            else { return false }
        case .done:
            guard !event.isARepeat else { return true }
            model.reset()
        }
        return true
    }

    private func buildMenu() {
        let bar = NSMenu()
        func add(_ title: String, _ items: [(String, Selector, String)]) {
            let menu = NSMenu(title: title)
            for (name, action, key) in items { menu.addItem(withTitle: name, action: action, keyEquivalent: key) }
            let item = NSMenuItem()
            item.submenu = menu
            bar.addItem(item)
        }
        add("Timer", [("Hide Timer", #selector(NSApplication.hide(_:)), "h"),
                      ("Quit Timer", #selector(NSApplication.terminate(_:)), "q")])
        add("Edit", [("Cut", #selector(NSText.cut(_:)), "x"),
                     ("Copy", #selector(NSText.copy(_:)), "c"),
                     ("Paste", #selector(NSText.paste(_:)), "v"),
                     ("Select All", #selector(NSText.selectAll(_:)), "a")])
        NSApp.mainMenu = bar
    }
}
