import AppKit
import WebKit

// Manual local regression fixture. The page is offline and records only
// event counters and whether a known synthetic result was inserted.
final class OfflineEditorHarness: NSObject, NSApplicationDelegate, WKNavigationDelegate, WKScriptMessageHandler {
    var window: NSWindow!
    var view: WKWebView!

    func applicationDidFinishLaunching(_ notification: Notification) {
        let configuration = WKWebViewConfiguration()
        configuration.userContentController.add(self, name: "report")
        view = WKWebView(frame: .zero, configuration: configuration)
        view.navigationDelegate = self
        window = NSWindow(contentRect: NSRect(x: 180, y: 250, width: 700, height: 310), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        window.title = "LKK Offline Editing Regression"
        window.contentView = view
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        view.loadHTMLString("""
        <!doctype html><html><meta charset='utf-8'><style>body{font:16px system-ui;padding:20px}#editor{border:2px solid #888;border-radius:8px;height:90px;padding:10px;font:20px system-ui}#summary{font:13px monospace;overflow-wrap:anywhere}</style>
        <h2>Offline contenteditable regression</h2><div id='editor' contenteditable='true' role='textbox'></div><button id='reset'>Reset fixture</button><p id='summary'></p>
        <script>
        const editor=document.getElementById('editor'); let down=0,up=0,arrows=0,enter=0,backspace=0,shift=0;
        function report(){const text=editor.innerText, result={down,up,arrows,enter,backspace,shift,calculator:text==='134.4',emoji:text.includes('💜'),empty:text.trim()===''}; document.getElementById('summary').textContent=JSON.stringify(result);window.webkit.messageHandlers.report.postMessage(result);}
        editor.addEventListener('keydown',e=>{down++;if(e.key.startsWith('Arrow'))arrows++;if(e.key==='Enter')enter++;if(e.key==='Backspace')backspace++;if(e.key==='Shift')shift++;report();});
        editor.addEventListener('keyup',e=>{up++;report();});
        editor.addEventListener('input',report); document.getElementById('reset').onclick=()=>{editor.textContent='';down=up=arrows=enter=backspace=shift=0;editor.focus();report();};editor.focus();report();
        </script></html>
        """, baseURL: nil)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        webView.evaluateJavaScript("document.getElementById('editor').focus()")
        print("READY"); fflush(stdout)
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if let data = try? JSONSerialization.data(withJSONObject: message.body), let line = String(data: data, encoding: .utf8) {
            print(line); fflush(stdout)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate = OfflineEditorHarness()
app.delegate = delegate
app.run()
