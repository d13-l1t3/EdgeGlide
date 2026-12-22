import Foundation

/// Обёртка над закрытым MultitouchSupport.framework.
private typealias FrameCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int32, Double, Int32) -> Int32
private typealias CreateList = @convention(c) () -> Unmanaged<CFArray>?
private typealias Register = @convention(c) (UnsafeMutableRawPointer, FrameCallback) -> Void
private typealias Start = @convention(c) (UnsafeMutableRawPointer, Int32) -> Int32
private typealias Stop = @convention(c) (UnsafeMutableRawPointer) -> Int32
private typealias Family = @convention(c) (UnsafeMutableRawPointer, UnsafeMutablePointer<Int32>) -> Int32
private typealias Dimensions = @convention(c) (UnsafeMutableRawPointer, UnsafeMutablePointer<Int32>, UnsafeMutablePointer<Int32>) -> Int32

struct RawTouch { var id: Int32; var x: Double; var y: Double }   // 0...1

final class Trackpads {
    static let shared = Trackpads()
    /// Вызывается в главном потоке.
    var onFrame: ((UnsafeMutableRawPointer, [RawTouch]) -> Void)?
    private(set) var sizes: [UnsafeMutableRawPointer: (w: Double, h: Double)] = [:]
    private var list: CFArray?     // держит устройства живыми
    private let lib = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW)

    private func sym<T>(_ name: String, _: T.Type) -> T? {
        guard let lib, let p = dlsym(lib, name) else { return nil }
        return unsafeBitCast(p, to: T.self)
    }

    /// Подключает все тачпады, возвращает их число. Повторный вызов переподключает.
    @discardableResult func start() -> Int {
        guard let create = sym("MTDeviceCreateList", CreateList.self),
              let register = sym("MTRegisterContactFrameCallback", Register.self),
              let unregister = sym("MTUnregisterContactFrameCallback", Register.self),
              let start = sym("MTDeviceStart", Start.self),
              let stop = sym("MTDeviceStop", Stop.self),
              let family = sym("MTDeviceGetFamilyID", Family.self),
              let dims = sym("MTDeviceGetSensorSurfaceDimensions", Dimensions.self) else { return 0 }
        for d in sizes.keys { unregister(d, frameCallback); _ = stop(d) }
        sizes = [:]
        list = create()?.takeRetainedValue()
        guard let list else { return 0 }
        for i in 0..<CFArrayGetCount(list) {
            guard let c = CFArrayGetValueAtIndex(list, i) else { continue }
            let d = UnsafeMutableRawPointer(mutating: c)
            var fam: Int32 = 0, w: Int32 = 0, h: Int32 = 0
            _ = family(d, &fam)
            if fam == 112 || fam == 113 { continue }       // Magic Mouse
            _ = dims(d, &w, &h)
            guard w > 5000, h > 3000 else { continue }     // Touch Bar и прочее
            sizes[d] = (Double(w) / 100, Double(h) / 100)
            register(d, frameCallback)
            _ = start(d, 0)
        }
        return sizes.count
    }
}

private let frameCallback: FrameCallback = { device, data, count, _, _ in
    guard let device else { return 0 }
    var touches: [RawTouch] = []
    if let data {
        for i in 0..<Int(count) {
            let p = data + i * 96                          // размер структуры касания
            let state = p.load(fromByteOffset: 20, as: Int32.self)
            guard state == 4 || state == 5 else { continue } // палец на поверхности
            touches.append(RawTouch(id: p.load(fromByteOffset: 16, as: Int32.self),
                                    x: Double(p.load(fromByteOffset: 32, as: Float.self)),
                                    y: Double(p.load(fromByteOffset: 36, as: Float.self))))
        }
    }
    DispatchQueue.main.async { Trackpads.shared.onFrame?(device, touches) }
    return 0
}
