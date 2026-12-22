import Foundation
typealias P = (Double, Double)
/// Ведёт палец по точкам со скоростью 100 мм/с, затем держит его 0.3 с.
func run(_ path: [P], button: Bool = true, second: P? = nil, after: ((Tracker, Double, Vec) -> Vec?)? = nil) -> Vec? {
    let tr = Tracker(width: 122, height: 74)
    var t = 0.0, out: Vec?, p = Vec(x: path[0].0, y: path[0].1)
    func send() {
        var ts = [Touch(id: 1, pos: p)]
        if let s = second { ts.append(Touch(id: 2, pos: Vec(x: s.0, y: s.1))) }
        out = tr.frame(t: t, touches: ts, button: button); t += 0.008
    }
    send()
    for q in path.dropFirst() {
        let a = p, n = max(1, Int(hypot(q.0 - a.x, q.1 - a.y) / 0.8))
        for i in 1...n { let k = Double(i) / Double(n); p = Vec(x: a.x + (q.0 - a.x) * k, y: a.y + (q.1 - a.y) * k); send()
            if out != nil { print("FAIL доводка во время движения"); exit(1) } }
    }
    for _ in 0..<38 { send() }
    return after.map { $0(tr, t, p) } ?? out
}
var bad = 0
func check(_ name: String, _ ok: Bool) { print(ok ? "ok  " : "FAIL", name); if !ok { bad += 1 } }
let right: [P] = [(60, 37), (118, 37)]
check("вправо", (run(right)?.x ?? 0) > 0.99)
check("влево", (run([(60, 37), (3, 37)])?.x ?? 0) < -0.99)
check("вверх", (run([(60, 37), (60, 71)])?.y ?? 0) > 0.99)
check("вниз", (run([(60, 37), (60, 3)])?.y ?? 0) < -0.99)
let d = run([(80, 20), (118, 58)])
check("по диагонали", abs((d?.x ?? 0) - 0.707) < 0.02 && abs((d?.y ?? 0) - 0.707) < 0.02)
check("остановка в центре: нет", run([(20, 37), (70, 37)]) == nil)
check("палец лёг на край: нет", run([(118, 37)]) == nil)
check("вдоль края: нет", run([(110, 20), (118, 20), (118, 50)]) == nil)
check("без нажатия: нет", run(right, button: false) == nil)
check("два пальца (прокрутка): нет", run(right, button: false, second: (50, 30)) == nil)
check("перетаскивание двумя пальцами", run(right, second: (50, 10)) != nil)
check("палец убран: стоп", run(right) { tr, t, _ in tr.frame(t: t, touches: [], button: true) } == nil)
check("отпустил нажатие: стоп", run(right) { tr, t, p in tr.frame(t: t, touches: [Touch(id: 1, pos: p)], button: false) } == nil)
check("сдвиг от края: стоп", run(right) { tr, t, p in tr.frame(t: t, touches: [Touch(id: 1, pos: Vec(x: p.x - 2, y: p.y))], button: true) } == nil)
check("дрожание пальца: едет", run(right) { tr, t, p in tr.frame(t: t, touches: [Touch(id: 1, pos: Vec(x: p.x - 0.5, y: p.y))], button: true) } != nil)
exit(bad == 0 ? 0 : 1)
