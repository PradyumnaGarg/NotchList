import Foundation

struct PriorityItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var text: String
    var links: [String] = []
    var done = false
}
