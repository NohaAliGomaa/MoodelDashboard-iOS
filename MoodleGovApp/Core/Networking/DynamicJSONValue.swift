import Foundation

struct RawJSONValue: Decodable {
    let jsonString: String

    init(from decoder: Decoder) throws {
        if let container = try? decoder.singleValueContainer(),
           let string = try? container.decode(String.self) {
            jsonString = string
            return
        }
        let value = try RawJSONValue.decodeAny(from: decoder)
        let data = try JSONSerialization.data(withJSONObject: value, options: [.sortedKeys, .fragmentsAllowed])
        jsonString = String(data: data, encoding: .utf8) ?? ""
    }

    private static func decodeAny(from decoder: Decoder) throws -> Any {
        if let container = try? decoder.singleValueContainer() {
            if container.decodeNil() { return NSNull() }
            if let value = try? container.decode(Bool.self) { return value }
            if let value = try? container.decode(Int.self) { return value }
            if let value = try? container.decode(Double.self) { return value }
            if let value = try? container.decode(String.self) { return value }
        }
        if var array = try? decoder.unkeyedContainer() {
            var values: [Any] = []
            while !array.isAtEnd {
                let nested = try array.superDecoder()
                values.append(try decodeAny(from: nested))
            }
            return values
        }
        if let object = try? decoder.container(keyedBy: DynamicCodingKey.self) {
            var result: [String: Any] = [:]
            for key in object.allKeys {
                let nested = try object.superDecoder(forKey: key)
                result[key.stringValue] = try decodeAny(from: nested)
            }
            return result
        }
        return NSNull()
    }
}

struct DynamicCodingKey: CodingKey {
    let stringValue: String
    let intValue: Int?
    init?(stringValue: String) { self.stringValue = stringValue; self.intValue = nil }
    init?(intValue: Int) { self.stringValue = String(intValue); self.intValue = intValue }
}
