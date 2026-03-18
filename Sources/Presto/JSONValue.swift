enum JSONValue {
    case string(String)
    case integer(Int)
    case bool(Bool)
    case object([JSONField])
    case array([JSONValue])
    case null

    func encoded() -> String {
        switch self {
        case .string(let value):
            return "\"" + escapeJSONString(value) + "\""
        case .integer(let value):
            return String(value)
        case .bool(let value):
            return value ? "true" : "false"
        case .object(let fields):
            var output = "{"
            for index in fields.indices {
                if index > 0 {
                    output += ","
                }
                output += fields[index].encoded()
            }
            output += "}"
            return output
        case .array(let values):
            var output = "["
            for index in values.indices {
                if index > 0 {
                    output += ","
                }
                output += values[index].encoded()
            }
            output += "]"
            return output
        case .null:
            return "null"
        }
    }
}

struct JSONField {
    let key: String
    let value: JSONValue

    init(_ key: String, _ value: JSONValue) {
        self.key = key
        self.value = value
    }

    func encoded() -> String {
        "\"" + escapeJSONString(key) + "\":" + value.encoded()
    }
}

private func escapeJSONString(_ value: String) -> String {
    var escaped = ""
    escaped.reserveCapacity(value.utf8.count)

    for byte in value.utf8 {
        switch byte {
        case 0x22:
            escaped += "\\\""
        case 0x5C:
            escaped += "\\\\"
        case 0x0A:
            escaped += "\\n"
        case 0x0D:
            escaped += "\\r"
        case 0x09:
            escaped += "\\t"
        default:
            escaped.unicodeScalars.append(UnicodeScalar(Int(byte))!)
        }
    }

    return escaped
}
