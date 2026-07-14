import Foundation

// MARK: - Generic DTOs for govlms_mobile endpoints that return heterogeneous payloads

enum MobileJSONValue: Decodable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case object([String: MobileJSONValue])
    case array([MobileJSONValue])
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([String: MobileJSONValue].self) {
            self = .object(value)
        } else if let value = try? container.decode([MobileJSONValue].self) {
            self = .array(value)
        } else {
            self = .null
        }
    }
}

struct MobileRawResponseDTO: Decodable {
    let payload: MobileJSONValue

    init(from decoder: Decoder) throws {
        payload = try MobileJSONValue(from: decoder)
    }
}

// MARK: - MobileRawResponseDTO helpers for Quiz / Feedback

extension MobileJSONValue {
    var objectValue: [String: MobileJSONValue]? { if case .object(let value) = self { return value }; return nil }
    var arrayValue: [MobileJSONValue]? { if case .array(let value) = self { return value }; return nil }
    var stringValue: String? {
        switch self {
        case .string(let value): return value
        case .number(let value): return value.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(value)) : String(value)
        case .bool(let value): return value ? "true" : "false"
        default: return nil
        }
    }
    var intValue: Int? {
        switch self {
        case .number(let value): return Int(value)
        case .string(let value): return Int(value)
        default: return nil
        }
    }
    var doubleValue: Double? {
        switch self {
        case .number(let value): return value
        case .string(let value): return Double(value)
        default: return nil
        }
    }
    var boolValue: Bool? {
        switch self {
        case .bool(let value): return value
        case .number(let value): return value != 0
        case .string(let value): return ["1", "true", "yes"].contains(value.lowercased())
        default: return nil
        }
    }
}

