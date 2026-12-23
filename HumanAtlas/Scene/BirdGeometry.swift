import Foundation
import simd

/// Swift port of the schematic rock pigeon from the Avian Atlas web page
/// (`bird-atlas.html`). The bird stands upright with its head toward −x, matching the
/// whale frame, so both animals share the same camera presets. Every shape is an
/// "oval" (a stretched, optionally tapered sphere) or a tube through a few points,
/// exactly as in the three.js original, and is scaled down at the end to roughly the
/// human atlas's size.
enum BirdGeometry {
    static let scale: Double = 0.36

    static func build(slug: String) -> [AnimalPartMesh] {
        let c = MeshCollector()
        let sides = [-1.0, 1.0]

        // MARK: Exterior

        // Body, neck and head are one smooth surface: ellipsoids blended on a
        // signed-distance grid (as for the dog and cat), painted with the pigeon's
        // slate head, shimmering green-and-purple neck and blue-grey body.
        let field = DistanceField()
        field.blob(-0.3, 0.16, 0, 1.38, 0.98, 0.82, -0.24, 0.22)    // chest and breast
        field.blob(0.62, -0.08, 0, 1.18, 0.74, 0.64, -0.3, 0.24)    // belly and back
        field.blob(1.42, -0.36, 0, 0.72, 0.34, 0.36, -0.32, 0.2)    // rump, narrowing into the tail
        field.blob(-1.1, 0.86, 0, 0.84, 0.5, 0.48, -1.17, 0.26)     // neck
        field.blob(-1.55, 1.65, 0, 0.6, 0.53, 0.51, 0.16, 0.2)      // head
        field.blob(-1.88, 1.6, 0, 0.3, 0.27, 0.28, 0.25, 0.12)      // forehead, into the beak
        for s in sides {
            field.blob(0.18, -0.58, s * 0.3, 0.36, 0.3, 0.22, -0.3, 0.16) // thighs
        }
        let surface = field.surface()
        c.add("Plumage", surface.vertices, surface.refs, surface.faces) { plumageColor(at: $0) }

        // A fan of nine tail feathers, each grey with a dark band at the tip; the
        // outermost pair have pale outer edges.
        for j in -4...4 {
            let d = Double(j), outer = abs(j) == 4
            c.feather("Tail", 2.09, -0.53, d * 0.084, 1.01 - 0.014 * d * d, 0.12, 0.05, rz: -0.32, ry: -d * 0.055,
                      tip: 0.3, bend: 0.06) { u, _, w in
                var col = simd_mix(rgb("#71859c"), rgb("#5a6e88"), V3(repeating: smooth(u, -0.6, 0.4)))
                col = simd_mix(col, rgb("#202833"), V3(repeating: smooth(u, 0.52, 0.62)))
                if outer && w * d > 0 { col = simd_mix(col, rgb("#dfe6ec"), V3(repeating: smooth(u, 0.1, -0.4))) }
                return col
            }
        }

        // Folded wings: the wing itself, painted with the two black wing bars, then
        // eight primaries fading to dark tips and a row of secondaries.
        for s in sides {
            c.feather("Wings", 0.46, 0.1, s * 0.68, 1.48, 0.636, 0.28, rz: -0.34, tip: 0.36, detail: 3) { u, v, _ in
                var col = simd_mix(rgb("#b2c4d3"), rgb("#9bb0c2"), V3(repeating: smooth(u, -0.8, 0.5)))
                for centre in [0.02, 0.3] {
                    let bar = abs(u - centre - 0.22 * v)
                    col = simd_mix(col, rgb("#262d38"), V3(repeating: smooth(-bar, -0.1, -0.06) * smooth(v, 0.8, 0.2)))
                }
                return simd_mix(col, rgb("#3c4b5e"), V3(repeating: smooth(u, 0.55, 0.9)))
            }
            for i in 0..<6 {
                let d = Double(i)
                c.feather("Wings", 0.62 - d * 0.1, -0.12 - d * 0.04, s * (0.83 + 0.01 * d), 0.62, 0.15, 0.045,
                          rz: -0.36, tip: 0.3, bend: 0.04) { u, _, _ in
                    simd_mix(rgb("#9cb1c4"), rgb("#57677b"), V3(repeating: smooth(u, 0.2, 0.9)))
                }
            }
            for i in 0..<8 {
                let d = Double(i)
                c.feather("Wings", 1.21 - d * 0.08, 0.02 - d * 0.085, s * (0.755 + 0.016 * d), 1.09 - d * 0.055, 0.125, 0.04,
                          rz: -0.43 + d * 0.026, tip: 0.4, bend: 0.07) { u, _, _ in
                    simd_mix(rgb("#7d93aa"), rgb("#1f2630"), V3(repeating: smooth(u, -0.2, 0.75)))
                }
            }
        }

        // Eyes: dark rim, orange iris, pupil and a catchlight.
        for s in sides {
            for (r, z, color) in [(0.143, 0.47, "#243242"), (0.113, 0.50, "#ffac38"), (0.074, 0.54, "#09101a"), (0.022, 0.61, "#ffffff")] {
                let shine = r < 0.03
                c.oval("Eyes", -1.75 - (shine ? 0.022 : 0), 1.71 + (shine ? 0.027 : 0), s * z, r, r, r * 0.66, color)
            }
        }

        // Beak (upper and lower mandible) and the pale cere over the nostrils.
        c.oval("Beak", -2.19, 1.55, 0, 0.42, 0.128, 0.16, rz: 0.27, "#465568", tip: -0.73)
        c.oval("Beak", -2.13, 1.44, 0, 0.35, 0.065, 0.14, rz: 0.14, "#283744", tip: -0.75)
        c.oval("Beak", -2.06, 1.66, 0, 0.15, 0.085, 0.13, rz: 0.26, "#ece6da")

        // Legs, ankle joints and four toes each (three forward, one back).
        for s in sides {
            let z = s * 0.31, x = s * 0.14
            c.line("Legs", 0.059, "#c87872", [x, -0.64, z], [x + 0.23, -1.28, z], [x + 0.05, -1.94, z])
            c.oval("Legs", x + 0.23, -1.28, z, 0.083, 0.09, 0.08, "#d68476")
            for j in [-1, 0, 1, 2] {
                let back = j == 2
                let d = Double(j)
                c.line("Legs", 0.032, "#cf8379",
                       [x + 0.05, -1.92, z],
                       [x + (back ? 0.17 : -0.13), -2, z],
                       [x + (back ? 0.39 : -0.52 + 0.11 * abs(d)), -2.03, z + (back ? 0 : d * 0.23)])
            }
        }

        // MARK: Organs

        let brain = "#ffac98"
        for s in sides {
            c.oval("Brain", -1.43, 1.82, s * 0.13, 0.275, 0.205, 0.165, rz: 0.1, brain)
            c.oval("Brain", -1.23, 1.68, s * 0.07, 0.15, 0.14, 0.1, brain)
        }

        let trachea = "#78d9e5"
        c.line("Trachea", 0.052, trachea, [-1.92, 1.46, 0], [-1.58, 1.29, 0], [-1.42, 0.84, 0], [-1.14, 0.56, 0], [-0.67, 0.41, 0])
        for s in sides {
            c.line("Trachea", 0.034, trachea, [-0.67, 0.41, 0], [-0.49, 0.49, s * 0.14], [-0.24, 0.57, s * 0.3])
        }

        for s in sides {
            c.oval("Lungs", -0.065, 0.615, s * 0.295, 0.545, 0.244, 0.225, rz: -0.21, "#f88e9f", tip: 0.22)
            for i in 0..<6 {
                let d = Double(i)
                c.oval("Lungs", -0.4 + d * 0.135, 0.62 - d * 0.024, s * 0.429, 0.091, 0.16, 0.077, rz: -0.36, "#e88196")
            }
        }

        c.oval("Heart", -0.737, 0.039, 0, 0.436, 0.306, 0.325, rz: -0.98, "#eb394c", tip: 0.42)
        for s in sides {
            c.oval("Heart", -0.88, 0.27, s * 0.155, 0.17, 0.14, 0.15, rz: 0.1, "#af253e")
            c.line("Heart", 0.039, "#5067b6", [-0.87, 0.19, s * 0.19], [-0.71, 0.39, s * 0.13], [-0.34, 0.52, s * 0.29])
            c.line("Heart", 0.014, "#ffabb0", [-0.95, 0.19, s * 0.22], [-0.78, 0.1, s * 0.318], [-0.65, -0.12, s * 0.27], [-0.59, -0.25, s * 0.16])
        }
        c.line("Heart", 0.062, "#df3440", [-0.81, 0.17, 0], [-0.78, 0.566, 0], [-0.57, 0.68, 0], [0.18, 0.67, 0], [1.19, 0.134, 0])

        c.line("Esophagus", 0.061, "#db976b", [-1.99, 1.54, 0], [-1.51, 1.47, -0.1], [-1.13, 0.91, -0.17], [-1.13, 0.49, -0.2], [-0.55, 0.32, -0.13], [-0.03, 0.19, 0.07])

        for s in sides {
            c.oval("Crop", -1.228, 0.347, s * 0.226, 0.272, 0.296, 0.29, rz: 0.34, "#f7bb69")
            c.oval("Liver", -0.26, -0.326, s * 0.272, 0.492, 0.275, 0.24, rz: -0.5, "#a3394a", tip: 0.22)
        }

        c.oval("Proventriculus", 0.104, 0.149, 0.19, 0.35, 0.132, 0.14, rz: -0.38, "#f3a479")

        c.oval("Gizzard", 0.371, -0.169, 0.332, 0.38, 0.34, 0.25, rz: -0.51, "#cf6281")
        c.oval("Gizzard", 0.36, -0.16, 0.558, 0.203, 0.152, 0.036, rz: -0.51, "#f4b5a1")

        for s in sides {
            for i in 0..<3 {
                let d = Double(i)
                c.oval("Kidneys", 0.596 + d * 0.205, 0.385 - d * 0.102, s * 0.234, 0.174, 0.122, 0.125, rz: -0.49, "#b372c8")
            }
        }

        // Five back-and-forth loops of small intestine, then the short large intestine.
        var loops: [[Double]] = [[0.5, -0.27, 0.2], [0.32, -0.49, 0.13], [0.26, -0.68, 0]]
        for j in 0..<5 {
            for i in 0...12 {
                let t = Double(i) / 12
                loops.append([
                    0.44 + Double(j) * 0.158 - 0.063 * sin(t * .pi),
                    -0.652 + 0.47 * (j % 2 == 1 ? 1 - t : t) + 0.05 * sin(t * 6),
                    0.32 * sin(t * 6.28),
                ])
            }
        }
        loops += [[1.29, -0.315, 0], [1.41, -0.55, 0]]
        c.line("Intestines", 0.071, "#f19b78", loops)

        return c.finish(scale: scale)
    }

