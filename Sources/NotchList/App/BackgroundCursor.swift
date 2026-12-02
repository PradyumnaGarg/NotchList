import AppKit

@_silgen_name("_CGSDefaultConnection")
private func _CGSDefaultConnection() -> Int32

@_silgen_name("CGSSetConnectionProperty")
private func CGSSetConnectionProperty(
    _ connection: Int32, _ target: Int32, _ key: CFString, _ value: CFTypeRef) -> Int32

/// Private WindowServer switch: lets this app set the cursor while another app is frontmost.
enum BackgroundCursor {
    static func enable() {
        let connection = _CGSDefaultConnection()
        _ = CGSSetConnectionProperty(
            connection, connection, "SetsCursorInBackground" as CFString, kCFBooleanTrue)
    }
}
