import Foundation
import Network
import UniformTypeIdentifiers

/// Tiny localhost-only static file server used for offline WebView content.
/// It serves files from Application Support/OfflineWebContent so WKWebView can
/// load cached HTML/SCORM assets through http://127.0.0.1 instead of file://.
///
/// Important for SCORM video: WKWebView/AVFoundation commonly requests MP4/MOV
/// files with HTTP byte ranges. Returning only a full 200 response can make the
/// SCORM page open but leave the video area blank. This server supports HEAD and
/// Range and returns 206 Partial Content for media requests.
final class OfflineHTMLServer {
    static let shared = OfflineHTMLServer()

    private let queue = DispatchQueue(label: "com.gov.moodleapp.offline.html.server")
    private var listener: NWListener?
    private(set) var port: UInt16 = 0

    let rootDirectory: URL

    private init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        rootDirectory = base.appendingPathComponent("OfflineWebContent", isDirectory: true)
        try? FileManager.default.createDirectory(at: rootDirectory, withIntermediateDirectories: true)
    }

    @discardableResult
    func startIfNeeded() -> UInt16? {
        if listener != nil, port > 0 { return port }
        do {
            let params = NWParameters.tcp
            params.allowLocalEndpointReuse = true
            let fixedPort = NWEndpoint.Port(rawValue: 12765)!
            let listener = try NWListener(using: params, on: fixedPort)
            listener.newConnectionHandler = { [weak self] connection in
                self?.handle(connection)
            }
            listener.stateUpdateHandler = { [weak self] state in
                if case .ready = state { self?.port = 12765 }
            }
            self.listener = listener
            self.port = 12765
            listener.start(queue: queue)
            return 12765
        } catch {
            return nil
        }
    }

    func localURL(for fileURL: URL) -> URL? {
        _ = startIfNeeded()
        guard port > 0 else { return nil }
        let rootPath = rootDirectory.standardizedFileURL.path
        let filePath = fileURL.standardizedFileURL.path
        guard filePath.hasPrefix(rootPath) else { return nil }
        var relative = String(filePath.dropFirst(rootPath.count))
        if relative.hasPrefix("/") { relative.removeFirst() }
        return URL(string: "http://127.0.0.1:\(port)/\(relative.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? relative)")
    }

    private func handle(_ connection: NWConnection) {
        connection.start(queue: queue)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self] data, _, _, _ in
            guard let self else { connection.cancel(); return }
            guard let data, let request = String(data: data, encoding: .utf8) else {
                self.send(status: 400, body: Data("Bad Request".utf8), connection: connection)
                return
            }

            let lines = request.components(separatedBy: "\r\n")
            let firstLine = lines.first ?? ""
            let parts = firstLine.split(separator: " ")
            guard parts.count >= 2 else {
                self.send(status: 400, body: Data("Bad Request".utf8), connection: connection)
                return
            }

            let method = String(parts[0]).uppercased()
            guard method == "GET" || method == "HEAD" else {
                self.send(status: 405, body: Data("Method Not Allowed".utf8), connection: connection)
                return
            }

            let rawPath = String(parts[1]).components(separatedBy: "?").first ?? "/"
            let decoded = rawPath.removingPercentEncoding ?? rawPath
            var safePath = decoded.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            if safePath.isEmpty { safePath = "index.html" }
            guard !safePath.contains("..") else {
                self.send(status: 403, body: Data("Forbidden".utf8), connection: connection)
                return
            }

            var fileURL = self.rootDirectory.appendingPathComponent(safePath)
            var isDirectory: ObjCBool = false
            if FileManager.default.fileExists(atPath: fileURL.path, isDirectory: &isDirectory), isDirectory.boolValue {
                fileURL.appendPathComponent("index.html")
            }

            guard FileManager.default.fileExists(atPath: fileURL.path),
                  let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
                  let fileSizeNumber = attrs[.size] as? NSNumber else {
                self.send(status: 404, body: Data("Not Found".utf8), connection: connection)
                return
            }

            let fileSize = fileSizeNumber.int64Value
            let rangeHeader = lines.first(where: { $0.lowercased().hasPrefix("range:") })
            let contentType = self.mimeType(for: fileURL)

            if let range = self.parseRange(rangeHeader, fileSize: fileSize) {
                let length = max(0, range.end - range.start + 1)
                let body = method == "HEAD" ? Data() : self.readFileSlice(fileURL, start: range.start, length: length)
                self.sendPartial(body: body,
                                 fileSize: fileSize,
                                 start: range.start,
                                 end: range.end,
                                 contentType: contentType,
                                 isHead: method == "HEAD",
                                 connection: connection)
            } else {
                let body = method == "HEAD" ? Data() : ((try? Data(contentsOf: fileURL)) ?? Data())
                self.send(status: 200,
                          body: body,
                          contentType: contentType,
                          extraHeaders: ["Accept-Ranges: bytes"],
                          contentLengthOverride: fileSize,
                          isHead: method == "HEAD",
                          connection: connection)
            }
        }
    }

    private func parseRange(_ header: String?, fileSize: Int64) -> (start: Int64, end: Int64)? {
        guard let header else { return nil }
        let lower = header.lowercased()
        guard let rangeValue = lower.components(separatedBy: "range:").last?.trimmingCharacters(in: .whitespaces),
              rangeValue.hasPrefix("bytes=") else { return nil }
        let spec = String(rangeValue.dropFirst("bytes=".count))
        let pieces = spec.split(separator: "-", omittingEmptySubsequences: false)
        guard pieces.count == 2 else { return nil }

        if pieces[0].isEmpty, let suffixLength = Int64(pieces[1]), suffixLength > 0 {
            let start = max(0, fileSize - suffixLength)
            return (start, fileSize - 1)
        }

        guard let start = Int64(pieces[0]), start >= 0, start < fileSize else { return nil }
        let end: Int64
        if pieces[1].isEmpty {
            end = fileSize - 1
        } else if let requestedEnd = Int64(pieces[1]) {
            end = min(requestedEnd, fileSize - 1)
        } else {
            return nil
        }
        guard end >= start else { return nil }
        return (start, end)
    }

    private func readFileSlice(_ url: URL, start: Int64, length: Int64) -> Data {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return Data() }
        defer { try? handle.close() }
        do {
            try handle.seek(toOffset: UInt64(start))
            return handle.readData(ofLength: Int(length))
        } catch {
            return Data()
        }
    }

    private func sendPartial(body: Data, fileSize: Int64, start: Int64, end: Int64, contentType: String, isHead: Bool, connection: NWConnection) {
        let length = end - start + 1
        let headers = [
            "Content-Range: bytes \(start)-\(end)/\(fileSize)",
            "Accept-Ranges: bytes"
        ]
        send(status: 206,
             body: body,
             contentType: contentType,
             extraHeaders: headers,
             contentLengthOverride: length,
             isHead: isHead,
             connection: connection)
    }

    private func send(status: Int,
                      body: Data,
                      contentType: String = "text/plain; charset=utf-8",
                      extraHeaders: [String] = [],
                      contentLengthOverride: Int64? = nil,
                      isHead: Bool = false,
                      connection: NWConnection) {
        let text: String
        switch status {
        case 200: text = "OK"
        case 206: text = "Partial Content"
        case 400: text = "Bad Request"
        case 403: text = "Forbidden"
        case 404: text = "Not Found"
        case 405: text = "Method Not Allowed"
        default: text = "OK"
        }
        let length = contentLengthOverride ?? Int64(body.count)
        var headerLines = [
            "HTTP/1.1 \(status) \(text)",
            "Content-Length: \(length)",
            "Content-Type: \(contentType)",
            "Cache-Control: no-store",
            "Connection: close"
        ]
        headerLines.append(contentsOf: extraHeaders)
        let header = headerLines.joined(separator: "\r\n") + "\r\n\r\n"
        var response = Data(header.utf8)
        if !isHead { response.append(body) }
        connection.send(content: response, completion: .contentProcessed { _ in connection.cancel() })
    }

    private func mimeType(for url: URL) -> String {
        let ext = url.pathExtension.lowercased()
        if let type = UTType(filenameExtension: ext), let mime = type.preferredMIMEType { return mime }
        switch ext {
        case "js": return "application/javascript"
        case "css": return "text/css"
        case "html", "htm": return "text/html; charset=utf-8"
        case "json": return "application/json"
        case "svg": return "image/svg+xml"
        case "mp4", "m4v": return "video/mp4"
        case "mov": return "video/quicktime"
        case "webm": return "video/webm"
        case "mp3": return "audio/mpeg"
        case "m4a": return "audio/mp4"
        case "wav": return "audio/wav"
        default: return "application/octet-stream"
        }
    }
}
