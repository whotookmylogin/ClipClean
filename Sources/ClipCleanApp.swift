import AppKit
import SwiftUI
import UserNotifications

@main
struct ClipCleanApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var clipboardChangeCount: Int = 0
    private var hasContent = false
    private var originalText: String?
    private var pasteOriginalItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Single instance check
        let runningApps = NSWorkspace.shared.runningApplications.filter {
            $0.bundleIdentifier == Bundle.main.bundleIdentifier
        }
        if runningApps.count > 1 {
            NSApp.terminate(nil)
            return
        }

        setupStatusItem()
        startClipboardMonitor()
        requestNotificationPermission()
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in }
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        updateIcon()

        let menu = NSMenu()

        let cleanItem = NSMenuItem(title: "Clean Clipboard", action: #selector(cleanClipboard), keyEquivalent: "c")
        cleanItem.keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(cleanItem)

        menu.addItem(NSMenuItem.separator())

        let pasteItem = NSMenuItem(title: "Paste Cleaned Text", action: #selector(pasteCleanedText), keyEquivalent: "v")
        pasteItem.keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(pasteItem)

        pasteOriginalItem = NSMenuItem(title: "Paste Original", action: #selector(pasteOriginalText), keyEquivalent: "o")
        pasteOriginalItem.keyEquivalentModifierMask = [.command, .shift]
        pasteOriginalItem.isEnabled = false
        menu.addItem(pasteOriginalItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q")
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func updateIcon() {
        if let button = statusItem.button {
            let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
            let iconName = hasContent ? "scissors" : "scissors"
            if let image = NSImage(systemSymbolName: iconName, accessibilityDescription: "ClipClean") {
                let configured = image.withSymbolConfiguration(config)
                button.image = configured
            }
        }
    }

    private func startClipboardMonitor() {
        clipboardChangeCount = NSPasteboard.general.changeCount

        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            let currentCount = NSPasteboard.general.changeCount
            if currentCount != self.clipboardChangeCount {
                self.clipboardChangeCount = currentCount
                self.checkClipboardContent()
            }
        }

        checkClipboardContent()
    }

    private func checkClipboardContent() {
        let pasteboard = NSPasteboard.general
        let newHasContent = pasteboard.string(forType: .string)?.isEmpty == false
        if newHasContent != hasContent {
            hasContent = newHasContent
            updateIcon()
        }
    }

    @objc private func cleanClipboard() {
        let pasteboard = NSPasteboard.general
        guard let text = pasteboard.string(forType: .string) else {
            showNotification(title: "ClipClean", body: "No text in clipboard")
            return
        }

        // Save original text before cleaning
        originalText = text
        pasteOriginalItem.isEnabled = true

        let cleaned = cleanText(text)

        pasteboard.clearContents()
        pasteboard.setString(cleaned, forType: .string)

        showNotification(title: "Clipboard Cleaned", body: "Ready to paste")
    }

    @objc private func pasteCleanedText() {
        let pasteboard = NSPasteboard.general
        guard let text = pasteboard.string(forType: .string) else {
            showNotification(title: "ClipClean", body: "No text in clipboard")
            return
        }

        let cleaned = cleanText(text)

        pasteboard.clearContents()
        pasteboard.setString(cleaned, forType: .string)

        // Simulate Cmd+V to paste
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            let source = CGEventSource(stateID: .hidSystemState)

            let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true)  // V key
            keyDown?.flags = .maskCommand
            keyDown?.post(tap: .cghidEventTap)

            let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false)
            keyUp?.flags = .maskCommand
            keyUp?.post(tap: .cghidEventTap)
        }
    }

    @objc private func pasteOriginalText() {
        guard let original = originalText else {
            showNotification(title: "ClipClean", body: "No original text saved")
            return
        }

        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(original, forType: .string)

        // Simulate Cmd+V to paste
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            let source = CGEventSource(stateID: .hidSystemState)

            let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true)  // V key
            keyDown?.flags = .maskCommand
            keyDown?.post(tap: .cghidEventTap)

            let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false)
            keyUp?.flags = .maskCommand
            keyUp?.post(tap: .cghidEventTap)
        }
    }

    private func cleanText(_ text: String) -> String {
        let lines = text.components(separatedBy: "\n")

        // Safety valve: skip cleaning if more than 10 lines
        if lines.count > 10 {
            return text
        }

        // Box drawing characters to remove
        let boxDrawingChars = CharacterSet(charactersIn: "│┃├└┌┐┘┤┬┴┼─━┈┉┊┋╭╮╯╰╱╲╳▏▎▍▌▋▊▉█")

        // Process lines: strip box drawing, handle backslash continuations
        var processedLines: [String] = []
        var continuationBuffer = ""

        for line in lines {
            // Remove box drawing characters
            var cleanedLine = String(line.unicodeScalars.filter { !boxDrawingChars.contains($0) })

            // Trim leading/trailing whitespace from the cleaned line
            cleanedLine = cleanedLine.trimmingCharacters(in: .whitespaces)

            // Skip empty lines after cleaning
            if cleanedLine.isEmpty {
                continue
            }

            // Handle backslash line continuations
            if cleanedLine.hasSuffix("\\") {
                // Remove the trailing backslash and add to buffer with trailing space
                let withoutBackslash = String(cleanedLine.dropLast()).trimmingCharacters(in: .whitespaces)
                continuationBuffer += withoutBackslash + " "
            } else {
                // Complete line - combine with any buffered content
                let fullLine = continuationBuffer + cleanedLine
                continuationBuffer = ""
                processedLines.append(fullLine)
            }
        }

        // Handle any remaining buffer (line ended with \ but no continuation)
        if !continuationBuffer.isEmpty {
            processedLines.append(continuationBuffer)
        }

        // Process each line for prompt stripping
        var finalLines: [String] = []
        for line in processedLines {
            var processedLine = line

            // Strip shell prompts, but preserve Markdown headings
            // A Markdown heading starts with # followed by space and capital letter or looks like a heading
            if processedLine.hasPrefix("$ ") {
                // Always strip $ prompt
                processedLine = String(processedLine.dropFirst(2))
            } else if processedLine.hasPrefix("# ") {
                // Check if this looks like a Markdown heading (capital letter after # )
                let afterPrompt = processedLine.dropFirst(2)
                if let firstChar = afterPrompt.first, firstChar.isUppercase {
                    // Keep as Markdown heading - don't strip
                } else {
                    // Likely a root shell prompt - strip it
                    processedLine = String(afterPrompt)
                }
            }

            finalLines.append(processedLine)
        }

        // Join lines with spaces and collapse multiple spaces
        var result = finalLines.joined(separator: " ")
        while result.contains("  ") {
            result = result.replacingOccurrences(of: "  ", with: " ")
        }
        result = result.trimmingCharacters(in: .whitespaces)

        return result
    }

    private func showNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
