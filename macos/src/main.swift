import Cocoa

let GREEN = NSColor(red: 30.0/255.0, green: 140.0/255.0, blue: 30.0/255.0, alpha: 1)
let DGREEN = NSColor(red: 20.0/255.0, green: 102.0/255.0, blue: 42.0/255.0, alpha: 1)
let LYELLOW = NSColor(red: 1.0, green: 1.0, blue: 224.0/255.0, alpha: 1)
let SUBCOL = NSColor(red: 224.0/255.0, green: 242.0/255.0, blue: 207.0/255.0, alpha: 1)
let BORDERC = NSColor(red: 157.0/255.0, green: 185.0/255.0, blue: 154.0/255.0, alpha: 1)
let GOLD = NSColor(red: 193.0/255.0, green: 154.0/255.0, blue: 0, alpha: 1)
let ERRCOL = NSColor(red: 170.0/255.0, green: 0, blue: 0, alpha: 1)

final class AppDelegate: NSObject, NSApplicationDelegate, NSTextFieldDelegate {
    var window: NSWindow!
    var serverView: NSView!
    var contactsView: NSView!
    var chatView: NSView!
    var hostField: NSTextField!
    var portField: NSTextField!
    var emailField: NSTextField!
    var protoSeg: NSSegmentedControl!
    var serverStatus: NSTextField!
    var entrarBtn: NSButton!
    var whoLabel: NSTextField!
    var contactsTitle: NSTextField!
    var contactsStack: NSStackView!
    var contactsScroll: NSScrollView!
    var contactsStatus: NSTextField!
    var chatTitle: NSTextField!
    var chatStatus: NSTextField!
    var msgStack: NSStackView!
    var msgScroll: NSScrollView!
    var msgField: NSTextField!
    let ud = UserDefaults.standard
    var email = ""
    var other = ""
    var base = ""
    var contactsList: [String] = []
    var messages: [(from: String, text: String, time: String)] = []
    var lastSig = ""
    var chatSession = 0
    var hbTimer: Timer?
    var contactsTimer: Timer?

    func applicationDidFinishLaunching(_ n: Notification) {
        NSApp.setActivationPolicy(.regular)
        buildUI()
        showServer()
        window.makeKeyAndOrderFront(nil)
        window.setFrame(NSRect(x: 0, y: 0, width: 440, height: 640), display: true)
        window.center()
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }

    func label(_ s: String, size: CGFloat, bold: Bool = false, color: NSColor = .black, align: NSTextAlignment = .left) -> NSTextField {
        let l = NSTextField(labelWithString: s)
        l.font = bold ? NSFont.boldSystemFont(ofSize: size) : NSFont.systemFont(ofSize: size)
        l.textColor = color
        l.alignment = align
        l.lineBreakMode = .byWordWrapping
        l.maximumNumberOfLines = 0
        return l
    }
    func textField(_ val: String, _ ph: String) -> NSTextField {
        let f = NSTextField(frame: .zero)
        f.stringValue = val
        f.placeholderString = ph
        f.font = NSFont.systemFont(ofSize: 14)
        f.textColor = .black
        f.backgroundColor = .white
        f.translatesAutoresizingMaskIntoConstraints = false
        f.heightAnchor.constraint(equalToConstant: 28).isActive = true
        return f
    }
    func bigButton(_ t: String, _ sel: Selector) -> NSButton {
        let b = NSButton(title: t, target: self, action: sel)
        b.bezelColor = GREEN
        b.attributedTitle = NSAttributedString(string: t, attributes: [.foregroundColor: NSColor.white, .font: NSFont.boldSystemFont(ofSize: 16)])
        b.translatesAutoresizingMaskIntoConstraints = false
        b.heightAnchor.constraint(equalToConstant: 38).isActive = true
        return b
    }
    func plainButton(_ t: String, _ sel: Selector) -> NSButton {
        let b = NSButton(title: t, target: self, action: sel)
        b.font = NSFont.systemFont(ofSize: 14)
        b.bezelColor = LYELLOW
        b.attributedTitle = NSAttributedString(string: t, attributes: [.foregroundColor: NSColor.black, .font: NSFont.systemFont(ofSize: 14)])
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }
    func scrollWithStack() -> (NSScrollView, NSStackView) {
        let sv = NSScrollView(frame: .zero)
        sv.borderType = .noBorder
        sv.drawsBackground = false
        sv.hasVerticalScroller = true
        sv.autohidesScrollers = true
        sv.translatesAutoresizingMaskIntoConstraints = false
        let doc = NSView(frame: .zero)
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.spacing = 6
        stack.alignment = .leading
        stack.distribution = .fill
        stack.edgeInsets = NSEdgeInsets(top: 10, left: 12, bottom: 10, right: 12)
        stack.translatesAutoresizingMaskIntoConstraints = false
        doc.addSubview(stack)
        stack.leadingAnchor.constraint(equalTo: doc.leadingAnchor).isActive = true
        stack.trailingAnchor.constraint(equalTo: doc.trailingAnchor).isActive = true
        stack.topAnchor.constraint(equalTo: doc.topAnchor).isActive = true
        stack.bottomAnchor.constraint(equalTo: doc.bottomAnchor).isActive = true
        sv.documentView = doc
        stack.widthAnchor.constraint(equalTo: sv.contentView.widthAnchor).isActive = true
        return (sv, stack)
    }
    func clearStack(_ stack: NSStackView) {
        for v in stack.arrangedSubviews { stack.removeArrangedSubview(v); v.removeFromSuperview() }
    }

