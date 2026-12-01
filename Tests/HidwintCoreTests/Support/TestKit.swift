import Foundation

// Minimal test harness. Swift Testing / XCTest from the installed Command Line Tools
// do not match the compiler, so tests run as a plain executable (see scripts/build.sh).

struct TestCase: Sendable {
    let name: String
    let body: @MainActor @Sendable () async throws -> Void

    init(_ name: String, _ body: @escaping @MainActor @Sendable () async throws -> Void) {
        self.name = name
        self.body = body
    }
}

@MainActor
protocol TestSuite {
    static var tests: [TestCase] { get }
}

@MainActor
enum TestRecorder {
    static var failures: [String] = []
}

@MainActor
func expect(
    _ condition: Bool,
    _ message: @autoclosure () -> String = "condition is false",
    file: StaticString = #fileID,
    line: UInt = #line
) {
    if !condition {
        TestRecorder.failures.append("\(file):\(line): \(message())")
    }
}

@MainActor
func expectEqual<T: Equatable>(_ actual: T, _ expected: T, file: StaticString = #fileID, line: UInt = #line) {
    expect(actual == expected, "expected \(expected), got \(actual)", file: file, line: line)
}

@MainActor
enum TestRunner {
    /// Runs all suites and returns the process exit code.
    static func run(_ suites: [any TestSuite.Type]) async -> Int32 {
        var passed = 0
        var failed = 0
        for suite in suites {
            print("\(suite)")
            for test in suite.tests {
                TestRecorder.failures = []
                do {
                    try await test.body()
                } catch {
                    TestRecorder.failures.append("threw \(error)")
                }
                if TestRecorder.failures.isEmpty {
                    passed += 1
                    print("  ✓ \(test.name)")
                } else {
                    failed += 1
                    print("  ✗ \(test.name)")
                    TestRecorder.failures.forEach { print("      \($0)") }
                }
            }
        }
        print("\n\(passed) passed, \(failed) failed")
        return failed == 0 ? 0 : 1
    }
}

struct UnexpectedNil: Error {}

/// Unwraps a value or fails the test (by throwing) when it is `nil`.
@MainActor
func expectNotNil<T>(_ value: T?, file: StaticString = #fileID, line: UInt = #line) throws -> T {
    guard let value else {
        TestRecorder.failures.append("\(file):\(line): unexpected nil")
        throw UnexpectedNil()
    }
    return value
}
