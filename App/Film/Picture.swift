import MetalKit
import NepaliCore

/// One picture of the film: a photo with a strip below it that holds the speaking mouth, the closed eyes and the depth.
struct Picture: @unchecked Sendable {
    struct Info: Decodable, Sendable { var size: [Float], mouth: [Float]?, eyes: [Float]?, depth: [Float]?, focus: [Float]? }
    let info: Info, texture: MTLTexture

    static let all: [String: Info] = {
        guard let u = Bundle.main.url(forResource: "film", withExtension: "json"), let d = try? Data(contentsOf: u) else { return [:] }
        return (try? JSONDecoder().decode([String: Info].self, from: d)) ?? [:]
    }()

    /// Covers the window with the picture and keeps its focus in view: where it starts, and how much of it shows.
    static func fit(_ i: Info, width: Float, height: Float, zoom: Float = 1) -> SIMD4<Float> {
        let a = width / height, b = i.size[0] / i.size[1], w = (a > b ? 1 : a / b) / zoom, h = (a > b ? b / a : 1) / zoom, f = i.focus ?? [0.6, 0.4]
        let y = f.count > 2 ? f[2] : f[1] - h * 0.42
        return [max(0, min(1 - w, f[0] - w * 0.56)), max(0, min(1 - h, y)), w, h]
    }
}

/// The two inks a picture is printed in before it turns real, and the ground behind it.
struct Inks: Equatable, Sendable {
    var paper: UInt32, ink: UInt32, tone: UInt32
    static let street = Inks(paper: 0x16050B, ink: 0xE8405A, tone: 0x4A101C)
    static let house = Inks(paper: 0x04191A, ink: 0x7FD9B4, tone: 0x0A3230)
    static let sky = Inks(paper: 0x0B1030, ink: 0xF7BDCB, tone: 0x1A2458)
    static let covers = ["taxi": street, "dinner": house, "intro": sky, "clinic": Inks(paper: 0x0C1519, ink: 0xBCD6E0, tone: 0x1A1416), "tea": Inks(paper: 0x1B0F04, ink: 0xF2AC45, tone: 0x1A1416), "third": Inks(paper: 0x180A1E, ink: 0xF2A78F, tone: 0x1A1416)]
}

/// Where we are. `street` and `kitchen` have people, the rest are places.
enum Place: Equatable {
    case arrive, sky, street(driver: Int), ride, house, kitchen, table, line(man: Bool)
    var inks: Inks { switch self { case .arrive, .street, .ride: .street; case .house, .kitchen, .table, .line: .house; case .sky: .sky } }
    /// How someone stands when nothing else is said.
    var resting: Pose { switch self { case .kitchen, .line: .rest; default: .wait } }
    func picture(_ p: Pose) -> String {
        switch self {
        case .arrive: "arrive"; case .sky: "sky"; case .ride: "ride"; case .house: "house"
        case .street(let d): ["a", "b", "c"][min(2, max(0, d))] + "-" + p.rawValue
        case .kitchen: "k-" + p.rawValue
        case .table: "me-phone"
        case .line(let man): { let n = (man ? "f-" : "v-") + p.rawValue; return Picture.all[n] == nil ? (man ? "f-glad" : "v-glad") : n }()
        }
    }
    var pictures: [String] {
        switch self {
        case .street: [Pose.wait, .open, .shrug, .away, .lean, .call, .door].map(picture)
        case .table, .line: ["me-phone"] + [Pose.rest, .ask, .glad, .laugh, .ear].map(picture)
        case .house, .kitchen: ["house"] + [Pose.rest, .ask, .glad, .serve, .lean].map(Place.kitchen.picture)
        default: [picture(.wait)]
        }
    }
}
