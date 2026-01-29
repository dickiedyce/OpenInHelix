import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            openInTerminal(url.path)
        }
        NSApp.reply(toOpenOrPrint: .success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            NSApp.terminate(nil)
        }
    }
    
    func application(_ sender: NSApplication, openFiles filenames: [String]) {
        for path in filenames {
            openInTerminal(path)
        }
        NSApp.reply(toOpenOrPrint: .success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            NSApp.terminate(nil)
        }
    }
    
    func application(_ sender: NSApplication, openFile filename: String) -> Bool {
        openInTerminal(filename)
        return true
    }
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Check command line args for testing
        let args = Array(CommandLine.arguments.dropFirst())
        if !args.isEmpty {
            for arg in args {
                openInTerminal(arg)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                NSApp.terminate(nil)
            }
        }
    }
    
    func openInTerminal(_ path: String) {
        let hx = findHelix()
        // Escape for shell: backslashes and double quotes
        let escaped = path.replacingOccurrences(of: "\\", with: "\\\\")
                          .replacingOccurrences(of: "\"", with: "\\\"")
        
        let script = "tell application \"Terminal\"\nactivate\ndo script \"\(hx) \\\"\(escaped)\\\"\"\nend tell"
        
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
