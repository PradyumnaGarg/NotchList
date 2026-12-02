import SwiftUI

struct ItemRow: View {
    let item: PriorityItem
    let rank: Int
    @ObservedObject var store: Store
    let sessions: [ClaudeSession]
    @Binding var editingID: UUID?
    let onOpen: (String, Bool) -> Void

    @State private var hovering = false
    @State private var editText = ""
    @FocusState private var editFocused: Bool

    private var isEditing: Bool { editingID == item.id }

    var body: some View {
        HStack(spacing: 10) {
            doneButton

            if isEditing {
                editor
            } else {
                Text(item.text)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(item.done ? 0.35 : 0.92))
                    .strikethrough(item.done, color: .white.opacity(0.35))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .help(item.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                chips
                if hovering { deleteButton }
            }
        }
        .padding(.horizontal, 8)
        .frame(height: Metrics.rowHeight)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(.white.opacity(hovering || isEditing ? 0.07 : 0)))
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .onTapGesture(count: 2) { editingID = item.id }
        .contextMenu { rowMenu }
    }

    private var doneButton: some View {
        Button {
            withAnimation(.snappy(duration: 0.22)) { store.toggleDone(item.id) }
        } label: {
            ZStack {
                Circle()
                    .strokeBorder(.white.opacity(item.done ? 0 : 0.25), lineWidth: 1)
                    .background(Circle().fill(.white.opacity(item.done ? 0.16 : 0)))
                if item.done || hovering {
                    Image(systemName: "checkmark")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white.opacity(item.done ? 0.6 : 0.5))
                } else {
                    Text("\(rank)")
                        .font(.system(size: 9, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
            .frame(width: 18, height: 18)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(item.done ? "Mark as open" : "Mark as done")
        .accessibilityLabel(item.done ? "Mark as open" : "Mark as done")
    }

    private var editor: some View {
        TextField("", text: $editText)
            .textFieldStyle(.plain)
            .font(.system(size: 13))
            .foregroundStyle(.white)
            .focused($editFocused)
            .onSubmit {
                store.rename(item.id, to: editText)
                editingID = nil
            }
            .onAppear {
                editText = item.text
                editFocused = true
            }
    }

    @ViewBuilder
    private var chips: some View {
        let visible = Array(item.links.prefix(Metrics.maxVisibleChips))
        let overflow = Array(item.links.dropFirst(Metrics.maxVisibleChips))

        ForEach(visible, id: \.self) { link in
            LinkChip(link: link, dimmed: item.done) { inBrowser in onOpen(link, inBrowser) }
                .contextMenu {
                    Button("Open in browser") { onOpen(link, true) }
                    Button("Copy link") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(link, forType: .string)
                    }
                    Button("Remove link") { store.removeLink(link, from: item.id) }
                }
        }
        if !overflow.isEmpty {
            Menu {
                ForEach(overflow, id: \.self) { link in
                    Button(LinkInfo(link).label) { onOpen(link, false) }
                }
            } label: {
                Text("+\(overflow.count)")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.75))
                    .padding(.horizontal, 6)
                    .frame(height: 20)
                    .background(Capsule().fill(.white.opacity(0.13)))
                    .contentShape(Capsule())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("\(overflow.count) more links")
        }
    }

    private var deleteButton: some View {
        Button {
            withAnimation(.snappy(duration: 0.2)) { store.delete(item.id) }
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white.opacity(0.45))
                .frame(width: 18, height: 18)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Delete")
        .accessibilityLabel("Delete")
    }

    @ViewBuilder
    private var rowMenu: some View {
        Button("Edit") { editingID = item.id }
        Button("Attach link from clipboard") { store.attachClipboardLink(to: item.id) }
        Menu("Attach Claude session") {
            ForEach(sessions) { session in
                Button(session.title) { store.attachLink(session.link, to: item.id) }
            }
        }
        .disabled(sessions.isEmpty)
        Button("Move to top") {
            withAnimation(.snappy(duration: 0.22)) { store.moveToTop(item.id) }
        }
        Button(item.done ? "Mark as open" : "Mark as done") {
            withAnimation(.snappy(duration: 0.22)) { store.toggleDone(item.id) }
        }
        Divider()
        Button("Delete") { store.delete(item.id) }
    }
}

struct LinkChip: View {
    let link: String
    let dimmed: Bool
    let open: (Bool) -> Void

    @State private var hovering = false

    var body: some View {
        let info = LinkInfo(link)
        let tint: Color = info.isClaude ? .claude : .white

        Button {
            open(NSEvent.modifierFlags.contains(.option))
        } label: {
            HStack(spacing: 4) {
                Image(systemName: info.icon)
                    .font(.system(size: 9, weight: .semibold))
                Text(info.label)
                    .font(.system(size: 10.5, weight: .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(tint.opacity(info.isClaude ? 1 : 0.75))
            .padding(.horizontal, 7)
            .frame(height: 20)
            .frame(maxWidth: 100)
            .fixedSize()
            .background(Capsule().fill(tint.opacity(hovering ? 0.24 : 0.13)))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .opacity(dimmed ? 0.5 : 1)
        .onHover { hovering = $0 }
        .help(link)
    }
}
