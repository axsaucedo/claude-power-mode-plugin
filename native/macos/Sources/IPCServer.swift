import Foundation

/// Represents an event received from Claude Code hooks via Unix socket.
struct IPCEvent {
    enum EventType: String {
        case edit, write, bash, prompt, stop, toggle, preset, unknown
    }

    let type: EventType
    let tool: String
    let filePath: String
    let preset: String?
    let timestamp: TimeInterval

    static func parse(_ json: String) -> IPCEvent {
        guard let data = json.data(using: .utf8),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return IPCEvent(type: .unknown, tool: "", filePath: "", preset: nil, timestamp: 0)
        }

        let eventStr = (dict["event"] as? String) ?? "unknown"
        let tool = (dict["tool"] as? String) ?? ""
        let filePath = (dict["file_path"] as? String) ?? ""
        let preset = dict["preset"] as? String
        let timestamp = (dict["timestamp"] as? TimeInterval) ?? 0

        let eventType: EventType
        switch eventStr.lowercased() {
        case "edit": eventType = .edit
        case "write": eventType = .write
        case "bash": eventType = .bash
        case "prompt": eventType = .prompt
        case "stop": eventType = .stop
        case "toggle": eventType = .toggle
        case "preset": eventType = .preset
        default: eventType = .unknown
        }

        return IPCEvent(type: eventType, tool: tool, filePath: filePath, preset: preset, timestamp: timestamp)
    }
}

/// Unix domain socket server for receiving events from Claude Code hooks.
class IPCServer {
    private let socketPath: String
    private let handler: (IPCEvent) -> Void
    private var serverSocket: Int32 = -1
    private var isRunning = false
    private let queue = DispatchQueue(label: "power-mode.ipc", qos: .userInteractive)

    init(socketPath: String, handler: @escaping (IPCEvent) -> Void) {
        self.socketPath = socketPath
        self.handler = handler
    }

    func start() {
        // Remove existing socket file
        unlink(socketPath)

        serverSocket = socket(AF_UNIX, SOCK_STREAM, 0)
        guard serverSocket >= 0 else {
            NSLog("Failed to create socket: \(String(cString: strerror(errno)))")
            return
        }

        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        socketPath.withCString { ptr in
            withUnsafeMutablePointer(to: &addr.sun_path) { sunPath in
                let pathBuf = UnsafeMutableRawPointer(sunPath).bindMemory(to: CChar.self, capacity: 104)
                strncpy(pathBuf, ptr, 103)
            }
        }

        let bindResult = withUnsafePointer(to: &addr) { ptr in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockPtr in
                bind(serverSocket, sockPtr, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }

        guard bindResult == 0 else {
            NSLog("Failed to bind socket: \(String(cString: strerror(errno)))")
            return
        }

        guard listen(serverSocket, 5) == 0 else {
            NSLog("Failed to listen: \(String(cString: strerror(errno)))")
            return
        }

        isRunning = true
        NSLog("IPC server listening on \(socketPath)")

        queue.async { [weak self] in
            self?.acceptLoop()
        }
    }

    func stop() {
        isRunning = false
        if serverSocket >= 0 {
            close(serverSocket)
            serverSocket = -1
        }
        unlink(socketPath)
    }

    private func acceptLoop() {
        while isRunning {
            var clientAddr = sockaddr_un()
            var addrLen = socklen_t(MemoryLayout<sockaddr_un>.size)

            let clientSocket = withUnsafeMutablePointer(to: &clientAddr) { ptr in
                ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockPtr in
                    accept(serverSocket, sockPtr, &addrLen)
                }
            }

            guard clientSocket >= 0 else {
                if isRunning {
                    NSLog("Accept failed: \(String(cString: strerror(errno)))")
                }
                continue
            }

            // Read data from client
            var buffer = [UInt8](repeating: 0, count: 4096)
            let bytesRead = read(clientSocket, &buffer, buffer.count)
            close(clientSocket)

            if bytesRead > 0 {
                let data = String(bytes: buffer[0..<bytesRead], encoding: .utf8) ?? ""
                // Handle each line as a separate JSON event
                for line in data.split(separator: "\n") {
                    let event = IPCEvent.parse(String(line))
                    handler(event)
                }
            }
        }
    }

    deinit {
        stop()
    }
}