    // MARK: Plumage colours

    private static func rgb(_ hex: String) -> V3 { WhaleGeometry.rgb(hex) }

    /// 0 below `lo`, 1 above `hi`, smooth in between (either order).
    static func smooth(_ x: Double, _ lo: Double, _ hi: Double) -> Double {
        let t = max(0, min(1, (x - lo) / (hi - lo)))
        return t * t * (3 - 2 * t)
    }

    /// Slate head, iridescent neck (green on the sides, purple toward the throat and
    /// nape), blue-grey body with a paler back and rump and a darker vent.
    static func plumageColor(at p: V3) -> V3 {
        let x = p.x, y = p.y, z = abs(p.z)
        var col = simd_mix(rgb("#8ea3b7"), rgb("#a7b9c8"), V3(repeating: smooth(y, -0.6, 0.5)))
        col = simd_mix(col, rgb("#b9c8d4"), V3(repeating: smooth(x, 0.9, 1.6)))      // pale rump
        col = simd_mix(col, rgb("#6c8097"), V3(repeating: smooth(-y, 0.55, 0.85) * smooth(x, -0.1, 0.5))) // vent

        // Neck band: around the neck axis, between the head and the breast.
        let along = simd_dot(V3(x + 0.72, y - 0.26, 0), simd_normalize(V3(-0.78, 1.3, 0)))
        let neck = smooth(along, 0.05, 0.4) * smooth(-along, -1.3, -1.0)
        let shimmer = 0.5 + 0.5 * sin(z * 5.5 + along * 4 - 1.2)
        let iridescent = simd_mix(rgb("#3f9184"), rgb("#7c5c95"), V3(repeating: shimmer))
        col = simd_mix(col, iridescent, V3(repeating: neck))

        let head = simd_length(V3((x + 1.55) / 0.6, (y - 1.65) / 0.53, z / 0.51))
        return simd_mix(col, rgb("#667c95"), V3(repeating: smooth(head, 1.3, 0.98)))
    }
}

