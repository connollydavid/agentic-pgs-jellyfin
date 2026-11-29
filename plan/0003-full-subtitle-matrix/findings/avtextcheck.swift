import AVFoundation
import Foundation

// The renderer-level check, the way a real AVPlayer client selects
// subtitles: build an AVPlayerItem, wait for readyToPlay on a pumped
// runloop, then read the item's legible media-selection group.
// Usage: avtextcheck.swift <url> <label>
let args = CommandLine.arguments
let url = URL(string: args[1])!
let label = args.count > 2 ? args[2] : "url"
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
    print("\(label): FAILED \(String(describing: item.error))")
    exit(3)
}
if item.status != .readyToPlay {
    print("\(label): TIMEOUT")
    exit(2)
}

let translatable = asset.mediaSelectionGroup(forMediaCharacteristic: AVMediaCharacteristic(rawValue: "legibleTranslatable"))
let legible = asset.mediaSelectionGroup(forMediaCharacteristic: AVMediaCharacteristic(rawValue: "legible"))
let options = (translatable?.options ?? []) + (legible?.options ?? [])
print("\(label): renditions visible to AVPlayer = \(options.count)")
for option in options {
    print("  rendition: \(option.displayName ?? "?")")
}
exit(options.isEmpty ? 1 : 0)
