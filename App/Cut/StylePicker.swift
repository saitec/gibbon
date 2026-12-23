//  StylePicker.swift
//  What the film should feel like. A look sets how it is drawn, a talking style or a channel how it is cut, and skills go on top.

import SwiftUI

struct StylePicker: View {
    enum Shelf: String, CaseIterable {
        case looks = "Looks"
        case talking = "Talking"
        case channels = "Channels"
        case skills = "Skills"
    }
    @Bindable var cutter: Cutter
    @Binding var shelf: Shelf
    @State private var skills = SkillStore.all()
    @State private var choosing = false
    @State private var busy = false
    @State private var trouble = ""
    @State private var over = false
    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
    /// Quick follows rules, not taste, so it only offers looks.
    private var open: Shelf { cutter.kind == .quick ? .looks : shelf }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if cutter.kind != .quick { tabs }
            ScrollView(.vertical) {
                Group {
                    switch open {
                    case .looks: looks
                    case .talking: styles(.talking)
                    case .channels: styles(.channels)
                    case .skills: if skills.isEmpty { empty } else { shelfOfSkills }
                    }
                }
                .padding(2)
            }
            .scrollIndicators(.automatic).frame(height: 300).id(open)
            Text(trouble.isEmpty ? summary : trouble).font(.system(size: 12)).foregroundStyle(Sloosh.soft).lineLimit(1).truncationMode(.tail)
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: SkillStore.types, allowsMultipleSelection: true) {
            if case .success(let files) = $0 { add(files) }
        }
        .dropDestination(for: URL.self) { files, _ in
            add(files)
            return true
        } isTargeted: {
            over = $0
        }
        .overlay {
            if over {
                RoundedRectangle(cornerRadius: 14).strokeBorder(Sloosh.ring, lineWidth: 3).background(
                    .regularMaterial, in: .rect(cornerRadius: 14)
                ).overlay { Text("Drop it. Gibbon will catch it.").font(.system(size: 14, weight: .semibold)) }.allowsHitTesting(false)
            }
        }
    }

    private var tabs: some View {
        HStack(spacing: 0) {
            ForEach(Shelf.allCases, id: \.self) { one in
                Button {
                    shelf = one
                } label: {
                    HStack(spacing: 5) {
                        Text(one.rawValue)
                        if chosen(one) { Circle().fill(Sloosh.ring).frame(width: 6, height: 6) }
                    }
                    .font(.system(size: 13, weight: shelf == one ? .semibold : .medium)).foregroundStyle(shelf == one ? Sloosh.words : Sloosh.soft)
                    .frame(maxWidth: .infinity).frame(height: 28).background(shelf == one ? Sloosh.card : .clear, in: .rect(cornerRadius: 9))
                    .contentShape(.rect)
                }
                .buttonStyle(.plain).accessibilityAddTraits(shelf == one ? .isSelected : [])
            }
        }
        .padding(3).background(Sloosh.quiet, in: .rect(cornerRadius: 12))
    }

    private func chosen(_ shelf: Shelf) -> Bool {
        switch shelf {
        case .looks: cutter.look != nil
        case .talking: cutter.style?.group == .talking
        case .channels: cutter.style?.group == .channels
        case .skills: !cutter.skills.isEmpty
        }
    }

    private var summary: String {
        var parts = [cutter.look.flatMap { id in Look.all.first { $0.id == id }?.name } ?? "Gibbon picks the look"]
        if cutter.kind != .quick {
            if let style = cutter.style { parts.append("cut like \(style.name)") }
            if !cutter.skills.isEmpty { parts.append("with \(cutter.skills.count == 1 ? cutter.skills[0].name : "\(cutter.skills.count) skills")") }
        }
        return parts.joined(separator: ", ")
    }

    private var looks: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            StyleCard(name: "Pick for me", line: "Gibbon has good taste", source: Thumb.shipped("looks", "pick"), chosen: cutter.look == nil) {
                cutter.look = nil
            }
            ForEach(Look.all) { look in
                StyleCard(name: look.name, line: look.use, source: Thumb.shipped("looks", look.id), chosen: cutter.look == look.id) {
                    cutter.look = look.id
                }.help(look.use)
            }
        }
    }

    private func styles(_ group: EditStyle.Group) -> some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(EditStyle.all.filter { $0.group == group }) { style in
                StyleCard(
                    name: style.name, line: style.line, source: Thumb.shipped(group.rawValue, style.id), chosen: cutter.style == style,
                    shot: style.shot
                ) { cutter.style = cutter.style == style ? nil : style }
                .help("\(style.best ?? style.line) Cuts about every \(style.shot.formatted()) seconds; the bar shows 24 seconds of it.")
            }
        }
    }

    private var shelfOfSkills: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(skills) { skill in
                let on = cutter.skills.contains(skill)
                StyleCard(name: skill.name, line: skill.line, source: .stills(skill.stills), chosen: on, words: skill.opening) {
                    if on { cutter.skills.removeAll { $0 == skill } } else { cutter.skills.append(skill) }
                }
                .contextMenu {
                    Button("Show in Finder", systemImage: "folder") { NSWorkspace.shared.activateFileViewerSelecting([skill.folder]) }
                    Button("Move to Trash", systemImage: "trash") {
                        cutter.skills.removeAll { $0 == skill }
                        SkillStore.remove(skill)
                        skills = SkillStore.all()
                    }
                }
            }
            Button {
                choosing = true
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: "plus").font(.system(size: 18, weight: .semibold))
                    Text(busy ? "Reading it" : "Add a skill").font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(Sloosh.words).frame(maxWidth: .infinity, minHeight: 148).background {
                    RoundedRectangle(cornerRadius: 12).strokeBorder(Sloosh.line, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                }.contentShape(.rect)
            }
            .buttonStyle(.plain).disabled(busy)
        }
    }

    private var empty: some View {
        VStack(spacing: 12) {
            GibbonDisc(pose: "sit", size: 104)
            Text("Teach Gibbon a new trick").font(.system(size: 16, weight: .semibold))
            Text("Drop in a SKILL.md, a skill zip, or any video you love. Gibbon studies how it is cut.").font(.system(size: 13)).foregroundStyle(
                Sloosh.soft
            ).multilineTextAlignment(.center).frame(width: 270)
            Button(busy ? "Reading it" : "Choose a file", systemImage: "plus") { choosing = true }.buttonStyle(GlassKey()).disabled(busy)
        }
        .frame(maxWidth: .infinity).frame(height: 292)
    }

    private func add(_ files: [URL]) {
        shelf = .skills
        busy = true
        trouble = ""
        if cutter.kind == .quick { cutter.kind = .agentic }
        Task {
            for file in files {
                do {
                    let one = try await SkillStore.add(file)
                    cutter.skills.removeAll { $0.name == one.name }
                    cutter.skills.append(one)
                } catch { trouble = error.localizedDescription }
            }
            skills = SkillStore.all()
            busy = false
        }
    }
}
