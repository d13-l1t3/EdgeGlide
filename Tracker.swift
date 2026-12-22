import Foundation

struct Vec { var x: Double; var y: Double; var len: Double { hypot(x, y) } }
struct Touch { var id: Int32; var pos: Vec }   // мм, начало координат слева внизу

/// Решает, должен ли курсор ехать дальше. Не зависит от системы, поэтому легко тестируется.
final class Tracker {
    let width, height: Double
    var edge = 7.0                 // ширина полосы у края, мм
    let settle = 0.06              // сколько палец должен стоять, с
    let still = 0.4                // сдвиг за это время, который ещё считаем остановкой, мм
    let minTravel = 5.0            // путь, по которому определяем направление, мм
    let memory = 0.6               // насколько давним может быть этот путь, с
    let release = 1.5              // сдвиг пальца, который прекращает доводку, мм

    private struct Finger {
        var samples: [(t: Double, p: Vec)] = []
        var armed = false          // палец побывал вне полосы
        var glide: (anchor: Vec, dir: Vec)?
    }
    private var fingers: [Int32: Finger] = [:]
    private var lastButton = false
    private var lastCount = 0

    init(width: Double, height: Double) { self.width = width; self.height = height }

    /// Единичный вектор доводки (y вверх) или nil.
    func frame(t: Double, touches: [Touch], button: Bool) -> Vec? {
        // Клик или смена числа пальцев: старое движение больше не считается.
        if button != lastButton || touches.count != lastCount {
            for k in fingers.keys { fingers[k]!.samples = []; fingers[k]!.glide = nil }
        }
        lastButton = button
        lastCount = touches.count
        let ids = Set(touches.map(\.id))
        fingers = fingers.filter { ids.contains($0.key) }

        var result: Vec?
        for touch in touches {
            var f = fingers[touch.id] ?? Finger()
            f.samples.append((t, touch.pos))
            f.samples.removeAll { t - $0.t > memory }
            if normals(touch.pos).isEmpty { f.armed = true }
            // Доводим, только пока тачпад нажат: перетаскивание или выделение.
            if button { update(&f, t, touch.pos) } else { f.glide = nil }
            fingers[touch.id] = f
            if let g = f.glide { result = g.dir }
        }
        return result
    }

    private func update(_ f: inout Finger, _ t: Double, _ p: Vec) {
        if let g = f.glide {
            if dist(p, g.anchor) <= release { return }
            f.glide = nil
        }
        let edges = normals(p)
        guard f.armed, !edges.isEmpty,
              let old = f.samples.last(where: { t - $0.t >= settle }), dist(p, old.p) < still,
              let from = f.samples.last(where: { dist(p, $0.p) >= minTravel }) else { return }
        let d = dist(p, from.p)
        let dir = Vec(x: (p.x - from.p.x) / d, y: (p.y - from.p.y) / d)
        // Доводим, только если палец действительно ехал к этому краю.
        if edges.contains(where: { $0.x * dir.x + $0.y * dir.y > 0.35 }) { f.glide = (p, dir) }
    }

    private func normals(_ p: Vec) -> [Vec] {
        var n: [Vec] = []
        if p.x < edge { n.append(Vec(x: -1, y: 0)) }
        if p.x > width - edge { n.append(Vec(x: 1, y: 0)) }
        if p.y < edge { n.append(Vec(x: 0, y: -1)) }
        if p.y > height - edge { n.append(Vec(x: 0, y: 1)) }
        return n
    }
    private func dist(_ a: Vec, _ b: Vec) -> Double { hypot(a.x - b.x, a.y - b.y) }
}
