// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

/// Reads EqualizerAPO / AutoEQ text, such as `Filter 1: ON PK Fc 32 Hz Gain -0.2 dB Q 2.78`,
/// and a JSON form: `[{"type":"PK","fc":32,"gain":-0.2,"q":2.78}]` or
/// `{"preamp":-3,"filters":[...]}`. Disabled filters are dropped.
public enum PEQParser {
    public static func parse(text: String) throws -> PEQProfile {
        var profile = PEQProfile(filters: [])
        for raw in text.split(whereSeparator: \.isNewline) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty, !line.hasPrefix("#"), !line.hasPrefix(";") else { continue }
            let lower = line.lowercased()
            if lower.hasPrefix("preamp") {
                profile.preampDb = try number(in: lower.drop { $0 != ":" }.dropFirst())
            } else if lower.hasPrefix("filter") {
                if let filter = try parseFilter(lower) { profile.filters.append(filter) }
            }
        }
        guard !profile.filters.isEmpty else { throw PEQParseError.noEnabledFilters }
        return profile
    }

    public static func parse(json data: Data) throws -> PEQProfile {
        let decoder = JSONDecoder()
        if let filters = try? decoder.decode([JSONFilter].self, from: data) {
            return try profile(preamp: 0, filters: filters)
        }
        let document = try decoder.decode(JSONDocument.self, from: data)
        return try profile(preamp: document.preamp ?? 0, filters: document.filters)
    }

    private static func profile(preamp: Double, filters: [JSONFilter]) throws -> PEQProfile {
        let mapped = try filters.map { filter in
            guard let kind = PEQFilter.Kind(rawValue: filter.type.uppercased()) else {
                throw PEQParseError.unknownType(filter.type)
            }
            return PEQFilter(kind: kind, frequency: filter.fc, gainDb: filter.gain ?? 0, q: filter.q ?? 0.707)
        }
        guard !mapped.isEmpty else { throw PEQParseError.noEnabledFilters }
        return PEQProfile(preampDb: preamp, filters: mapped)
    }

    /// Returns nil for a filter that is switched off.
    private static func parseFilter(_ line: String) throws -> PEQFilter? {
        let tokens = line.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        guard let state = tokens.firstIndex(where: { $0 == "on" || $0 == "off" }),
              state + 1 < tokens.count
        else {
            throw PEQParseError.malformedLine(line)
        }
        guard tokens[state] == "on" else { return nil }
        guard let kind = PEQFilter.Kind(rawValue: tokens[state + 1].uppercased()) else {
            throw PEQParseError.unknownType(tokens[state + 1])
        }
        var values: [String: Double] = [:]
        var index = state + 2
        while index + 1 < tokens.count {
            if ["fc", "gain", "q"].contains(tokens[index]) {
                values[tokens[index]] = try number(in: tokens[index + 1])
            }
            index += 1
        }
        guard let frequency = values["fc"] else { throw PEQParseError.malformedLine(line) }
        return PEQFilter(kind: kind, frequency: frequency, gainDb: values["gain"] ?? 0, q: values["q"] ?? 0.707)
    }

    private static func number<S: StringProtocol>(in text: S) throws -> Double {
        let whole = String(text)
        let cleaned = whole.split(whereSeparator: { $0.isWhitespace }).first.map(String.init) ?? ""
        guard let value = Double(cleaned) else { throw PEQParseError.notANumber(whole) }
        return value
    }

    private struct JSONFilter: Decodable {
        let type: String
        let fc: Double
        let gain: Double?
        let q: Double?
    }

    private struct JSONDocument: Decodable {
        let preamp: Double?
        let filters: [JSONFilter]
    }
}

public enum PEQParseError: Error, Equatable {
    case malformedLine(String)
    case unknownType(String)
    case notANumber(String)
    case noEnabledFilters
}
