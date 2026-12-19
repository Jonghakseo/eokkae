import Foundation
import Testing
@testable import PostureCore

struct PostureMinuteRecordCodingTests {
    @Test func encodesFlatKeys() throws {
        let record = PostureMinuteRecord(
            minute: Date(timeIntervalSince1970: 1_794_564_000),
            monitoredSeconds: 30,
            goodSeconds: 20,
            unmeasuredSeconds: 5,
            issueSeconds: [.slouching: 10]
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .sortedKeys

        let json = try String(decoding: encoder.encode(record), as: UTF8.self)

        #expect(json == #"{"absentSeconds":0,"goodSeconds":20,"issueSeconds":["slouching",10],"minute":"2026-11-13T10:00:00Z","monitoredSeconds":30,"unmeasuredSeconds":5}"#)
    }

    @Test func roundTripsAbsentSeconds() throws {
        let record = PostureMinuteRecord(minute: Date(timeIntervalSince1970: 1_794_564_000), monitoredSeconds: 10, goodSeconds: 10, absentSeconds: 40)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let decoded = try decoder.decode(PostureMinuteRecord.self, from: encoder.encode(record))

        #expect(decoded == record)
        #expect(decoded.absentSeconds == 40)
    }

    @Test func decodesRecordsWrittenBeforeAbsenceWasTracked() throws {
        let json = #"{"goodSeconds":20,"issueSeconds":["slouching",10],"minute":"2026-11-13T10:00:00Z","monitoredSeconds":30,"unmeasuredSeconds":5}"#
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let record = try decoder.decode(PostureMinuteRecord.self, from: Data(json.utf8))

        #expect(record.absentSeconds == 0)
        #expect(record.unmeasuredSeconds == 5)
        #expect(record.goodSeconds == 20)
        #expect(record.issueSeconds == [.slouching: 10])
    }
}
