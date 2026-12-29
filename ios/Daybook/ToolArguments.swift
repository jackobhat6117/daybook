import Foundation

/// Checks the values a model sends before they reach the calendar or the confirmation sheet.
enum ToolArguments {
    static func title(_ value: Any?) throws -> String {
        let words = (value as? String ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard !words.isEmpty, words.count <= 200 else {
            throw ToolError.invalidArguments("title must hold 1 to 200 characters.")
        }
        return words
    }

    static func minutes(_ value: Any?, name: String) throws -> Int {
        guard let number = value as? NSNumber, let minutes = Int(exactly: number.doubleValue),
              (5...1440).contains(minutes) else {
            throw ToolError.invalidArguments("\(name) must be a whole number from 5 to 1440.")
        }
        return minutes
    }
}
