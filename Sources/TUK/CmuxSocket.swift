import Darwin
import Foundation

enum CmuxSocketError: Error, CustomStringConvertible {
    case socketCreateFailed(String)
    case connectFailed(String)
    case writeFailed(String)
    case pathTooLong
    case jsonEncodeFailed
    case jsonDecodeFailed(String)
    case notOk(String)

    var description: String {
        switch self {
        case .socketCreateFailed(let s): return "socket(): \(s)"
        case .connectFailed(let s): return "connect(): \(s)"
        case .writeFailed(let s): return "write(): \(s)"
        case .pathTooLong: return "socket path too long"
        case .jsonEncodeFailed: return "JSON encode failed"
        case .jsonDecodeFailed(let s): return "JSON decode: \(s)"
        case .notOk(let s): return "cmux: \(s)"
        }
    }
}

struct CmuxSocketClient {
    let path: String

    init() {
        if let override = ProcessInfo.processInfo.environment["CMUX_SOCKET_PATH"], !override.isEmpty {
            self.path = override
        } else {
            self.path = NSHomeDirectory() + "/Library/Application Support/cmux/cmux.sock"
        }
    }

    func request(_ payload: [String: Any]) -> Result<[String: Any], CmuxSocketError> {
        guard let jsonData = try? JSONSerialization.data(withJSONObject: payload) else {
            return .failure(.jsonEncodeFailed)
        }
        var bytes = jsonData
        bytes.append(0x0A)

        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else {
            return .failure(.socketCreateFailed(String(cString: strerror(errno))))
        }
        defer { close(fd) }

        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        let pathBytes = Array(path.utf8)
        let maxLen = MemoryLayout.size(ofValue: addr.sun_path) - 1
        guard pathBytes.count <= maxLen else { return .failure(.pathTooLong) }
        withUnsafeMutableBytes(of: &addr.sun_path) { dst in
            pathBytes.withUnsafeBufferPointer { src in
                memcpy(dst.baseAddress!, src.baseAddress!, src.count)
            }
        }

        let connResult = withUnsafePointer(to: &addr) { ptr -> Int32 in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sa in
                connect(fd, sa, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        guard connResult == 0 else {
            return .failure(.connectFailed(String(cString: strerror(errno))))
        }

        var written = 0
        while written < bytes.count {
            let n = bytes.withUnsafeBytes { buf -> Int in
                Darwin.write(fd, buf.baseAddress!.advanced(by: written), bytes.count - written)
            }
            if n <= 0 {
                return .failure(.writeFailed(String(cString: strerror(errno))))
            }
            written += n
        }

        var allData = Data()
        var buf = [UInt8](repeating: 0, count: 4096)
        while true {
            let n = Darwin.read(fd, &buf, buf.count)
            if n <= 0 { break }
            allData.append(contentsOf: buf[0..<n])
            if allData.last == 0x0A { break }
        }

        guard let response = try? JSONSerialization.jsonObject(with: allData) as? [String: Any] else {
            let s = String(data: allData, encoding: .utf8) ?? ""
            return .failure(.jsonDecodeFailed(s))
        }

        if let ok = response["ok"] as? Bool, !ok {
            let err = (response["error"] as? String) ?? "Unknown error"
            return .failure(.notOk(err))
        }

        return .success(response)
    }
}
