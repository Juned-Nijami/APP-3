import Foundation

/// A drawing command in absolute coordinates. Arcs are converted to cubic curves while parsing, so a
/// renderer only needs move, line, quadratic, cubic and close.
public enum PathCommand: Sendable, Equatable {
    case move(x: Double, y: Double)
    case line(x: Double, y: Double)
    case quad(cx: Double, cy: Double, x: Double, y: Double)
    case cubic(c1x: Double, c1y: Double, c2x: Double, c2y: Double, x: Double, y: Double)
    case close
}

public enum SVGPathError: Error, Equatable {
    case unexpectedCharacter(Character)
    case missingCommand
    case incompleteArguments(Character)
}

/// Parses SVG path data (the `d` attribute), including compact forms such as `1.5.5`, `1-2` and arc flags
/// written without separators.
public enum SVGPath {
    public static func parse(_ text: String) throws -> [PathCommand] {
        var scanner = Scanner(text)
        var out: [PathCommand] = []
        var x = 0.0, y = 0.0, startX = 0.0, startY = 0.0
        var lastCubicControl: (Double, Double)?, lastQuadControl: (Double, Double)?
        var command: Character?

        while true {
            scanner.skipSeparators()
            if scanner.atEnd { break }
            if let letter = scanner.peekLetter() {
                scanner.advance()
                command = letter
                if letter == "Z" || letter == "z" {
                    out.append(.close)
                    x = startX; y = startY
                    lastCubicControl = nil; lastQuadControl = nil
                    continue
                }
            } else if command == nil {
                throw SVGPathError.missingCommand
            } else if command == "Z" || command == "z" {
                throw SVGPathError.unexpectedCharacter(scanner.current)
            }
            guard let cmd = command else { throw SVGPathError.missingCommand }
            let relative = cmd.isLowercase
            func number() throws -> Double {
                guard let value = scanner.number() else { throw SVGPathError.incompleteArguments(cmd) }
                return value
            }
            func flag() throws -> Bool {
                guard let value = scanner.flag() else { throw SVGPathError.incompleteArguments(cmd) }
                return value
            }
            var newCubic: (Double, Double)?, newQuad: (Double, Double)?

            switch cmd {
            case "M", "m":
                let nx = try number() + (relative ? x : 0), ny = try number() + (relative ? y : 0)
                out.append(.move(x: nx, y: ny))
                x = nx; y = ny; startX = nx; startY = ny
                command = relative ? "l" : "L" // further pairs are implicit line-tos
            case "L", "l":
                let nx = try number() + (relative ? x : 0), ny = try number() + (relative ? y : 0)
                out.append(.line(x: nx, y: ny)); x = nx; y = ny
            case "H", "h":
                let nx = try number() + (relative ? x : 0)
                out.append(.line(x: nx, y: y)); x = nx
            case "V", "v":
                let ny = try number() + (relative ? y : 0)
                out.append(.line(x: x, y: ny)); y = ny
            case "C", "c":
                let ox = relative ? x : 0, oy = relative ? y : 0
                let c1x = try number() + ox, c1y = try number() + oy
                let c2x = try number() + ox, c2y = try number() + oy
                let nx = try number() + ox, ny = try number() + oy
                out.append(.cubic(c1x: c1x, c1y: c1y, c2x: c2x, c2y: c2y, x: nx, y: ny))
                newCubic = (c2x, c2y); x = nx; y = ny
            case "S", "s":
                let ox = relative ? x : 0, oy = relative ? y : 0
                let c1x = lastCubicControl.map { 2 * x - $0.0 } ?? x, c1y = lastCubicControl.map { 2 * y - $0.1 } ?? y
                let c2x = try number() + ox, c2y = try number() + oy
                let nx = try number() + ox, ny = try number() + oy
                out.append(.cubic(c1x: c1x, c1y: c1y, c2x: c2x, c2y: c2y, x: nx, y: ny))
                newCubic = (c2x, c2y); x = nx; y = ny
            case "Q", "q":
                let ox = relative ? x : 0, oy = relative ? y : 0
                let cx = try number() + ox, cy = try number() + oy
                let nx = try number() + ox, ny = try number() + oy
                out.append(.quad(cx: cx, cy: cy, x: nx, y: ny))
                newQuad = (cx, cy); x = nx; y = ny
            case "T", "t":
                let cx = lastQuadControl.map { 2 * x - $0.0 } ?? x, cy = lastQuadControl.map { 2 * y - $0.1 } ?? y
                let nx = try number() + (relative ? x : 0), ny = try number() + (relative ? y : 0)
                out.append(.quad(cx: cx, cy: cy, x: nx, y: ny))
                newQuad = (cx, cy); x = nx; y = ny
            case "A", "a":
                let rx = try number(), ry = try number(), rotation = try number()
                let large = try flag(), sweep = try flag()
                let nx = try number() + (relative ? x : 0), ny = try number() + (relative ? y : 0)
                out.append(contentsOf: arc(fromX: x, fromY: y, rx: rx, ry: ry, rotationDegrees: rotation, largeArc: large, sweep: sweep, toX: nx, toY: ny))
                x = nx; y = ny
            default:
                throw SVGPathError.unexpectedCharacter(cmd)
            }
            lastCubicControl = newCubic
            lastQuadControl = newQuad
        }
        return out
    }

