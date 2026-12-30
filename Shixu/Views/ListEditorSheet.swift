import SwiftUI
import ShixuCore

struct ListEditorRequest: Identifiable {
    let id = UUID()
    let listID: UUID?
}

struct ListEditorSheet: View {
    let request: ListEditorRequest

    @Environment(\.dismiss) private var dismiss
    @Environment(TaskStore.self) private var store
    @Environment(AppRouter.self) private var router

    @State private var name = ""
    @State private var color: ListColor = .slate
    @FocusState private var isNameFocused: Bool

    private let colorColumns = Array(
        repeating: GridItem(.flexible(), spacing: 12),
        count: 5
    )

    private var editingList: TaskList? {
        request.listID.flatMap { store.list(id: $0) }
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(editingList == nil ? "新建清单" : "编辑清单")
                        .font(.shixuDisplay(size: 25))
                        .foregroundStyle(Color.shixuInk)
                    Text(editingList == nil ? "给一类事情留个位置。" : "名字和颜色都可以随时改。")
                        .font(.shixuUI(size: 12.5))
                        .foregroundStyle(Color.shixuInkSecondary)
                }
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                }
                .buttonStyle(ShixuIconButtonStyle(size: 28))
                .accessibilityLabel("关闭")
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("名称")
                    .font(.shixuUI(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.shixuInkSecondary)
                TextField("例如：读书、旅行", text: $name)
                    .textFieldStyle(.plain)
                    .font(.shixuUI(size: 14, weight: .medium))
                    .foregroundStyle(Color.shixuInk)
                    .focused($isNameFocused)
                    .onSubmit(save)
                    .padding(.horizontal, 12)
                    .frame(height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.shixuPaperRaised)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(isNameFocused ? Color.shixuBrand : Color.shixuHairline, lineWidth: isNameFocused ? 1.5 : 1)
                            )
                    )
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("颜色")
                    .font(.shixuUI(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.shixuInkSecondary)
                LazyVGrid(columns: colorColumns, spacing: 12) {
                    ForEach(ListColor.allCases) { choice in
                        Button {
                            color = choice
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(choice.color)
                                    .frame(width: 30, height: 30)
                                if color == choice {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(Color.shixuAccentInk)
                                }
                            }
                            .padding(3)
                            .overlay(
                                Circle()
                                    .stroke(color == choice ? Color.shixuInk : Color.clear, lineWidth: 1.5)
                            )
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .shixuPointingHand()
                        .help(choice.name)
                        .accessibilityLabel("颜色：\(choice.name)")
                        .accessibilityValue(color == choice ? "已选择" : "未选择")
                        .accessibilityAddTraits(color == choice ? .isSelected : [])
                    }
                }
            }

            HStack(spacing: 10) {
                Spacer()
                Button("取消") {
                    dismiss()
                }
                .buttonStyle(ShixuQuietButtonStyle())
                .keyboardShortcut(.cancelAction)

                Button(editingList == nil ? "创建清单" : "保存") {
                    save()
                }
                .buttonStyle(ShixuPrimaryButtonStyle())
                .disabled(trimmedName.isEmpty)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(26)
        .frame(width: 430)
        .background(Color.shixuPaper)
        .onAppear {
            if let editingList {
                name = editingList.name
                color = editingList.color
            } else if let unused = ListColor.allCases.first(where: { choice in
                !store.lists.contains(where: { $0.color == choice }) && choice != .ink
            }) {
                color = unused
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                isNameFocused = true
            }
        }
    }

    private func save() {
        guard !trimmedName.isEmpty else { return }
        if let editingList {
            store.updateList(editingList, name: trimmedName, color: color)
        } else if let created = store.createList(name: trimmedName, color: color) {
            router.selection = .list(created.id)
            router.searchText = ""
        }
        dismiss()
    }
}
