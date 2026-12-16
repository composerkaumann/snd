import Dispatch
import Testing
@testable import SndCore

private let outputs = [
    AudioOutput(id: 1, uid: "A", name: "USB"),
    AudioOutput(id: 2, uid: "B", name: "USB")
]

@Test func followsSystemUntilUserChooses() {
    #expect(AudioOutputs.selectedIndex(in: outputs, preferredUID: nil, current: 2) == 1)
    #expect(AudioOutputs.selectedIndex(in: outputs, preferredUID: "A", current: 2) == 0)
    #expect(AudioOutputs.selectedIndex(in: outputs, preferredUID: "gone", current: 2) == 1)
    #expect(AudioOutputs.selectedIndex(in: [], preferredUID: nil, current: nil) == nil)
}

@Test func duplicateNamesAreDistinct() {
    let names = outputs.map { AlfredCommand.displayName(for: $0, group: outputs) }
    #expect(Set(names).count == 2)
    #expect(AlfredCommand.displayName(for: outputs[0], group: [outputs[0]]) == "USB")
}

@Test func immediateConfirmation() throws {
    try AudioOutputs.confirmSelection(matches: { true }, wait: { _ in
        Issue.record("Unexpected wait")
        return .timedOut
    })
}

@Test func delayedConfirmationIgnoresUnrelatedEvents() throws {
    var events = 0
    try AudioOutputs.confirmSelection(matches: { events == 2 }, wait: { _ in
        events += 1
        return .success
    })
    #expect(events == 2)
}

@Test func timeoutChecksFinalValue() throws {
    var changed = false
    try AudioOutputs.confirmSelection(matches: { changed }, wait: { _ in
        changed = true
        return .timedOut
    })
    #expect(throws: (any Error).self) {
        try AudioOutputs.confirmSelection(matches: { false }, wait: { _ in .timedOut })
    }
}
