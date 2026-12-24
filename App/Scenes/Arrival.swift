import SwiftUI

/// The first screen of all. It asks one thing and gets out of the way.
struct Arrival: View {
    let begin: (_ knowsSome: Bool) -> Void
    @State private var reel = Reel()
    var body: some View {
        GeometryReader { g in
            let paper = Color(hex: Inks.street.paper), short = g.size.height < 640
            ZStack(alignment: .bottom) {
                paper.ignoresSafeArea()
                VStack(spacing: 0) { FilmView(reel: reel).frame(height: (g.size.height + g.safeAreaInsets.top + g.safeAreaInsets.bottom) * (short ? 0.58 : 0.64)).mask(LinearGradient(stops: [.init(color: .black, location: 0.8), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom)); Spacer(minLength: 0) }.ignoresSafeArea().accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 12) {
                    Text("You land in Kathmandu tonight.").font(short ? .title.weight(.bold) : .largeTitle.weight(.bold)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                    Text("A taxi driver is waiting, and he'll ask for too much. How much Nepali do you have?").fixedSize(horizontal: false, vertical: true)
                    Button("None yet") { begin(false) }.buttonStyle(BigButton()).padding(.top, 4)
                    Button("Some") { begin(true) }.buttonStyle(BigButton(quiet: true))
                    Text("Turn your sound on. The voices and the people are computer-made.").font(.footnote).opacity(0.8).frame(maxWidth: .infinity).multilineTextAlignment(.center)
                }
                .padding(.horizontal, 22).padding(.top, 70).padding(.bottom, 10).background(LinearGradient(stops: [.init(color: paper.opacity(0), location: 0), .init(color: paper, location: 0.24)], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
            }
        }
        .foregroundStyle(Color.cream).preferredColorScheme(.dark).onAppear { reel.cut(to: .arrive); Player.shared.setting(.street) }
    }
}