    /// Endpoint arc → cubic curves (SVG implementation notes, section F.6).
    static func arc(fromX x1: Double, fromY y1: Double, rx rxIn: Double, ry ryIn: Double, rotationDegrees: Double,
                    largeArc: Bool, sweep: Bool, toX x2: Double, toY y2: Double) -> [PathCommand] {
        if x1 == x2 && y1 == y2 { return [] }
        var rx = abs(rxIn), ry = abs(ryIn)
        if rx == 0 || ry == 0 { return [.line(x: x2, y: y2)] }
        let phi = rotationDegrees * .pi / 180, cosPhi = cos(phi), sinPhi = sin(phi)
        let dx = (x1 - x2) / 2, dy = (y1 - y2) / 2
        let x1p = cosPhi * dx + sinPhi * dy, y1p = -sinPhi * dx + cosPhi * dy
        let lambda = (x1p * x1p) / (rx * rx) + (y1p * y1p) / (ry * ry)
        if lambda > 1 { rx *= lambda.squareRoot(); ry *= lambda.squareRoot() }
        let numerator = rx * rx * ry * ry - rx * rx * y1p * y1p - ry * ry * x1p * x1p
        let denominator = rx * rx * y1p * y1p + ry * ry * x1p * x1p
        var factor = denominator == 0 ? 0 : max(0, numerator / denominator).squareRoot()
        if largeArc == sweep { factor = -factor }
        let cxp = factor * rx * y1p / ry, cyp = -factor * ry * x1p / rx
        let cx = cosPhi * cxp - sinPhi * cyp + (x1 + x2) / 2, cy = sinPhi * cxp + cosPhi * cyp + (y1 + y2) / 2
        func angle(_ ux: Double, _ uy: Double, _ vx: Double, _ vy: Double) -> Double {
            atan2(ux * vy - uy * vx, ux * vx + uy * vy)
        }
        let theta = angle(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry)
        var delta = angle((x1p - cxp) / rx, (y1p - cyp) / ry, (-x1p - cxp) / rx, (-y1p - cyp) / ry)
        if !sweep && delta > 0 { delta -= 2 * .pi } else if sweep && delta < 0 { delta += 2 * .pi }

        let segments = max(1, Int((abs(delta) / (.pi / 2)).rounded(.up)))
        let step = delta / Double(segments), t = 4.0 / 3.0 * tan(step / 4)
        var out: [PathCommand] = []
        var a = theta
        for segment in 0..<segments {
            let b = a + step
            func point(_ angle: Double, _ ex: Double, _ ey: Double) -> (Double, Double) {
                let px = rx * ex, py = ry * ey
                return (cosPhi * px - sinPhi * py + cx, sinPhi * px + cosPhi * py + cy)
            }
            let c1 = point(a, cos(a) - t * sin(a), sin(a) + t * cos(a))
            let c2 = point(b, cos(b) + t * sin(b), sin(b) - t * cos(b))
            // Land exactly on the requested end point to avoid rounding drift.
            let end = segment == segments - 1 ? (x2, y2) : point(b, cos(b), sin(b))
            out.append(.cubic(c1x: c1.0, c1y: c1.1, c2x: c2.0, c2y: c2.1, x: end.0, y: end.1))
            a = b
        }
        return out
    }

    private struct Scanner {
        let chars: [Character]
        var position = 0

        init(_ text: String) { chars = Array(text) }

        var atEnd: Bool { position >= chars.count }
        var current: Character { chars[position] }
        mutating func advance() { position += 1 }

        mutating func skipSeparators() {
            while !atEnd, current == " " || current == "," || current == "\n" || current == "\t" || current == "\r" { position += 1 }
        }

        func peekLetter() -> Character? {
            guard !atEnd else { return nil }
            let c = current
            return c.isLetter && c != "e" && c != "E" ? c : nil
        }

        mutating func flag() -> Bool? {
            skipSeparators()
            guard !atEnd, current == "0" || current == "1" else { return nil }
            defer { position += 1 }
            return current == "1"
        }

        mutating func number() -> Double? {
            skipSeparators()
            let start = position
            if !atEnd, current == "-" || current == "+" { position += 1 }
            var digits = 0
            while !atEnd, current.isASCII, current.isNumber { position += 1; digits += 1 }
            if !atEnd, current == "." {
                position += 1
                while !atEnd, current.isASCII, current.isNumber { position += 1; digits += 1 }
            }
            guard digits > 0 else { position = start; return nil }
            if !atEnd, current == "e" || current == "E" {
                let mark = position
                position += 1
                if !atEnd, current == "-" || current == "+" { position += 1 }
                var exponentDigits = 0
                while !atEnd, current.isASCII, current.isNumber { position += 1; exponentDigits += 1 }
                if exponentDigits == 0 { position = mark }
            }
            return Double(String(chars[start..<position]))
        }
    }
}