extension String {
    var mobileStrippedHTML: String {
        var text = self
        text = text.replacingOccurrences(of: #"<script[\s\S]*?</script>"#, with: " ", options: [.regularExpression, .caseInsensitive])
        text = text.replacingOccurrences(of: #"<style[\s\S]*?</style>"#, with: " ", options: [.regularExpression, .caseInsensitive])
        text = text.replacingOccurrences(of: #"Tiny\.configureDefaultEditor[\s\S]*"#, with: " ", options: [.regularExpression, .caseInsensitive])
        text = text.replacingOccurrences(of: #"M\.str\s*=\s*\{[\s\S]*"#, with: " ", options: [.regularExpression, .caseInsensitive])
        text = text.replacingOccurrences(of: #"var require\s*=\s*\{[\s\S]*"#, with: " ", options: [.regularExpression, .caseInsensitive])
        text = text.replacingOccurrences(of: #"<br\s*/?>"#, with: "\n", options: .regularExpression)
        text = text.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        text = text.replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
        return text.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var quizQuestionText: String {
        if let qtextRaw = firstRawMatch(#"<div[^>]+class="[^"]*qtext[^"]*"[^>]*>([\s\S]*?)(?=<fieldset|<div[^>]+class="[^"]*ablock|<div[^>]+class="[^"]*answer|<textarea|<select|<script)"#) {
            let cleaned = qtextRaw.mobileStrippedHTML
            if !cleaned.isEmpty { return cleaned }
        }
        if let qtextRaw = firstRawMatch(#"<div[^>]+class="[^"]*qtext[^"]*"[^>]*>([\s\S]*?)</div>"#) {
            let cleaned = qtextRaw.mobileStrippedHTML
            if !cleaned.isEmpty { return cleaned }
        }
        var cleaned = self
        cleaned = cleaned.replacingOccurrences(of: #"<div[^>]+class="[^"]*info[^"]*"[\s\S]*?</div>\s*</div>"#, with: " ", options: [.regularExpression, .caseInsensitive])
        cleaned = cleaned.replacingOccurrences(of: #"<fieldset[\s\S]*?</fieldset>"#, with: " ", options: [.regularExpression, .caseInsensitive])
        cleaned = cleaned.replacingOccurrences(of: #"<textarea[\s\S]*?</textarea>"#, with: " ", options: [.regularExpression, .caseInsensitive])
        cleaned = cleaned.replacingOccurrences(of: #"<select[\s\S]*?</select>"#, with: " ", options: [.regularExpression, .caseInsensitive])
        return cleaned.mobileStrippedHTML
    }

    func firstMatch(_ pattern: String, group: Int = 1) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else { return nil }
        let nsRange = NSRange(startIndex..<endIndex, in: self)
        guard let match = regex.firstMatch(in: self, options: [], range: nsRange), match.numberOfRanges > group,
              let range = Range(match.range(at: group), in: self) else { return nil }
        return String(self[range]).mobileStrippedHTML
    }

    func firstRawMatch(_ pattern: String, group: Int = 1) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else { return nil }
        let nsRange = NSRange(startIndex..<endIndex, in: self)
        guard let match = regex.firstMatch(in: self, options: [], range: nsRange), match.numberOfRanges > group,
              let range = Range(match.range(at: group), in: self) else { return nil }
        return String(self[range])
    }

    func rawMatches(_ pattern: String) -> [[String]] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else { return [] }
        let nsRange = NSRange(startIndex..<endIndex, in: self)
        return regex.matches(in: self, options: [], range: nsRange).map { match in
            (0..<match.numberOfRanges).compactMap { idx in
                guard let range = Range(match.range(at: idx), in: self) else { return nil }
                return String(self[range])
            }
        }
    }

    func quizChoiceOptions() -> [QuizAnswerOption] {
        let inputPattern = "<input[^>]+type=\"(radio|checkbox)\"[^>]*>"
        return rawMatches(inputPattern).compactMap { groups -> QuizAnswerOption? in
            guard let input = groups.first else { return nil }
            guard input.range(of: "flagged", options: .caseInsensitive) == nil else { return nil }
            guard let name = input.firstRawMatch("name=\"([^\"]+)\""), let value = input.firstRawMatch("value=\"([^\"]*)\"") else { return nil }
            if value == "-1" { return nil }
            let inputId = input.firstRawMatch("id=\"([^\"]+)\"") ?? "\(name)_\(value)"
            let ariaId = input.firstRawMatch("aria-labelledby=\"([^\"]+)\"")
            var label = ""
            if let ariaId {
                label = firstMatch("id=\"" + NSRegularExpression.escapedPattern(for: ariaId) + "\"[^>]*>(.*?)</div>\\s*</div>") ?? ""
            }
            if label.isEmpty {
                label = firstMatch("<label[^>]+for=\"" + NSRegularExpression.escapedPattern(for: inputId) + "\"[^>]*>(.*?)</label>") ?? ""
            }
            if label.isEmpty { label = value }
            return QuizAnswerOption(id: inputId, name: name, label: label, value: value)
        }
    }

    func quizTextInputs() -> [QuizTextInput] {
        var fields: [QuizTextInput] = []
        for groups in rawMatches("<textarea[^>]+name=\"([^\"]+)\"[^>]*>(.*?)</textarea>") {
            guard groups.count >= 2 else { continue }
            let name = groups[1]
            if name.lowercased().contains("sequencecheck") { continue }
            fields.append(QuizTextInput(id: name, name: name, placeholder: String(localized: "Write your answer"), isLongText: true))
        }
        for groups in rawMatches("<input[^>]+type=\"(?:text|number)\"[^>]+name=\"([^\"]+)\"[^>]*>") {
            guard groups.count >= 2 else { continue }
            let input = groups[0]
            let name = groups[1]
            if name.lowercased().contains("sequencecheck") { continue }
            let placeholder = input.firstRawMatch("placeholder=\"([^\"]*)\"") ?? String(localized: "Write your answer")
            fields.append(QuizTextInput(id: name, name: name, placeholder: placeholder.mobileStrippedHTML, isLongText: false))
        }
        return fields
    }

    func quizMatchInputs() -> [QuizMatchInput] {
        rawMatches("<select[^>]+name=\"([^\"]+)\"[^>]*>(.*?)</select>").compactMap { groups -> QuizMatchInput? in
            guard groups.count >= 3 else { return nil }
            let name = groups[1]
            let selectHtml = groups[2]
            let options = selectHtml.rawMatches("<option[^>]+value=\"([^\"]*)\"[^>]*>(.*?)</option>").compactMap { opt -> QuizAnswerOption? in
                guard opt.count >= 3 else { return nil }
                let value = opt[1]
                let label = opt[2].mobileStrippedHTML
                guard !value.isEmpty, !label.isEmpty else { return nil }
                return QuizAnswerOption(id: "\(name)_\(value)", name: name, label: label, value: value)
            }
            guard !options.isEmpty else { return nil }
            let prompt = firstMatch("<label[^>]+for=\"" + NSRegularExpression.escapedPattern(for: name) + "\"[^>]*>(.*?)</label>") ?? String(localized: "Match the correct answer")
            return QuizMatchInput(id: name, name: name, prompt: prompt, options: options)
        }
    }
}

extension MobileRawResponseDTO {
    private var rootObject: [String: MobileJSONValue] { payload.objectValue ?? [:] }

    private func decodedResultObject() -> [String: MobileJSONValue] {
        guard let resultString = rootObject["result"]?.stringValue,
              let data = resultString.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(MobileJSONValue.self, from: data),
              let object = decoded.objectValue else { return [:] }
        return object
    }


    func toCertificateViewResult(fallbackCmid: Int, fallbackDownloadURL: String?) -> CertificateViewResult {
        let object = rootObject
        let resultObject = decodedResultObject()
        let source = resultObject.isEmpty ? object : resultObject
        let success = source["success"]?.boolValue ?? object["success"]?.boolValue ?? true
        let cmid = source["cmid"]?.intValue ?? source["certificate_cmid"]?.intValue ?? fallbackCmid
        let customCertId = source["customcertid"]?.intValue ?? source["custom_cert_id"]?.intValue ?? source["id"]?.intValue ?? 0
        let name = source["name"]?.stringValue ?? source["certificate_name"]?.stringValue ?? source["title"]?.stringValue ?? "Certificate"
        let url = source["download_url"]?.stringValue
            ?? source["downloadUrl"]?.stringValue
            ?? source["view_url"]?.stringValue
            ?? source["viewUrl"]?.stringValue
            ?? source["url"]?.stringValue
            ?? fallbackDownloadURL
            ?? ""
        let message = source["message"]?.stringValue ?? source["download_url_note"]?.stringValue ?? (url.isEmpty ? "Certificate is not available." : "")
        return CertificateViewResult(success: success && !url.isEmpty, cmid: cmid, customCertId: customCertId, name: name, downloadUrl: url, message: message)
    }

    func toQuizDetails(fallbackQuizId: Int) -> QuizDetails {
        let object = rootObject
        let attempts = (object["attempts"]?.arrayValue ?? []).compactMap { value -> QuizAttemptSummary? in
            guard let item = value.objectValue else { return nil }
            return QuizAttemptSummary(
                attemptId: item["attemptid"]?.intValue ?? item["id"]?.intValue ?? 0,
                state: item["state"]?.stringValue ?? "",
                timeStart: item["timestart"]?.intValue,
                timeFinish: item["timefinish"]?.intValue,
                sumGrades: item["sumgrades"]?.doubleValue
            )
        }
        return QuizDetails(
            quizId: object["quizid"]?.intValue ?? fallbackQuizId,
            cmid: object["cmid"]?.intValue,
            courseId: object["courseid"]?.intValue,
            courseName: object["course_name"]?.stringValue ?? object["coursename"]?.stringValue ?? "Course",
            title: object["quiz_title"]?.stringValue ?? object["name"]?.stringValue ?? "Quiz",
            intro: object["intro"]?.stringValue ?? "",
            grade: object["grade"]?.doubleValue,
            attemptsAllowed: object["attempts_allowed"]?.intValue,
            canAttempt: object["can_attempt"]?.boolValue ?? false,
            bestGrade: object["best_grade"]?.doubleValue,
            attempts: attempts
        )
    }

    func toQuizAttemptPage() -> QuizAttemptPage {
        let wrapper = rootObject
        let result = decodedResultObject()
        let attempt = result["attempt"]?.objectValue ?? [:]
        let questions = (result["questions"]?.arrayValue ?? []).compactMap { value -> QuizQuestion? in
            guard let item = value.objectValue else { return nil }
            let html = item["html"]?.stringValue ?? ""
            let sequenceName = html.firstRawMatch("name=\"([^\"]*:sequencecheck)\"")
            let sequenceValue = html.firstRawMatch("name=\"[^\"]*:sequencecheck\"\\s+value=\"([^\"]+)\"")
            let options = html.quizChoiceOptions()
            let textInputs = html.quizTextInputs()
            let matchInputs = html.quizMatchInputs()
            let questionType = item["type"]?.stringValue?.lowercased() ?? ""
            let hasAnswerCheckbox = html.rawMatches("<input[^>]+type=\"checkbox\"[^>]*>").contains { groups in
                guard let input = groups.first else { return false }
                return input.range(of: "flagged", options: .caseInsensitive) == nil
            }
            let allowsMultiple = hasAnswerCheckbox && questionType != "truefalse"
            let answerName = options.first?.name ?? textInputs.first?.name ?? matchInputs.first?.name ?? html.firstRawMatch("name=\"([^\"]*_answer)\"")
            let qtext = html.quizQuestionText
            return QuizQuestion(
                slot: item["slot"]?.intValue ?? 0,
                number: item["number"]?.stringValue ?? item["questionnumber"]?.stringValue ?? "",
                type: item["type"]?.stringValue ?? "",
                status: item["status"]?.stringValue ?? "",
                maxMark: item["maxmark"]?.doubleValue,
                html: html,
                text: qtext,
                answerName: answerName,
                sequenceCheckName: sequenceName,
                sequenceCheckValue: sequenceValue,
                options: options,
                textInputs: textInputs,
                matchInputs: matchInputs,
                allowsMultipleAnswers: allowsMultiple
            )
        }
        return QuizAttemptPage(
            success: wrapper["success"]?.boolValue ?? true,
            action: wrapper["action"]?.stringValue ?? "page",
            attemptId: wrapper["attemptid"]?.intValue ?? attempt["id"]?.intValue ?? 0,
            page: wrapper["page"]?.intValue ?? attempt["currentpage"]?.intValue ?? 0,
            nextPage: result["nextpage"]?.intValue,
            state: attempt["state"]?.stringValue,
            questions: questions
        )
    }

    func toFeedbackDetails(fallbackFeedbackId: Int) -> FeedbackDetails {
        let object = rootObject
        let items = parseFeedbackItems(from: object["items"]?.arrayValue ?? [])
        return FeedbackDetails(
            feedbackId: object["feedbackid"]?.intValue ?? object["id"]?.intValue ?? fallbackFeedbackId,
            cmid: object["cmid"]?.intValue,
            courseId: object["courseid"]?.intValue,
            courseName: object["course_name"]?.stringValue ?? object["coursename"]?.stringValue ?? "Course",
            title: object["feedback_title"]?.stringValue ?? object["name"]?.stringValue ?? "Feedback",
            intro: object["intro"]?.stringValue ?? "",
            completed: object["is_completed"]?.boolValue ?? object["completed"]?.boolValue,
            canSubmit: object["can_submit"]?.boolValue ?? object["canattempt"]?.boolValue ?? true,
            pageCount: object["page_count"]?.intValue ?? 1,
            items: items
        )
    }

    func toFeedbackPage(fallbackFeedbackId: Int) -> FeedbackPage {
        let wrapper = rootObject
        let result = decodedResultObject()
        let itemsRaw = result["items"]?.arrayValue ?? result["questions"]?.arrayValue ?? []
        let items = parseFeedbackItems(from: itemsRaw)
        let hasNextPage = result["hasnextpage"]?.boolValue ?? false
        return FeedbackPage(
            success: wrapper["success"]?.boolValue ?? true,
            action: wrapper["action"]?.stringValue ?? "page",
            feedbackId: wrapper["feedbackid"]?.intValue ?? fallbackFeedbackId,
            page: wrapper["page"]?.intValue ?? result["gopage"]?.intValue ?? 0,
            nextPage: result["nextpage"]?.intValue ?? (hasNextPage ? (wrapper["page"]?.intValue ?? 0) + 1 : nil),
            hasPreviousPage: result["hasprevpage"]?.boolValue ?? false,
            hasNextPage: hasNextPage,
            items: items
        )
    }

    private func parseFeedbackItems(from values: [MobileJSONValue]) -> [FeedbackItem] {
        values.enumerated().compactMap { index, value -> FeedbackItem? in
            guard let item = value.objectValue else { return nil }
            let itemId = item["id"]?.intValue ?? index + 1
            let html = item["html"]?.stringValue ?? ""
            let presentation = item["presentation"]?.stringValue ?? html
            let type = item["typ"]?.stringValue ?? item["type"]?.stringValue ?? "textfield"
            let name = item["name"]?.stringValue ?? html.firstMatch("name=\\\"([^\\\"]+)\\\"") ?? "item_\(itemId)"
            let rawLabel = item["label"]?.stringValue ?? item["text"]?.stringValue ?? ""
            let label: String
            if !rawLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                label = rawLabel.mobileStrippedHTML
            } else if type == "label" {
                label = presentation.mobileStrippedHTML
            } else {
                label = name.mobileStrippedHTML
            }
            return FeedbackItem(
                id: "\(itemId)",
                itemId: itemId,
                name: name,
                label: label,
                type: type,
                html: html,
                presentation: presentation,
                required: item["required"]?.boolValue ?? (item["required"]?.stringValue == "1"),
                hasValue: item["hasvalue"]?.boolValue ?? ((item["hasvalue"]?.stringValue == "1") || (type != "label")),
                options: feedbackOptions(from: presentation)
            )
        }
    }

    private func feedbackOptions(from presentation: String) -> [FeedbackOption] {
        let middle = presentation.firstMatch(">>>>>(.*?)<<<<<") ?? presentation
        let parts = middle.split(separator: "|").map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
        let parsed = parts.compactMap { part -> FeedbackOption? in
            let segments = part.components(separatedBy: "####")
            guard segments.count >= 2 else { return nil }
            let value = segments[0].replacingOccurrences(of: "r", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            let label = segments.dropFirst().joined(separator: "####").mobileStrippedHTML
            guard !value.isEmpty, !label.isEmpty else { return nil }
            return FeedbackOption(id: value, label: label, value: value)
        }
        if !parsed.isEmpty { return parsed }
        return [
            FeedbackOption(id: "1", label: String(localized: "Poor"), value: "1"),
            FeedbackOption(id: "2", label: String(localized: "Acceptable"), value: "2"),
            FeedbackOption(id: "3", label: String(localized: "Good"), value: "3"),
            FeedbackOption(id: "4", label: String(localized: "Very Good"), value: "4"),
            FeedbackOption(id: "5", label: String(localized: "Excellent"), value: "5")
        ]
    }

}
