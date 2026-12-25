import NepaliCore
import SwiftUI

/// Asks what someone is called: the words families are known to use, one of your own, or not sure yet.
struct NamePicker: View {
    let question: Asking
    var now: String?
    var short = false
    let use: (String) -> Void
    @Environment(\.dynamicTypeSize) private var type
    @State private var typed = ""
    private var own: String { typed.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: short ? 6 : 10) {
            Text(question.hint).font(short ? .subheadline : .callout).opacity(0.92).fixedSize(horizontal: false, vertical: true)
            Text(question.ask).font(.headline).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
            if question.options.allSatisfy({ $0.ne.isEmpty }) { rows } else { words }
            if question.skip != nil || question.none != nil { others }
            if question.canType { field }
        }
    }
    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(question.options) { o in
                Button { use(o.id) } label: { Text(o.en ?? "").font(.body.weight(.semibold)).frame(maxWidth: .infinity, minHeight: short ? 46 : 52, alignment: .leading).contentShape(.rect) }
                    .buttonStyle(.plain).overlay(alignment: .top) { Color.cream.opacity(0.28).frame(height: 0.5) }
            }
        }
    }
    /// Three to a row, or two with very large text.
    private var words: some View {
        let n = type.isAccessibilitySize ? 2 : 3, all = question.options, starts = Array(stride(from: 0, to: all.count, by: n))
        return VStack(spacing: 8) {
            ForEach(starts, id: \.self) { s in HStack(spacing: 8) { ForEach(all[s..<min(s + n, all.count)]) { o in word(o) } } }
        }
    }
    private func word(_ o: Naming) -> some View {
        let isNow = o.id == now
        return Button { use(o.id) } label: {
            VStack(spacing: 0) {
                Text(o.ne).font(.nepali(short ? 23 : 27)).lineLimit(1).minimumScaleFactor(0.6)
                Text(o.ro).font(.footnote).opacity(0.85).lineLimit(1)
                if let en = o.en { Text(en).font(.footnote).opacity(0.85).lineLimit(1).minimumScaleFactor(0.7) }
            }
            .padding(.horizontal, 10).padding(.vertical, 5).frame(maxWidth: .infinity, minHeight: 52)
            .background(.white.opacity(isNow ? 0.2 : 0.001), in: .rect(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.cream.opacity(isNow ? 1 : 0.45)))
        }
        .buttonStyle(.plain).accessibilityLabel([o.ro, o.en ?? ""].filter { !$0.isEmpty }.joined(separator: ", ")).accessibilityAddTraits(isNow ? .isSelected : [])
    }
    private var others: some View {
        HStack(spacing: 22) {
            if let t = question.skip { Button(t) { use(Asking.unsure) } }
            if let t = question.none { Button(t) { use(Asking.nobody) } }
        }.buttonStyle(.plain).font(.callout).frame(minHeight: 44)
    }
    private var field: some View {
        HStack(spacing: 8) {
            TextField("", text: $typed, prompt: Text("Another word, in any letters").foregroundStyle(Color.cream.opacity(0.75)))
                .textInputAutocapitalization(.words).autocorrectionDisabled().submitLabel(.done).onSubmit(save)
                .onChange(of: typed) { _, t in if t.count > 24 { typed = String(t.prefix(24)) } }
                .accessibilityLabel("Type another word")
            Button(action: save) { Image(systemName: "arrow.up").font(.body.weight(.semibold)).frame(width: 44, height: 44) }.disabled(own.isEmpty).accessibilityLabel("Use this word")
        }.frame(minHeight: 48)
    }
    private func save() { if !own.isEmpty { use(question.value(typed: own)) } }
}
