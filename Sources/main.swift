import Cocoa

enum TerminalApp: String, CaseIterable {
    case terminal = "Terminal"
    case ghostty = "Ghostty"
    case iterm = "iTerm"
    
    var displayName: String { rawValue }
}

class PreferencesWindow: NSWindow {
    private var popup: NSPopUpButton!
    
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 350, height: 120),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        
        title = "OpenInHelix Preferences"
        center()
        isReleasedWhenClosed = false
        
        let contentView = NSView(frame: contentRect(forFrameRect: frame))
        
        let label = NSTextField(labelWithString: "Terminal Application:")
        label.frame = NSRect(x: 20, y: 70, width: 150, height: 20)
        contentView.addSubview(label)
        
        popup = NSPopUpButton(frame: NSRect(x: 170, y: 65, width: 150, height: 30))
        for terminal in TerminalApp.allCases {
            popup.addItem(withTitle: terminal.displayName)
        }
        
        // Load saved preference
        let saved = UserDefaults.standard.string(forKey: "TerminalApp") ?? "Terminal"
        popup.selectItem(withTitle: saved)
        popup.target = self
        popup.action = #selector(terminalChanged)
        contentView.addSubview(popup)
        
        let note = NSTextField(wrappingLabelWithString: "This terminal will be used when opening files in Helix.")
        note.frame = NSRect(x: 20, y: 20, width: 310, height: 35)
        note.font = NSFont.systemFont(ofSize: 11)
        note.textColor = .secondaryLabelColor
        contentView.addSubview(note)
        
        self.contentView = contentView
    }
    
    @objc func terminalChanged() {
        if let selected = popup.selectedItem?.title {
            UserDefaults.standard.set(selected, forKey: "TerminalApp")
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var preferencesWindow: PreferencesWindow?
    var didOpenFiles = false
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenu()
        
        // Check command line args for testing
        let args = Array(CommandLine.arguments.dropFirst())
        if !args.isEmpty {
            didOpenFiles = true
            for arg in args {
                openInTerminal(arg)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                NSApp.terminate(nil)
            }
            return
        }
        
        // If launched without files, show preferences
        DispatchQueue.main.async {
            if !self.didOpenFiles {
                self.showPreferences()
            }
        }
    }
    
    func setupMenu() {
        let mainMenu = NSMenu()
        
        // App menu
        let appMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        appMenuItem.submenu = appMenu
        
        appMenu.addItem(withTitle: "About OpenInHelix", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Preferences…", action: #selector(showPreferencesMenu), keyEquivalent: ",")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Quit OpenInHelix", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        
        mainMenu.addItem(appMenuItem)
        NSApp.mainMenu = mainMenu
    }
    
    @objc func showPreferencesMenu() {
        showPreferences()
    }
    
    func application(_ application: NSApplication, open urls: [URL]) {
        didOpenFiles = true
        for url in urls {
            openInTerminal(url.path)
        }
        NSApp.reply(toOpenOrPrint: .success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            NSApp.terminate(nil)
        }
    }
    
    func application(_ sender: NSApplication, openFiles filenames: [String]) {
        didOpenFiles = true
        for path in filenames {
            openInTerminal(path)
        }
        NSApp.reply(toOpenOrPrint: .success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            NSApp.terminate(nil)
        }
    }
    
    func application(_ sender: NSApplication, openFile filename: String) -> Bool {
        didOpenFiles = true
        openInTerminal(filename)
        return true
    }
    
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showPreferences()
        return true
    }
    
    func showPreferences() {
        NSApp.setActivationPolicy(.regular)
        if preferencesWindow == nil {
            preferencesWindow = PreferencesWindow()
        }
        preferencesWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    func selectedTerminal() -> TerminalApp {
        let saved = UserDefaults.standard.string(forKey: "TerminalApp") ?? "Terminal"
        return TerminalApp(rawValue: saved) ?? .terminal
    }
    
    func openInTerminal(_ path: String) {
        let hx = findHelix()
        let escaped = path.replacingOccurrences(of: "\\", with: "\\\\")
                          .replacingOccurrences(of: "\"", with: "\\\"")
        
        let terminal = selectedTerminal()
        
        switch terminal {
        case .terminal:
            let script = "tell application \"Terminal\"\nactivate\ndo script \"\(hx) \\\"\(escaped)\\\"\"\nend tell"
            runAppleScript(script)
        case .iterm:
            let script = """
            tell application "iTerm"
                activate
                if (count of windows) = 0 then
                    create window with default profile
                end if
                tell current session of current window
                    write text "\(hx) \\"\(escaped)\\""
                end tell
            end tell
            """
            runAppleScript(script)
        case .ghostty:
            // Ghostty needs the command as a single string with proper escaping
            let shellEscaped = path.replacingOccurrences(of: "'", with: "'\\''")
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            proc.arguments = ["-na", "Ghostty", "--args", "-e", "/bin/zsh", "-c", "\(hx) '\(shellEscaped)'"]
            try? proc.run()
            proc.waitUntilExit()
        }
    }
    
    func runAppleScript(_ script: String) {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        proc.arguments = ["-e", script]
        try? proc.run()
        proc.waitUntilExit()
    }
    
    func findHelix() -> String {
        for path in ["/opt/homebrew/bin/hx", "/usr/local/bin/hx", "\(NSHomeDirectory())/.cargo/bin/hx"] {
            if FileManager.default.isExecutableFile(atPath: path) {
                return path
            }
        }
        return "hx"
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
