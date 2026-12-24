import NepaliCore
import SwiftUI

@main
struct NepaliBhashaApp: App {
    @State private var store = Store()
    var body: some Scene { WindowGroup { YourNepali().environment(store) } }
}
