import AVFoundation
import Foundation

// A harness of SwiftFin 1.7.1's AVMediaPlayer.prepare/selectionOption,
// run against the live server: the exact sequence the client executes
// when an item loads and when its own menu switches a subtitle track.
//
// Usage: avharness.swift <master.m3u8 url> <label> <stream indexes csv> <languages csv>
let args = CommandLine.arguments
let url = URL(string: args[1])!
let label = args.count > 2 ? args[2] : "item"
let streamIndexes = (args.count > 3 ? args[3] : "").split(separator: ",").compactMap { Int($0) }
let languages = (args.count > 4 ? args[4] : "").split(separator: ",").map(String.init)

final class ResultBox: @unchecked Sendable {
    var done = false
    var legibleAtReady: AVMediaSelectionGroup?
}

let box = ResultBox()
let semaphore = DispatchSemaphore(value: 0)

let asset = AVURLAsset(url: url)
let item = AVPlayerItem(asset: asset)
let player = AVPlayer(playerItem: item)
player.play()

var waited = 0.0
while item.status != .readyToPlay && item.status != .failed && waited < 40 {
    RunLoop.main.run(until: Date().addingTimeInterval(0.25))
    waited += 0.25
}
if item.status == .failed {
    print("\(label): ITEM FAILED \(String(describing: item.error))")
    exit(3)
}
if item.status != .readyToPlay {
    print("\(label): TIMEOUT waiting for readyToPlay")
    exit(2)
}
print("\(label): item readyToPlay after \(Int(waited))s")

func loadGroups(_ when: String, item: AVPlayerItem) async -> AVMediaSelectionGroup? {
    let audio = try? await item.asset.loadMediaSelectionGroup(for: .audible)
    let legible = try? await item.asset.loadMediaSelectionGroup(for: AVMediaCharacteristic(rawValue: "legible"))
    print("\(label) [\(when)]: audible = \(audio.map { "\($0.options.count) options" } ?? "nil"), legible = \(legible.map { "\($0.options.count) options" } ?? "nil")")
    if let legible {
        for option in legible.options {
            print("  option: \"\(option.displayName)\"")
        }
    }
    return legible
}

// SwiftFin's selectionOption, verbatim.
func selectionOption(matching index: Int, in group: AVMediaSelectionGroup, streams: [(index: Int, language: String?)]) -> AVMediaSelectionOption? {
    if streams.count == group.options.count,
       let position = streams.firstIndex(where: { $0.index == index }) {
        return group.options[position]
    }

    if group.options.count == 1 {
        return group.options.first
    }

    if let language = streams.first(where: { $0.index == index })?.language {
        return AVMediaSelectionGroup
            .mediaSelectionOptions(from: group.options, filteredAndSortedAccordingToPreferredLanguages: [language])
            .first
    }

    return nil
}

Task { @MainActor in
    // SwiftFin's prepare, at the moment it runs.
    let atReady = await loadGroups("at readyToPlay", item: item)
    box.legibleAtReady = atReady

    let streams = Array(zip(streamIndexes, languages)).map { (index: $0.0, language: $0.1) }
    if let group = atReady {
        for stream in streams {
            let option = selectionOption(matching: stream.index, in: group, streams: streams)
            let position = option.flatMap { group.options.firstIndex(of: $0) }
            print("  map: stream \(stream.index) -> option \(position.map(String.init) ?? "NONE")")
        }
    } else {
        for stream in streams {
            print("  map: stream \(stream.index) -> NONE (no legible group)")
        }
    }

    try? await Task.sleep(nanoseconds: 5_000_000_000)
    _ = await loadGroups("after 5s of playback", item: item)

    box.done = true
    semaphore.signal()
}

let deadline = Date().addingTimeInterval(60)
while semaphore.wait(timeout: .now()) != .success && Date() < deadline {
    RunLoop.main.run(until: Date().addingTimeInterval(0.25))
}
if !box.done {
    print("\(label): harness TIMEOUT")
    exit(2)
}
exit(0)