private extension MeshCollector {
    /// The web page's `oval`: a unit sphere stretched to radii (a, b, d), with `tip`
    /// tapering its y/z cross-section along x (an egg or a feather), then rotated about
    /// z by `rz`, about y by `ry` (three.js XYZ Euler order) and moved to (x, y, z).
    func oval(_ name: String, _ x: Double, _ y: Double, _ z: Double, _ a: Double, _ b: Double, _ d: Double,
              rz: Double = 0, _ color: String, tip: Double = 0, ry: Double = 0) {
        let cols = 44, rows = 30
        let cz = cos(rz), sz = sin(rz), cy = cos(ry), sy = sin(ry)
        let center = V3(x, y, z)
        var vs: [V3] = [], fs: [Int] = []
        vs.reserveCapacity((cols + 1) * (rows + 1))
        for j in 0...rows {
            let p = Double.pi * Double(j) / Double(rows)
            for i in 0...cols {
                let t = 2 * Double.pi * Double(i) / Double(cols)
                let u = -cos(t) * sin(p), v = cos(p), w = sin(t) * sin(p)
                let taper = 1 - tip * u
                let local = V3(a * u, b * v * taper, d * w * taper)
                let rotZ = V3(local.x * cz - local.y * sz, local.x * sz + local.y * cz, local.z)
                let rotY = V3(rotZ.x * cy + rotZ.z * sy, rotZ.y, -rotZ.x * sy + rotZ.z * cy)
                vs.append(center + rotY)
            }
        }
        for j in 0..<rows {
            for i in 0..<cols {
                let k = j * (cols + 1) + i, n = k + cols + 1
                fs += [k, n, k + 1, n, n + 1, k + 1]
            }
        }
        let rgb = WhaleGeometry.rgb(color)
        add(name, vs, Array(repeating: center, count: vs.count), fs) { _ in rgb }
    }

