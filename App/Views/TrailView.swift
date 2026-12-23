import SwiftUI

struct TrailView: View {
    @Environment(AppModel.self) private var app
    @State private var info: Int?
    var body: some View {
        let cur = min(app.progress.stop, app.course.stops.count - 1)
        GeometryReader { g in
            let k = g.size.width / 390
            ScrollViewReader { r in
                ScrollView(showsIndicators: false) {
                    ZStack(alignment: .topLeading) {
                        Image("trail").resizable().frame(width: g.size.width, height: 1700 * k).accessibilityHidden(true)
                        ForEach(app.course.stops.indices, id: \.self) { i in stop(i, cur, k) }
                        Color.clear.frame(width: 1, height: 1).id("cur").offset(y: 0).position(x: 1, y: app.course.stops[cur].y * k)
                    }.frame(width: g.size.width, height: 1700 * k).padding(.bottom, 330)
                }.ignoresSafeArea(edges: .top).background(Color(red: 0.247, green: 0.541, blue: 0.306))
                .onAppear { r.scrollTo("cur", anchor: UnitPoint(x: 0, y: 0.4)) }.onChange(of: cur) { withAnimation(.smooth(duration: 1.2)) { r.scrollTo("cur", anchor: UnitPoint(x: 0, y: 0.4)) } }
            }
        }
        .overlay(alignment: .top) {
            HStack {
                HStack(alignment: .firstTextBaseline, spacing: 4) { Text(app.progress.metres, format: .number).font(.anek(25, .heavy)).contentTransition(.numericText()); Text("m").font(.anek(16, .bold)) }.padding(.horizontal, 18).padding(.vertical, 6).glassEffect(.regular, in: .capsule).accessibilityElement(children: .combine)
                Spacer()
                Text("Day \(max(1, app.progress.days.count)) on the trail").font(.anek(16, .bold)).padding(.horizontal, 18).padding(.vertical, 10).glassEffect(.regular, in: .capsule)
            }.foregroundStyle(Color.ink).padding(.horizontal, 14)
        }
        .overlay(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(cur == 0 ? "Your first stop, Kathmandu" : "Next up in \(app.course.stops[cur].name)").font(.anek(16)).foregroundStyle(Color.soft)
                    Text(app.scene(cur)).font(.anek(24, .heavy, relativeTo: .title2)).foregroundStyle(Color.ink)
                }
                Button("Start") { cur == 0 ? (app.cover = .lesson) : (info = cur) }.buttonStyle(.big).padding(.bottom, 4)
            }.padding(16).background(Color.ground, in: .rect(cornerRadius: 26)).padding(.horizontal, 14).padding(.bottom, 12)
        }
        .sheet(item: Binding { info.map { Pick(i: $0) } } set: { info = $0?.i }) { p in
            VStack(alignment: .leading, spacing: 14) {
                Text(app.course.stops[p.i].name).font(.anek(30, .heavy, relativeTo: .title))
                Text("\(app.scene(p.i)). \(app.course.stops[p.i].metres.formatted()) metres up.").font(.anek(18))
                Text("This stop isn't written yet. You can order tea again, or practise with the camera.").font(.anek(17)).foregroundStyle(Color.soft)
                Button("Order tea again") { info = nil; app.cover = .lesson }.buttonStyle(.big)
            }.padding(24).frame(maxWidth: .infinity, alignment: .leading).presentationDetents([.height(300)]).presentationBackground(Color.ground)
        }
    }
    private struct Pick: Identifiable { let i: Int; var id: Int { i } }

    private func stop(_ i: Int, _ cur: Int, _ k: CGFloat) -> some View {
        let s = app.course.stops[i], right = s.x > 195, done = i < cur, now = i == cur
        return ZStack {
            Button { i == 0 ? (app.cover = .lesson) : (info = i) } label: {
                Image(systemName: done ? "checkmark" : now ? "bubble.left.fill" : "lock.fill").font(.system(size: 17, weight: .bold)).foregroundStyle(done || now ? .white : Color(white: 0.4))
                    .frame(width: now ? 54 : 42, height: now ? 54 : 42).background(done ? Color(red: 0.11, green: 0.48, blue: 0.28) : now ? .crimson : .white, in: .circle)
                    .overlay { Circle().strokeBorder(done || now ? .white : Color(white: 0.6), lineWidth: 5) }.frame(width: 64, height: 64).contentShape(.circle)
            }.buttonStyle(.plain).accessibilityLabel("\(s.name), \(s.metres) metres, \(app.scene(i))\(done ? ", done" : now ? "" : ", locked")").position(x: s.x * k, y: s.y * k)
            VStack(alignment: right ? .trailing : .leading, spacing: 0) { Text(s.name).font(.anek(16, .bold)); Text("\(s.metres.formatted()) m").font(.anek(14)) }
                .foregroundStyle(Color(red: 0.08, green: 0.1, blue: 0.2)).padding(.horizontal, 11).padding(.vertical, 4).background(.white, in: .rect(cornerRadius: 12))
                .frame(width: 170, alignment: right ? .trailing : .leading).position(x: s.x * k + (right ? -122 : 122), y: s.y * k).accessibilityHidden(true).allowsHitTesting(false)
        }
    }
}
