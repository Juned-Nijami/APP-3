import Foundation
import Testing
@testable import FitStartCore

@Suite("SVG path parser")
struct SVGPathTests {
    @Test func absoluteAndRelativeLines() throws {
        #expect(try SVGPath.parse("M10 20 L30 40 l5 -5 H0 v10 h2 V0 Z") == [
            .move(x: 10, y: 20), .line(x: 30, y: 40), .line(x: 35, y: 35), .line(x: 0, y: 35),
            .line(x: 0, y: 45), .line(x: 2, y: 45), .line(x: 2, y: 0), .close,
        ])
    }

    @Test func compactNumbersAndImplicitRepeats() throws {
        #expect(try SVGPath.parse("m1.5.5-2-3 4,5") == [.move(x: 1.5, y: 0.5), .line(x: -0.5, y: -2.5), .line(x: 3.5, y: 2.5)])
        #expect(try SVGPath.parse("M0 0 1 1 2 2") == [.move(x: 0, y: 0), .line(x: 1, y: 1), .line(x: 2, y: 2)])
        #expect(try SVGPath.parse("M1e1 2E-1") == [.move(x: 10, y: 0.2)])
    }

    @Test func cubicsAndSmoothReflection() throws {
        #expect(try SVGPath.parse("M0 0 C1 2 3 4 5 6 s2 2 4 0") == [
            .move(x: 0, y: 0),
            .cubic(c1x: 1, c1y: 2, c2x: 3, c2y: 4, x: 5, y: 6),
            .cubic(c1x: 7, c1y: 8, c2x: 7, c2y: 8, x: 9, y: 6),
        ])
        // S with no previous curve uses the current point as its first control point.
        #expect(try SVGPath.parse("M1 1 S2 2 3 3") == [.move(x: 1, y: 1), .cubic(c1x: 1, c1y: 1, c2x: 2, c2y: 2, x: 3, y: 3)])
    }

    @Test func quadraticsAndSmoothReflection() throws {
        #expect(try SVGPath.parse("M0 0 q1 1 2 0 t2 0") == [
            .move(x: 0, y: 0), .quad(cx: 1, cy: 1, x: 2, y: 0), .quad(cx: 3, cy: -1, x: 4, y: 0),
        ])
    }

    @Test func closeReturnsToSubpathStart() throws {
        #expect(try SVGPath.parse("M5 5 l1 0 z l1 1") == [.move(x: 5, y: 5), .line(x: 6, y: 5), .close, .line(x: 6, y: 6)])
    }

    @Test func arcBecomesCubicsEndingAtTheTarget() throws {
        // Half circle of radius 10 from (0,0) to (20,0), flags written without separators.
        let commands = try SVGPath.parse("M0 0 a10 10 0 0120 0")
        #expect(commands.count == 3)
        guard case let .cubic(_, _, _, _, midX, midY) = commands[1], case let .cubic(_, _, _, _, endX, endY) = commands[2] else {
            Issue.record("expected two cubic segments"); return
        }
        #expect(abs(midX - 10) < 1e-9 && abs(abs(midY) - 10) < 1e-9)
        #expect(endX == 20 && endY == 0)
    }

    @Test func degenerateArcs() throws {
        #expect(try SVGPath.parse("M0 0 A0 5 0 0 1 4 4") == [.move(x: 0, y: 0), .line(x: 4, y: 4)])
        #expect(try SVGPath.parse("M3 3 A5 5 0 0 1 3 3") == [.move(x: 3, y: 3)])
    }

    @Test func reportsErrors() {
        #expect(throws: SVGPathError.missingCommand) { try SVGPath.parse("10 20") }
        #expect(throws: SVGPathError.incompleteArguments("L")) { try SVGPath.parse("M0 0 L5") }
        #expect(throws: SVGPathError.unexpectedCharacter("X")) { try SVGPath.parse("M0 0 X1 1") }
        #expect(throws: SVGPathError.incompleteArguments("a")) { try SVGPath.parse("M0 0 a1 1 0 2 1 5 5") }
    }

    @Test func emptyInputIsEmpty() throws {
        #expect(try SVGPath.parse("  ").isEmpty)
    }

    @Test func everyBundledDrawingParsesInsideItsCanvas() throws {
        for exercise in try SharedFiles.bundledCatalog().exercises {
            let text = try String(contentsOf: SharedFiles.art(exercise.illustration.asset), encoding: .utf8)
            for line in text.split(separator: "\n") where !line.isEmpty {
                let commands = try SVGPath.parse(String(line))
                #expect(commands.count > 50, "\(exercise.id)")
                for command in commands {
                    let point: (Double, Double)? = switch command {
                    case let .move(x, y), let .line(x, y): (x, y)
                    case let .quad(_, _, x, y): (x, y)
                    case let .cubic(_, _, _, _, x, y): (x, y)
                    case .close: nil
                    }
                    if let point {
                        #expect((-5...517).contains(point.0) && (-5...517).contains(point.1), "\(exercise.id) point \(point) outside 512 canvas")
                    }
                }
            }
        }
    }
}
