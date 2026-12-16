import Testing
@testable import FitStartCore

@Test func supportedSchemaVersionIsOne() {
    #expect(FitStartCore.supportedSchemaVersion == 1)
}