    /// A flattened, pointed oval painted by `paint(u, v, w)` in its own unit
    /// coordinates (u runs base → tip along x, v up, w out), with `bend` curving it
    /// downward toward the tip like a real feather.
    func feather(_ name: String, _ x: Double, _ y: Double, _ z: Double, _ a: Double, _ b: Double, _ d: Double,
                 rz: Double = 0, ry: Double = 0, tip: Double = 0, bend: Double = 0, detail: Int = 1,
                 paint: @escaping (Double, Double, Double) -> V3) {
        let cols = 44 * detail, rows = 30 * detail
        let cz = cos(rz), sz = sin(rz), cy = cos(ry), sy = sin(ry)
        let center = V3(x, y, z)
        func place(_ q: V3) -> V3 {
            let rotZ = V3(q.x * cz - q.y * sz, q.x * sz + q.y * cz, q.z)
            return center + V3(rotZ.x * cy + rotZ.z * sy, rotZ.y, -rotZ.x * sy + rotZ.z * cy)
        }
        var vs: [V3] = [], refs: [V3] = [], units: [V3] = [], fs: [Int] = []
        for j in 0...rows {
            let p = Double.pi * Double(j) / Double(rows)
            for i in 0...cols {
                let t = 2 * Double.pi * Double(i) / Double(cols)
                let u = -cos(t) * sin(p), v = cos(p), w = sin(t) * sin(p)
                let taper = 1 - tip * u
                let droop = -bend * a * u * u * (u > 0 ? 1 : 0.3)
                let local = V3(a * u, b * v * taper + droop, d * w * taper)
                vs.append(place(local))
                refs.append(place(V3(local.x * 0.3, droop + (local.y - droop) * 0.3, local.z * 0.3)))
                units.append(V3(u, v, w))
            }
        }
        for j in 0..<rows {
            for i in 0..<cols {
                let k = j * (cols + 1) + i, n = k + cols + 1
                fs += [k, n, k + 1, n, n + 1, k + 1]
            }
        }
        let colors = units.map { paint($0.x, $0.y, $0.z) }
        var index: [SIMD3<Int64>: Int] = [:]
        for (i, v) in vs.enumerated() { index[SIMD3<Int64>((v * 1e6).rounded(.toNearestOrAwayFromZero))] = i }
        add(name, vs, refs, fs) { colors[index[SIMD3<Int64>(($0 * 1e6).rounded(.toNearestOrAwayFromZero))] ?? 0] }
    }
    // `line` is shared with the dog, cat and horse (DogCatGeometry.swift).
}
