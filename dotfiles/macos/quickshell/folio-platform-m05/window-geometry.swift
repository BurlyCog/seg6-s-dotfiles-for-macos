
import Foundation
import CoreGraphics

let options: CGWindowListOption = [
    .optionOnScreenOnly,
    .excludeDesktopElements
]

guard let windowList = CGWindowListCopyWindowInfo(
    options,
    kCGNullWindowID
) as? [[String: Any]] else {
    fputs("Could not retrieve window list\n", stderr)
    exit(1)
}

let windows: [[String: Any]] = windowList.compactMap { window in
    guard
        let id = window[kCGWindowNumber as String] as? Int,
        let bounds = window[kCGWindowBounds as String] as? [String: Any],
        let x = bounds["X"] as? Double,
        let y = bounds["Y"] as? Double,
        let width = bounds["Width"] as? Double,
        let height = bounds["Height"] as? Double
    else {
        return nil
    }

    return [
        "id": id,
        "x": x,
        "y": y,
        "width": width,
        "height": height
    ]
}

let data = try JSONSerialization.data(
    withJSONObject: windows,
    options: [.prettyPrinted, .sortedKeys]
)

print(String(data: data, encoding: .utf8)!)
