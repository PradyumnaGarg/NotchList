import SwiftUI
import UniformTypeIdentifiers

struct PanelContent: View {
    @ObservedObject var controller: NotchController
    @ObservedObject var store: Store
    let listHeight: CGFloat

    @State private var draft = ""
    @State private var draggingID: UUID?
    @FocusState private var inputFocused: Bool

    private var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespaces)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
                .frame(height: controller.notchSize.height)

            inputField
                .padding(.top, 6)

            list
                .frame(height: listHeight)
                .padding(.top, 8)

            footer
                .frame(height: Metrics.footerHeight)
                .padding(.top, 8)
        }
        .padding(.horizontal, Metrics.earRadius + 14)
        .onChange(of: controller.expanded) { _, open in
            if open {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { inputFocused = true }
            }
        }
        .onChange(of: controller.editingID) { _, editing in
            if editing == nil, controller.expanded { inputFocused = true }
        }
    }

    private var header: some View {
        HStack {
            Text("PRIORITIES")
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.55))
            Spacer()
            Text(store.openCount == 0 ? "all clear" : "\(store.openCount) open")
                .font(.system(size: 10, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.45))
        }
        .padding(.horizontal, 4)
    }

    private var inputField: some View {
        HStack(spacing: 8) {
            Image(systemName: "plus")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.4))
            TextField("", text: $draft, prompt:
                Text("Add a one-liner, paste a link with it")
                    .foregroundStyle(.white.opacity(0.3)))
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .foregroundStyle(.white)
                .focused($inputFocused)
                .onSubmit {
                    store.add(draft)
                    draft = ""
                    inputFocused = true
                }
            sessionPicker
        }
        .padding(.leading, 12)
        .padding(.trailing, 7)
        .frame(height: Metrics.inputHeight)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.white.opacity(0.08)))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(.white.opacity(inputFocused ? 0.18 : 0.06), lineWidth: 1))
    }

    private var sessionPicker: some View {
        Menu {
            if controller.claudeSessions.isEmpty {
                Text("No Claude Code sessions found")
            } else {
                Section(trimmedDraft.isEmpty ? "Add a Claude session" : "Add with a Claude session") {
                    ForEach(controller.claudeSessions) { session in
                        Button(session.title) {
                            withAnimation(.snappy(duration: 0.22)) {
                                store.add(trimmedDraft.isEmpty ? session.title : trimmedDraft,
                                          link: session.link)
                            }
                            draft = ""
                        }
                    }
                }
            }
        } label: {
            Image(systemName: "sparkle")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.claude)
                .frame(width: 22, height: 22)
                .contentShape(Rectangle())
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Link a Claude Code session")
    }

    @ViewBuilder
    private var list: some View {
        if store.items.isEmpty {
            Text("Nothing queued. What matters most right now?")
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.35))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: Metrics.rowSpacing) {
                    ForEach(Array(store.items.enumerated()), id: \.element.id) { index, item in
                        ItemRow(
                            item: item,
                            rank: index + 1,
                            store: store,
                            sessions: controller.claudeSessions,
                            editingID: $controller.editingID,
                            onOpen: { link, inBrowser in
                                LinkInfo.open(link, inBrowser: inBrowser)
                                controller.collapse()
                            })
                            .opacity(draggingID == item.id ? 0.35 : 1)
                            .onDrag {
                                beginDrag(item.id)
                                return NSItemProvider(object: item.text as NSString)
                            }
                            .onDrop(of: [.text], delegate: ReorderDelegate(
                                target: item.id, dragging: $draggingID, store: store))
                    }
                }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Text((controller.hotKeyActive ? "⌃⌥N toggle  ·  " : "") + "drag to reorder  ·  esc close")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.28))
            Spacer()
            if store.hasDone {
                Button("Clear done") {
                    withAnimation(.snappy(duration: 0.2)) { store.clearDone() }
                }
                .buttonStyle(.plain)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.white.opacity(0.55))
            }
            Menu {
                Toggle("Launch at login", isOn: Binding(
                    get: { controller.launchAtLogin },
                    set: { controller.setLaunchAtLogin($0) }))
                Divider()
                Button("Quit NotchList") { NSApp.terminate(nil) }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.45))
                    .frame(width: 20, height: 16)
                    .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
        .padding(.horizontal, 4)
    }

    private func beginDrag(_ id: UUID) {
        draggingID = id
        Timer.scheduledTimer(withTimeInterval: 0.15, repeats: true) { timer in
            guard NSEvent.pressedMouseButtons & 1 == 0 else { return }
            draggingID = nil
            timer.invalidate()
        }
    }
}

private struct ReorderDelegate: DropDelegate {
    let target: UUID
    @Binding var dragging: UUID?
    let store: Store

    func dropEntered(info: DropInfo) {
        guard let dragging else { return }
        withAnimation(.snappy(duration: 0.2)) { store.move(dragging, onto: target) }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        dragging = nil
        return true
    }
}