    func buildUI() {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 440, height: 640),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "Old.Chat"
        window.minSize = NSSize(width: 360, height: 480)
        window.center()
        let root = NSView(frame: .zero)
        root.wantsLayer = true
        root.layer?.backgroundColor = LYELLOW.cgColor
        guard let content = window.contentView else { return }
        content.addSubview(root)
        root.translatesAutoresizingMaskIntoConstraints = false
        root.leadingAnchor.constraint(equalTo: content.leadingAnchor).isActive = true
        root.trailingAnchor.constraint(equalTo: content.trailingAnchor).isActive = true
        root.topAnchor.constraint(equalTo: content.topAnchor).isActive = true
        root.bottomAnchor.constraint(equalTo: content.bottomAnchor).isActive = true
        root.widthAnchor.constraint(greaterThanOrEqualToConstant: 440).isActive = true
        root.heightAnchor.constraint(greaterThanOrEqualToConstant: 600).isActive = true
        let header = NSView(frame: .zero)
        header.wantsLayer = true
        header.layer?.backgroundColor = GREEN.cgColor
        header.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(header)
        header.leadingAnchor.constraint(equalTo: root.leadingAnchor).isActive = true
        header.trailingAnchor.constraint(equalTo: root.trailingAnchor).isActive = true
        header.topAnchor.constraint(equalTo: root.topAnchor).isActive = true
        header.heightAnchor.constraint(equalToConstant: 66).isActive = true
        let ht = NSTextField(labelWithString: "")
        let ha = NSMutableAttributedString(string: "Old", attributes: [.foregroundColor: NSColor.white, .font: NSFont.boldSystemFont(ofSize: 20)])
        ha.append(NSAttributedString(string: ".", attributes: [.foregroundColor: NSColor(red: 1, green: 232.0/255.0, blue: 115.0/255.0, alpha: 1), .font: NSFont.boldSystemFont(ofSize: 20)]))
        ha.append(NSAttributedString(string: "Chat", attributes: [.foregroundColor: NSColor.white, .font: NSFont.boldSystemFont(ofSize: 20)]))
        ht.attributedStringValue = ha
        ht.translatesAutoresizingMaskIntoConstraints = false
        header.addSubview(ht)
        ht.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 16).isActive = true
        ht.topAnchor.constraint(equalTo: header.topAnchor, constant: 10).isActive = true
        let hs = label("Mensageiro leve para celulares antigos", size: 12, color: SUBCOL)
        hs.translatesAutoresizingMaskIntoConstraints = false
        header.addSubview(hs)
        hs.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 16).isActive = true
        hs.topAnchor.constraint(equalTo: ht.bottomAnchor, constant: 2).isActive = true
        let host = NSView(frame: .zero)
        host.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(host)
        host.leadingAnchor.constraint(equalTo: root.leadingAnchor).isActive = true
        host.trailingAnchor.constraint(equalTo: root.trailingAnchor).isActive = true
        host.topAnchor.constraint(equalTo: header.bottomAnchor).isActive = true
        host.bottomAnchor.constraint(equalTo: root.bottomAnchor).isActive = true
        serverView = makeServerView()
        contactsView = makeContactsView()
        chatView = makeChatView()
        for v in [serverView, contactsView, chatView] {
            host.addSubview(v!)
            v!.translatesAutoresizingMaskIntoConstraints = false
            v!.leadingAnchor.constraint(equalTo: host.leadingAnchor).isActive = true
            v!.trailingAnchor.constraint(equalTo: host.trailingAnchor).isActive = true
            v!.topAnchor.constraint(equalTo: host.topAnchor).isActive = true
            v!.bottomAnchor.constraint(equalTo: host.bottomAnchor).isActive = true
        }
    }

    func screenView() -> NSView {
        let v = NSView(frame: .zero)
        v.wantsLayer = true
        v.layer?.backgroundColor = LYELLOW.cgColor
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }

    func makeServerView() -> NSView {
        let v = screenView()
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.spacing = 7
        stack.alignment = .leading
        stack.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(stack)
        stack.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 28).isActive = true
        stack.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -28).isActive = true
        stack.topAnchor.constraint(equalTo: v.topAnchor, constant: 20).isActive = true
        let logoText = NSTextField(labelWithString: "")
        let la = NSMutableAttributedString(string: "Old", attributes: [.foregroundColor: DGREEN, .font: NSFont.boldSystemFont(ofSize: 30)])
        la.append(NSAttributedString(string: ".", attributes: [.foregroundColor: GOLD, .font: NSFont.boldSystemFont(ofSize: 30)]))
        la.append(NSAttributedString(string: "Chat", attributes: [.foregroundColor: DGREEN, .font: NSFont.boldSystemFont(ofSize: 30)]))
        logoText.attributedStringValue = la
        logoText.alignment = .center
        let logoView: NSView
        if let path = Bundle.main.path(forResource: "logo", ofType: "png"), let img = NSImage(contentsOfFile: path) {
            let iv = NSImageView(image: img)
            iv.imageScaling = .scaleProportionallyUpOrDown
            iv.translatesAutoresizingMaskIntoConstraints = false
            iv.heightAnchor.constraint(equalToConstant: 110).isActive = true
            iv.setContentHuggingPriority(.defaultLow, for: .horizontal)
            logoView = iv
        } else {
            logoView = logoText
        }
        stack.addArrangedSubview(logoView)
        let noteLabel = label("Digite o servidor e seu email para ver quem esta online e conversar. Sem senha.", size: 13, color: .darkGray, align: .center)
        stack.addArrangedSubview(noteLabel)
        let sp = NSView(frame: .zero); sp.heightAnchor.constraint(equalToConstant: 6).isActive = true; stack.addArrangedSubview(sp)
        stack.addArrangedSubview(label("Servidor (IP/host):", size: 13))
        hostField = textField(ud.string(forKey: "host") ?? "127.0.0.1", "192.168.0.10 ou oldchat.com")
        stack.addArrangedSubview(hostField)
        stack.addArrangedSubview(label("Porta:", size: 13))
        portField = textField(ud.string(forKey: "port") ?? "8000", "8000")
        stack.addArrangedSubview(portField)
        stack.addArrangedSubview(label("Protocolo:", size: 13))
        protoSeg = NSSegmentedControl(labels: ["http", "https"], trackingMode: .selectOne, target: nil, action: nil)
        protoSeg.translatesAutoresizingMaskIntoConstraints = false
        protoSeg.selectedSegment = (ud.string(forKey: "proto") == "https") ? 1 : 0
        stack.addArrangedSubview(protoSeg)
        stack.addArrangedSubview(label("Seu email:", size: 13))
        emailField = textField(ud.string(forKey: "email") ?? "", "voce@email.com")
        stack.addArrangedSubview(emailField)
        entrarBtn = bigButton("Entrar", #selector(connectTapped))
        stack.addArrangedSubview(entrarBtn)
        serverStatus = label("", size: 13, color: ERRCOL)
        stack.addArrangedSubview(serverStatus)
        let wide: [NSView] = [logoView, noteLabel, hostField, portField, emailField, entrarBtn]
        for sub in wide { sub.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true }
        return v
    }

    func makeContactsView() -> NSView {
        let v = screenView()
        whoLabel = label("", size: 13, color: DGREEN)
        whoLabel.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(whoLabel)
        whoLabel.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 16).isActive = true
        whoLabel.topAnchor.constraint(equalTo: v.topAnchor, constant: 12).isActive = true
        contactsTitle = label("Pessoas Online", size: 16, bold: true, color: DGREEN)
        contactsTitle.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(contactsTitle)
        contactsTitle.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 16).isActive = true
        contactsTitle.topAnchor.constraint(equalTo: whoLabel.bottomAnchor, constant: 6).isActive = true
        let (sv, st) = scrollWithStack()
        contactsScroll = sv; contactsStack = st
        v.addSubview(sv)
        sv.leadingAnchor.constraint(equalTo: v.leadingAnchor).isActive = true
        sv.trailingAnchor.constraint(equalTo: v.trailingAnchor).isActive = true
        sv.topAnchor.constraint(equalTo: contactsTitle.bottomAnchor, constant: 8).isActive = true
        contactsStatus = label("", size: 12, color: ERRCOL)
        contactsStatus.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(contactsStatus)
        contactsStatus.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 16).isActive = true
        contactsStatus.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -16).isActive = true
        contactsStatus.topAnchor.constraint(equalTo: sv.bottomAnchor, constant: 4).isActive = true
        let row = NSStackView()
        row.orientation = .horizontal
        row.spacing = 8
        row.distribution = .fillEqually
        row.translatesAutoresizingMaskIntoConstraints = false
        row.addArrangedSubview(plainButton("Atualizar", #selector(refreshContacts)))
        row.addArrangedSubview(plainButton("Servidor", #selector(backToServer)))
        row.addArrangedSubview(plainButton("Sair", #selector(logoutTapped)))
        v.addSubview(row)
        row.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 16).isActive = true
        row.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -16).isActive = true
        row.topAnchor.constraint(equalTo: contactsStatus.bottomAnchor, constant: 6).isActive = true
        row.bottomAnchor.constraint(equalTo: v.bottomAnchor, constant: -12).isActive = true
        sv.bottomAnchor.constraint(equalTo: contactsStatus.topAnchor, constant: -4).isActive = true
        return v
    }

    func makeChatView() -> NSView {
        let v = screenView()
        let back = plainButton("<< Voltar", #selector(backToContacts))
        back.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(back)
        back.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 12).isActive = true
        back.topAnchor.constraint(equalTo: v.topAnchor, constant: 10).isActive = true
        chatTitle = label("Conversa", size: 16, bold: true, color: DGREEN)
        chatTitle.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(chatTitle)
        chatTitle.leadingAnchor.constraint(equalTo: back.trailingAnchor, constant: 10).isActive = true
        chatTitle.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -12).isActive = true
        chatTitle.centerYAnchor.constraint(equalTo: back.centerYAnchor).isActive = true
        chatStatus = label("", size: 12, color: ERRCOL)
        chatStatus.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(chatStatus)
        chatStatus.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 16).isActive = true
        chatStatus.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -16).isActive = true
        chatStatus.topAnchor.constraint(equalTo: back.bottomAnchor, constant: 4).isActive = true
        let (sv, st) = scrollWithStack()
        msgScroll = sv; msgStack = st
        v.addSubview(sv)
        sv.leadingAnchor.constraint(equalTo: v.leadingAnchor).isActive = true
        sv.trailingAnchor.constraint(equalTo: v.trailingAnchor).isActive = true
        sv.topAnchor.constraint(equalTo: chatStatus.bottomAnchor, constant: 4).isActive = true
        let row = NSStackView()
        row.orientation = .horizontal
        row.spacing = 8
        row.alignment = .centerY
        row.translatesAutoresizingMaskIntoConstraints = false
        msgField = textField("", "Escreva sua mensagem...")
        msgField.delegate = self
        msgField.action = #selector(sendTapped)
        msgField.target = self
        row.addArrangedSubview(msgField)
        let send = bigButton("Enviar", #selector(sendTapped))
        send.heightAnchor.constraint(equalToConstant: 30).isActive = true
        send.widthAnchor.constraint(equalToConstant: 84).isActive = true
        row.addArrangedSubview(send)
        v.addSubview(row)
        row.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 12).isActive = true
        row.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -12).isActive = true
        row.topAnchor.constraint(equalTo: sv.bottomAnchor, constant: 8).isActive = true
        row.bottomAnchor.constraint(equalTo: v.bottomAnchor, constant: -12).isActive = true
        return v
    }

    func showServer() { serverView.isHidden = false; contactsView.isHidden = true; chatView.isHidden = true }
    func showContacts() { serverView.isHidden = true; contactsView.isHidden = false; chatView.isHidden = true }
    func showChat() { serverView.isHidden = true; contactsView.isHidden = true; chatView.isHidden = false }

    func normalizedBase() -> String {
        var h = hostField.stringValue.trimmingCharacters(in: .whitespaces)
        if h.hasPrefix("http://") { h = String(h.dropFirst(7)) }
        else if h.hasPrefix("https://") { h = String(h.dropFirst(8)) }
        while h.hasSuffix("/") { h = String(h.dropLast()) }
        let p = portField.stringValue.trimmingCharacters(in: .whitespaces)
        let proto = protoSeg.selectedSegment == 1 ? "https" : "http"
        if !p.isEmpty && !h.contains(":") { h += ":" + p }
        return proto + "://" + h
    }
    func saveSettings() {
        ud.set(hostField.stringValue.trimmingCharacters(in: .whitespaces), forKey: "host")
        ud.set(portField.stringValue.trimmingCharacters(in: .whitespaces), forKey: "port")
        ud.set(protoSeg.selectedSegment == 1 ? "https" : "http", forKey: "proto")
        ud.set(email, forKey: "email")
    }
    func postJSON(_ path: String, _ body: [String: Any], timeout: TimeInterval = 15, completion: @escaping (Bool, String) -> Void) {
        guard let url = URL(string: base + path) else { completion(false, "Endereco invalido"); return }
        var req = URLRequest(url: url, timeoutInterval: timeout)
        req.httpMethod = "POST"
        req.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        req.setValue("OldChat-macOS/1.2", forHTTPHeaderField: "User-Agent")
        req.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        do { req.httpBody = try JSONSerialization.data(withJSONObject: body) }
        catch { completion(false, "Erro ao montar pedido"); return }
        URLSession.shared.dataTask(with: req) { data, resp, err in
            DispatchQueue.main.async {
                if let err = err { completion(false, "Sem conexao com o servidor (\(err.localizedDescription))"); return }
                let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
                let s = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
                if code >= 200 && code < 300 { completion(true, s) } else { completion(false, "HTTP \(code) \(s)") }
            }
        }.resume()
    }
    func getJSON(_ urlStr: String, timeout: TimeInterval = 15, completion: @escaping (Bool, String) -> Void) {
        guard let url = URL(string: urlStr) else { completion(false, "Endereco invalido"); return }
        var req = URLRequest(url: url, timeoutInterval: timeout)
        req.httpMethod = "GET"
        req.setValue("OldChat-macOS/1.2", forHTTPHeaderField: "User-Agent")
        req.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        URLSession.shared.dataTask(with: req) { data, resp, err in
            DispatchQueue.main.async {
                if let err = err { completion(false, "Sem conexao com o servidor (\(err.localizedDescription))"); return }
                let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
                let s = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
                if code >= 200 && code < 300 { completion(true, s) } else { completion(false, "HTTP \(code) \(s)") }
            }
        }.resume()
    }
    func parseOnline(_ s: String) -> [String] {
        guard let data = s.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data),
              let dict = obj as? [String: Any],
              let arr = dict["online"] as? [[String: Any]] else { return [] }
        return arr.compactMap { $0["email"] as? String }.filter { !$0.isEmpty }
    }
    func parseMessages(_ s: String) -> [(from: String, text: String, time: String)] {
        guard let data = s.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data),
              let dict = obj as? [String: Any],
              let arr = dict["messages"] as? [[String: Any]] else { return [] }
        return arr.map { (($0["from"] as? String) ?? "", ($0["text"] as? String) ?? "", ($0["time"] as? String) ?? "") }
    }
   func heartbeat() {
        postJSON("/api/heartbeat", ["email": email]) { _, _ in }
    }
    func startTickers() {
        hbTimer?.invalidate(); contactsTimer?.invalidate()
        heartbeat()
        hbTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in self?.heartbeat() }
        contactsTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            guard let s = self else { return }
            if !s.contactsView.isHidden { s.loadContacts() }
        }
    }
    func stopTickers() { hbTimer?.invalidate(); contactsTimer?.invalidate(); hbTimer = nil; contactsTimer = nil }

    @objc func connectTapped() {
        let h = hostField.stringValue.trimmingCharacters(in: .whitespaces)
        let e = emailField.stringValue.trimmingCharacters(in: .whitespaces).lowercased()
        guard !h.isEmpty else { serverStatus.stringValue = "Digite o IP/host do servidor"; return }
        guard !e.isEmpty else { serverStatus.stringValue = "Digite seu email"; return }
        email = e
        base = normalizedBase()
        saveSettings()
        serverStatus.stringValue = "Conectando em \(base) ..."
        entrarBtn.isEnabled = false
        postJSON("/api/login", ["email": email]) { ok, msg in
            self.entrarBtn.isEnabled = true
            if ok {
                self.serverStatus.stringValue = ""
                self.whoLabel.stringValue = "Voce: \(self.email)"
                self.showContacts()
                self.startTickers()
                self.loadContacts()
            } else {
                self.serverStatus.stringValue = msg
            }
        }
    }
    @objc func refreshContacts() { loadContacts() }
    func loadContacts() {
        getJSON(base + "/api/online", timeout: 10) { ok, s in
            if ok {
                self.contactsList = self.parseOnline(s).filter { $0.lowercased() != self.email }
                self.contactsTitle.stringValue = "Pessoas Online (\(self.contactsList.count))"
                self.contactsStatus.stringValue = ""
                self.renderContacts()
            } else if !self.contactsView.isHidden {
                self.contactsStatus.stringValue = s
            }
        }
    }
    func renderContacts() {
        clearStack(contactsStack)
        if contactsList.isEmpty {
            let el = label("Ninguem online ainda. Peca para a pessoa abrir o Old.Chat e entrar com o email dela.", size: 14, color: .black)
            el.widthAnchor.constraint(equalTo: contactsStack.widthAnchor).isActive = true
            contactsStack.addArrangedSubview(el)
            return
        }
        for (i, em) in contactsList.enumerated() {
            let b = NSButton(title: "", target: self, action: #selector(contactClicked(_:)))
            b.tag = i
            b.bezelColor = LYELLOW
            b.attributedTitle = NSAttributedString(string: "(online) " + em, attributes: [.foregroundColor: NSColor.black, .font: NSFont.systemFont(ofSize: 15)])
            b.cell?.alignment = .left
            b.translatesAutoresizingMaskIntoConstraints = false
            b.heightAnchor.constraint(equalToConstant: 36).isActive = true
            b.widthAnchor.constraint(equalTo: contactsStack.widthAnchor).isActive = true
            contactsStack.addArrangedSubview(b)
        }
    }
    @objc func contactClicked(_ sender: NSButton) {
        guard sender.tag >= 0 && sender.tag < contactsList.count else { return }
        openChat(contactsList[sender.tag])
    }
    @objc func backToServer() {
        chatSession += 1
        stopTickers()
        showServer()
    }
    @objc func logoutTapped() {
        chatSession += 1
        stopTickers()
        email = ""
        showServer()
        serverStatus.stringValue = ""
    }
    @objc func backToContacts() {
        chatSession += 1
        showContacts()
        loadContacts()
    }
    func openChat(_ o: String) {
        other = o
        chatSession += 1
        let sess = chatSession
        chatTitle.stringValue = "Conversa com \(o)"
        chatStatus.stringValue = ""
        messages = []
        lastSig = ""
        renderMessages()
        showChat()
        pollChat(session: sess)
    }
    func pollChat(session: Int) {
        guard session == chatSession, !chatView.isHidden else { return }
        var comps = URLComponents(string: base + "/api/messages")
        comps?.queryItems = [
            URLQueryItem(name: "me", value: email),
            URLQueryItem(name: "with", value: other),
            URLQueryItem(name: "wait", value: "1")
        ]
        guard let urlStr = comps?.url?.absoluteString else { return }
        getJSON(urlStr, timeout: 25) { ok, s in
            guard session == self.chatSession, !self.chatView.isHidden else { return }
            if ok {
                self.messages = self.parseMessages(s)
                self.renderMessages()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.pollChat(session: session) }
            } else {
                self.chatStatus.stringValue = s
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { self.pollChat(session: session) }
            }
        }
    }
    func renderMessages() {
        var sig = "\(messages.count)"
        if let last = messages.last { sig += ":" + last.from + last.text + last.time }
        guard sig != lastSig else { return }
        lastSig = sig
        clearStack(msgStack)
        if messages.isEmpty {
            let el = label("Nenhuma mensagem ainda. Envie a primeira!", size: 14, color: .darkGray, align: .center)
            el.widthAnchor.constraint(equalTo: msgStack.widthAnchor).isActive = true
            msgStack.addArrangedSubview(el)
        } else {
            for m in messages {
                let me = m.from.lowercased() == email.lowercased()
                let cont = NSView(frame: .zero)
                cont.translatesAutoresizingMaskIntoConstraints = false
                let b = NSTextField(wrappingLabelWithString: "")
                b.translatesAutoresizingMaskIntoConstraints = false
                b.maximumNumberOfLines = 0
                b.lineBreakMode = .byWordWrapping
                b.preferredMaxLayoutWidth = 260
                b.drawsBackground = true
                b.backgroundColor = me ? GREEN : .white
                b.wantsLayer = true
                b.layer?.cornerRadius = 8
                b.layer?.borderWidth = 1
                b.layer?.borderColor = (me ? DGREEN : BORDERC).cgColor
                let a = NSMutableAttributedString()
                a.append(NSAttributedString(string: me ? "Voce" : m.from, attributes: [.font: NSFont.boldSystemFont(ofSize: 13), .foregroundColor: me ? NSColor.white : DGREEN]))
                a.append(NSAttributedString(string: "\n" + m.text, attributes: [.font: NSFont.systemFont(ofSize: 15), .foregroundColor: me ? NSColor.white : NSColor.black]))
                if !m.time.isEmpty {
                    a.append(NSAttributedString(string: "\n" + m.time, attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: me ? SUBCOL : NSColor.darkGray]))
                }
                b.attributedStringValue = a
                cont.addSubview(b)
                b.topAnchor.constraint(equalTo: cont.topAnchor, constant: 8).isActive = true
                b.bottomAnchor.constraint(equalTo: cont.bottomAnchor, constant: -8).isActive = true
                b.widthAnchor.constraint(lessThanOrEqualTo: cont.widthAnchor, multiplier: 0.82).isActive = true
                if me {
                    b.trailingAnchor.constraint(equalTo: cont.trailingAnchor, constant: -8).isActive = true
                    b.leadingAnchor.constraint(greaterThanOrEqualTo: cont.leadingAnchor, constant: 60).isActive = true
                } else {
                    b.leadingAnchor.constraint(equalTo: cont.leadingAnchor, constant: 8).isActive = true
                    b.trailingAnchor.constraint(lessThanOrEqualTo: cont.trailingAnchor, constant: -60).isActive = true
                }
                cont.widthAnchor.constraint(equalTo: msgStack.widthAnchor).isActive = true
                msgStack.addArrangedSubview(cont)
            }
        }
        DispatchQueue.main.async {
            guard let doc = self.msgScroll.documentView else { return }
            let y = max(0, doc.bounds.height - self.msgScroll.contentView.bounds.height)
            self.msgScroll.contentView.scroll(to: NSPoint(x: 0, y: y))
            self.msgScroll.reflectScrolledClipView(self.msgScroll.contentView)
        }
    }
    @objc func sendTapped() {
        let t = msgField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, !other.isEmpty else { return }
        postJSON("/api/message", ["from": email, "to": other, "text": t]) { ok, msg in
            if ok { self.msgField.stringValue = ""; self.chatStatus.stringValue = "" }
            else { self.chatStatus.stringValue = msg }
        }
    }
    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.insertNewline) { sendTapped(); return true }
        return false
    }
}

let delegate = AppDelegate()
let app = NSApplication.shared
app.delegate = delegate
app.run()
