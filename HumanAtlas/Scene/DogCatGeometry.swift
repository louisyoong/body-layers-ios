import Foundation
import simd

/// Swift port of the schematic dog and cat from the Dog & Cat Atlas web page
/// (`index.html`). The animal stands with its head toward −x, like the whale and the
/// pigeon, so all atlases share the same camera presets.
///
/// The body is one smooth surface: ellipsoid "blobs" for the trunk, head, legs and tail
/// are blended together on a signed-distance grid (a smooth minimum), and a surface
/// net turns the grid into triangles. The coat pattern (tabby stripes or saddle and
/// white markings) is painted per vertex. Ears, eyes and organs are simple ovals and
/// tubes, exactly as in the three.js original.
enum DogCatGeometry {
    static let scale: Double = 0.29

    static func build(slug: String) -> [AnimalPartMesh] {
        let cat = slug == "domestic-cat"
        let c = MeshCollector()
        let sides = [-1.0, 1.0]

        // Head height, head x and the ground line.
        let h = cat ? 1.27 : 1.46, x = cat ? -1.99 : -2.15, l = cat ? -1.46 : -1.83

        // MARK: Coat (fused body surface)

        let field = DistanceField()
        field.blob(-0.47, 0.188, 0, 1.256, cat ? 0.682 : 0.792, 0.59, 0.134, 0.18)
        field.blob(0.48, 0.34, 0, 1.052, 0.546, 0.49, 0, 0.205)
        field.blob(1.146, 0.269, 0, 0.661, 0.637, 0.55, -0.2, 0.18)
        field.blob(-1.062, 0.156, 0, 0.624, 0.792, 0.588, -0.223, 0.178)
        field.blob(-1.511, 0.84, 0, 0.966, cat ? 0.463 : 0.511, 0.485, -0.94, 0.195)
        field.blob(x, h, 0, 0.58, 0.569, 0.537, 0, 0.14)
        field.blob(x - 0.18, h - 0.19, 0, 0.42, 0.33, 0.458)
        if !cat {
            // A dog's longer muzzle.
            field.blob(x - 0.535, h - 0.154, 0, 0.411, 0.237, 0.318, 0.07)
            field.blob(x - 0.473, h - 0.327, 0, 0.379, 0.135, 0.28, 0.065)
        }
        for s in sides {
            let z = s * 0.406, f = -1.126 + s * 0.159, b = 1.127 + s * 0.171
            field.blob(x - 0.417, h - 0.171, s * 0.153, cat ? 0.213 : 0.251, 0.184, 0.224)
            // Shoulder and haunch, then the upper and lower leg bones.
            field.blob(f, 0.013, z, 0.337, 0.637, 0.254, 0.232, 0.139)
            field.blob(b, -0.013, z, 0.429, 0.663, 0.272, -0.346, 0.139)
            field.limb(f + 0.093, -0.393, z, f - 0.022, l + 0.234, 0.183, 0.104)
            field.limb(f - 0.022, l + 0.244, z, f - 0.054, l, 0.108, 0.121)
            field.limb(b - 0.171, -0.397, z, b + 0.249, l + 0.593, 0.218, 0.112)
            field.limb(b + 0.249, l + 0.593, z, b + 0.098, l, 0.114, 0.094)
            // Paws with three toes each.
            for a in [f - 0.054, b + 0.098] {
                field.blob(a - 0.061, l, z, 0.211, 0.145, 0.167, 0.11, 0.074)
                for i in -1...1 {
                    let d = Double(i)
                    field.blob(a - 0.215 + 0.035 * abs(d), l - 0.044, z + d * 0.103, 0.137, 0.097, 0.076, 0, 0.024)
                }
            }
        }
        let tail: [V3] = cat
            ? [V3(1.43, 0.482, 0), V3(1.94, 0.746, 0), V3(2.161, 1.903, 0), V3(2.57, 2.17, 0.04), V3(2.91, 1.868, 0.097)]
            : [V3(1.441, 0.523, 0), V3(2.16, 0.274, 0), V3(2.759, 0.486, 0), V3(3.12, 0.965, 0.106)]
        for i in 0...60 {
            let t = Double(i) / 60
            let v = curvePoint(tail, t)
            let r = cat ? 0.126 - 0.035 * t : 0.172 - 0.138 * t * t
            field.blob(v.x, v.y, v.z, r, r, r, 0, 0.029)
        }

        let coat = Coat(cat: cat, x: x, h: h, l: l)
        // Smooth away the grid's faint terracing, then shade the fur: creases
        // (under the neck, between the legs) darken, as in real light.
        let surface = field.surface(smoothing: 4)
        c.add("Coat", surface.vertices, surface.refs, surface.faces) { p in
            coat.color(at: p) * (0.62 + 0.38 * field.occlusion(at: p))
        }

        // MARK: Ears

        for s in sides {
            if cat {
                // Upright triangular ears: the pointed ovals are pinched toward the tip
                // and lean outward.
                let pinch: (V3) -> V3 = { p in V3(p.x * (1 - 1.67 * p.y), p.y, p.z * (1 - 1.64 * p.y) + s * p.y * 0.37) }
                c.shape("Ears", x + 0.046, h + 0.435, s * 0.361, 0.16, 0.386, 0.197, rz: 0.13, "#78685f", deform: pinch)
                // The pink lining is a thin shell set into the front of the ear.
                c.shape("Ears", x - 0.05, h + 0.44, s * 0.37, 0.07, 0.29, 0.15, rz: 0.13, "#d48c85", deform: pinch)
            } else {
                // Floppy ears hanging beside the head.
                c.shape("Ears", x + 0.164, h - 0.041, s * 0.482, 0.271, 0.485, 0.146, rx: -s * 0.228, rz: 0.286, "#542f22")
            }
        }

        // MARK: Face

        let ex = x - 0.452, ez = 0.286
        for s in sides {
            // Eye: dark rim, iris, pupil and two catchlights.
            let layers: [(Double, Double, Double, Double, Double, Double, String)] = [
                (0, 0, 0, 0.074, 0.118, 0.127, "#20171a"),
                (0.032, 0, 0.033, 0.057, 0.1, 0.104, cat ? "#5dbea6" : "#ac6023"),
                (0.057, 0.003, 0.058, 0.048, 0.088, cat ? 0.049 : 0.079, "#100f16"),
                (0.082, 0.049, 0.082, 0.026, 0.026, 0.026, "#ffffff"),
                (0.066, -0.038, 0.106, 0.011, 0.011, 0.011, "#ffefda"),
            ]
            for (a, b, cz, r, v, d, color) in layers {
                c.shape("Face", ex - a, h + 0.061 + b, s * (ez + cz), r, v, d, ry: s * 0.74, color)
            }
            // The line from the nose down to the corner of the mouth.
            let n = x - (cat ? 0.621 : 0.917)
            c.line("Face", 0.012, "#392321", [n, h - 0.183, s * 0.021], [n + 0.054, h - 0.267, s * 0.219], [x - 0.451, h - 0.288, s * 0.315])
            if cat {
                for i in -1...1 {
                    let d = Double(i)
                    c.line("Face", 0.004, "#fff6df",
                           [x - 0.536, h - 0.159 + d * 0.045, s * 0.302],
                           [x - 0.66, h - 0.167 + d * 0.079, s * 0.536],
                           [x - 0.746, h - 0.244 + d * 0.146, s * 0.839])
                }
            }
        }
        c.shape("Face", x - (cat ? 0.62 : 0.921), h - 0.117, 0, 0.089, 0.086, cat ? 0.12 : 0.17, cat ? "#bb6268" : "#241f22")

        // MARK: Organs

        let brain = "#fbb29e"
        for s in sides {
            c.shape("Brain", x + 0.05, h + 0.126, s * 0.11, 0.297, 0.215, 0.157, rz: 0.09, brain)
            for i in -2...2 {
                let d = Double(i)
                c.shape("Brain", x + 0.05 + d * 0.09, h + 0.14, s * 0.21, 0.071, 0.148 - 0.014 * d * d, 0.057, rz: -0.26, brain)
            }
            // Cerebellum.
            c.shape("Brain", x + 0.294, h + 0.008, s * 0.069, 0.128, 0.122, 0.1, brain)
        }

        c.line("Spinal cord", 0.048, "#ffd6a3", [x + 0.264, h, 0], [-1.41, 0.924, 0], [-0.93, 0.856, 0], [0.56, cat ? 0.73 : 0.83, 0], [1.55, 0.676, 0])

        let trachea = "#6cdae6"
        c.line("Trachea", 0.064, trachea, [x - 0.167, h - 0.28, 0], [-1.79, h - 0.45, 0], [-1.38, 0.395, 0], [-0.975, 0.314, 0])
        for s in sides {
            c.line("Trachea", 0.044, trachea, [-0.975, 0.314, 0], [-0.78, 0.32, s * 0.12], [-0.582, 0.29, s * 0.31])
        }

        let lungs = "#f1879a"
        for s in sides {
            c.shape("Lungs", -0.746, 0.449, s * 0.254, 0.619, 0.256, 0.225, rz: 0.026, lungs)
            c.shape("Lungs", -0.455, 0.224, s * 0.293, 0.315, 0.412, 0.219, rz: 0.28, lungs, tip: -0.18)
            c.shape("Lungs", -1.087, 0.269, s * 0.26, 0.264, 0.261, 0.194, rz: 0.22, lungs)
        }

        let heart = "#e62e46"
        c.shape("Heart", -0.886, -0.024, 0.082, 0.362, 0.283, 0.273, rz: -1.04, heart, tip: 0.36)
        for s in sides {
            c.shape("Heart", -0.954, 0.153, 0.08 + s * 0.128, 0.169, 0.128, 0.15, heart)
            c.line("Heart", 0.018, "#ffb495", [-1, 0.098, 0.08 + s * 0.223], [-0.88, -0.04, 0.08 + s * 0.268], [-0.816, -0.204, 0.08 + s * 0.173])
        }
        // Aorta, arching back along the spine.
        c.line("Heart", 0.049, "#b82639", [-0.907, 0.122, 0], [-0.959, 0.548, 0], [-0.682, 0.707, 0], [0.73, 0.65, 0], [1.439, 0.497, 0])

        c.line("Esophagus", 0.048, "#ffba75", [x - 0.33, h - 0.192, 0], [x + 0.065, h - 0.223, -0.09], [-1.381, 0.6, -0.115], [-0.344, 0.46, -0.07], [0.18, 0.287, 0.163])

        for s in sides {
            for i in 0..<3 {
                let d = Double(i)
                c.shape("Liver", -0.044 + d * 0.052, 0.26 - d * 0.12, s * (0.09 + d * 0.075), 0.23, 0.41 - d * 0.08, 0.155, rz: 0.313, "#aa384b", tip: -0.16)
            }
        }

        // The stomach is a tube whose radius swells and narrows along its length.
        c.sweep("Stomach", "#f69583", [
            [0.124, 0.336, 0.19, 0.061], [0.29, 0.319, 0.25, 0.203], [0.414, 0.186, 0.26, 0.231],
            [0.368, -0.013, 0.167, 0.136], [0.287, -0.011, -0.18, 0.072],
        ])

        c.shape("Spleen", 0.52, 0.2, 0.29, 0.1, 0.27, 0.06, rz: 0.32, "#ab659b")

        for s in sides {
            c.shape("Kidneys", 0.718 + s * (cat ? 0.065 : 0.146), 0.488, s * 0.271, 0.227, 0.128, 0.136, rz: -0.116, "#bc596a")
        }

        // Small intestine: from the stomach into a long coil of loops.
        var coil: [[Double]] = [[0.29, -0.011, -0.18], [0.533, 0.029, -0.266]]
        for i in 0...80 {
            let a = Double(i) * .pi / 10
            coil.append([0.617 + Double(i) * 0.0072 + 0.051 * sin(a), 0.023 + 0.201 * cos(a), 0.265 * sin(a)])
        }
        c.line("Small intestine", 0.066, "#f8b582", coil)

        c.line("Large intestine", 0.084, "#c78065", [1.19, 0.219, 0], [1, 0.275, -0.281], [0.668, 0.255, -0.228], [0.648, 0.276, 0.192], [1.15, 0.29, 0.27], [1.576, 0.239, 0])

        c.shape("Urinary bladder", 1.339, -0.069, 0, 0.209, 0.148, 0.147, rz: 0.176, "#f3d264", tip: 0.31)

        return c.finish(scale: scale)
    }

    /// A point on the uniform Catmull–Rom curve through `points`, at `t` in 0…1.
    static func curvePoint(_ points: [V3], _ t: Double) -> V3 {
        let count = points.count
        let u = max(0, min(Double(count - 1) - 1e-7, t * Double(count - 1)))
        let i = Int(u.rounded(.down)), f = u - Double(i)
        return WhaleGeometry.catmull(points[max(0, i - 1)], points[i], points[min(count - 1, i + 1)], points[min(count - 1, i + 2)], f)
    }
}

// MARK: - Signed-distance body

/// A 209 × 154 × 57 grid (0.033 apart) of distances to the body surface. Each blob is
/// merged in with a smooth minimum, so neighbouring shapes melt into one another
/// instead of meeting at a crease. Shared by the dog, cat and horse.
final class DistanceField {
    static let step = 0.033
    static let nx = 209, ny = 154, nz = 57
    // Grid index of the world origin.
    static let ox = 105, oy = 70, oz = 28

    private(set) var values: [Float]

    init() {
        values = [Float](repeating: 2, count: Self.nx * Self.ny * Self.nz)
    }

    /// An ellipsoid with radii (A, B, C), rotated by `r` about z, blended in with
    /// smoothing radius `k`.
    func blob(_ a: Double, _ b: Double, _ c: Double, _ A: Double, _ B: Double, _ C: Double, _ r: Double = 0, _ k: Double = 0.105) {
        let step = Self.step, nx = Self.nx, ny = Self.ny, plane = nx * ny
        let co = cos(r), si = sin(r)
        let R = hypot(A * co, B * si) + k, S = hypot(A * si, B * co) + k
        let m = min(A, B, C)
        let z0 = max(0, Int(floor((c - C - k) / step + Double(Self.oz))))
        let z1 = min(Double(Self.nz - 1), (c + C + k) / step + Double(Self.oz))
        let j0 = max(0, Int(floor((b - S) / step + Double(Self.oy))))
        let j1 = min(Double(ny - 1), (b + S) / step + Double(Self.oy))
        let i0 = max(0, Int(floor((a - R) / step + Double(Self.ox))))
        let i1 = min(Double(nx - 1), (a + R) / step + Double(Self.ox))
        guard z1 >= Double(z0), j1 >= Double(j0), i1 >= Double(i0) else { return }
        let zEnd = Int(floor(z1)), jEnd = Int(floor(j1)), iEnd = Int(floor(i1))
        guard zEnd >= z0, jEnd >= j0, iEnd >= i0 else { return }
        let ik = 1 / (4 * k)

        values.withUnsafeMutableBufferPointer { f in
            for z in z0...zEnd {
                let w = Double(z - Self.oz) * step - c
                for j in j0...jEnd {
                    let v = Double(j - Self.oy) * step - b
                    for i in i0...iEnd {
                        let u = Double(i - Self.ox) * step - a
                        let t = i + nx * j + plane * z
                        let p = (u * co + v * si) / A, q = (v * co - u * si) / B, s = w / C
                        let d = ((p * p + q * q + s * s).squareRoot() - 1) * m
                        let old = Double(f[t])
                        let blend = max(0, k - abs(old - d))
                        f[t] = Float(min(old, d) - blend * blend * ik)
                    }
                }
            }
        }
    }

    /// A tapering cylinder from (a, b) to (c, d) at depth z: a row of small spheres
    /// whose radius runs from r to q.
    func limb(_ a: Double, _ b: Double, _ z: Double, _ c: Double, _ d: Double, _ r: Double, _ q: Double) {
        let n = Int(ceil(hypot(c - a, d - b) / 0.07))
        for i in 0...n {
            let t = Double(i) / Double(n)
            let radius = r + (q - r) * t
            blob(a + (c - a) * t, b + (d - b) * t, z, radius, radius, radius, 0, 0.034)
        }
    }

    /// Extracts the zero surface as a surface net: one vertex per grid cell the surface
    /// passes through (at the average of its edge crossings) and a quad for every grid
    /// edge it crosses. `refs` are points just inside the surface, used to orient faces.
    /// The distance field at any point, interpolated between grid samples.
    func sample(_ p: V3) -> Double {
        let gx = p.x / Self.step + Double(Self.ox), gy = p.y / Self.step + Double(Self.oy), gz = p.z / Self.step + Double(Self.oz)
        let i = Int(floor(gx)), j = Int(floor(gy)), k = Int(floor(gz))
        guard i >= 0, j >= 0, k >= 0, i < Self.nx - 1, j < Self.ny - 1, k < Self.nz - 1 else { return 2 }
        let fx = gx - Double(i), fy = gy - Double(j), fz = gz - Double(k)
        let plane = Self.nx * Self.ny
        func v(_ a: Int, _ b: Int, _ c: Int) -> Double { Double(values[(i + a) + Self.nx * (j + b) + plane * (k + c)]) }
        func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
        let x00 = lerp(v(0, 0, 0), v(1, 0, 0), fx), x10 = lerp(v(0, 1, 0), v(1, 1, 0), fx)
        let x01 = lerp(v(0, 0, 1), v(1, 0, 1), fx), x11 = lerp(v(0, 1, 1), v(1, 1, 1), fx)
        return lerp(lerp(x00, x10, fy), lerp(x01, x11, fy), fz)
    }

    /// How open the surface is at `p`, from 0 (deep in a crease) to 1 (fully open):
    /// steps outward along the field's gradient and checks whether other parts of the
    /// body are nearer than the step itself.
    func occlusion(at p: V3) -> Double {
        let e = Self.step
        var n = V3(sample(p + V3(e, 0, 0)) - sample(p - V3(e, 0, 0)),
                   sample(p + V3(0, e, 0)) - sample(p - V3(0, e, 0)),
                   sample(p + V3(0, 0, e)) - sample(p - V3(0, 0, e)))
        let len = simd_length(n)
        guard len > 1e-9 else { return 1 }
        n /= len
        var open = 0.0, weight = 0.0
        for (d, w) in [(0.07, 1.0), (0.14, 0.7), (0.24, 0.5), (0.36, 0.3)] {
            open += w * max(0, min(1, sample(p + n * d) / d))
            weight += w
        }
        return open / weight
    }

    /// The zero surface (see `surface()`), relaxed by `smoothing` rounds of Taubin
    /// smoothing, which evens out the grid's terracing without shrinking the body.
    func surface(smoothing: Int) -> (vertices: [V3], refs: [V3], faces: [Int]) {
        var (vertices, refs, faces) = surface()
        guard smoothing > 0 else { return (vertices, refs, faces) }
        var neighbours = [Set<Int>](repeating: [], count: vertices.count)
        for f in stride(from: 0, to: faces.count, by: 3) {
            let a = faces[f], b = faces[f + 1], c = faces[f + 2]
            neighbours[a].formUnion([b, c]); neighbours[b].formUnion([a, c]); neighbours[c].formUnion([a, b])
        }
        let lists = neighbours.map(Array.init)
        let inward = zip(vertices, refs).map { $0 - $1 }
        for _ in 0..<smoothing {
            for factor in [0.5, -0.53] {
                let current = vertices
                for i in vertices.indices where !lists[i].isEmpty {
                    var mean = V3.zero
                    for j in lists[i] { mean += current[j] }
                    mean /= Double(lists[i].count)
                    vertices[i] = current[i] + factor * (mean - current[i])
                }
            }
        }
        refs = zip(vertices, inward).map { $0 - $1 }
        return (vertices, refs, faces)
    }

    func surface() -> (vertices: [V3], refs: [V3], faces: [Int]) {
        let nx = Self.nx, ny = Self.ny, nz = Self.nz, plane = nx * ny, step = Self.step
        let offsets = [0, 1, nx, nx + 1, plane, plane + 1, plane + nx, plane + nx + 1]
        let steps = [1, nx, plane]
        var ids = [Int32](repeating: 0, count: values.count)
        var vertices: [V3] = [], refs: [V3] = [], faces: [Int] = []

        values.withUnsafeBufferPointer { f in
            for k in 1..<(nz - 1) {
                for j in 1..<(ny - 1) {
                    for i in 1..<(nx - 1) {
                        let t = i + j * nx + k * plane
                        var mask = 0
                        for q in 0..<8 where f[t + offsets[q]] < 0 { mask |= 1 << q }
                        if mask == 0 || mask == 255 { continue }

                        var sum = V3.zero, num = 0.0
                        for q in 0..<8 {
                            for d in 0..<3 where q & (1 << d) == 0 {
                                let a = f[t + offsets[q]], b = f[t + offsets[q] + steps[d]]
                                if (a < 0) == (b < 0) { continue }
                                let cross = Double(a / (a - b))
                                sum += V3(Double(q & 1) + (d == 0 ? cross : 0),
                                          Double((q >> 1) & 1) + (d == 1 ? cross : 0),
                                          Double(q >> 2) + (d == 2 ? cross : 0))
                                num += 1
                            }
                        }
                        let id = vertices.count
                        ids[t] = Int32(id)
                        let local = sum / num
                        let p = V3(Double(i - Self.ox) + local.x, Double(j - Self.oy) + local.y, Double(k - Self.oz) + local.z) * step
                        vertices.append(p)

                        // The field grows outward, so step against its gradient to get inside.
                        var g = V3(Double(f[t + 1] - f[t - 1]), Double(f[t + nx] - f[t - nx]), Double(f[t + plane] - f[t - plane]))
                        let gl = simd_length(g)
                        g = gl > 1e-9 ? g / gl : V3(0, 1, 0)
                        refs.append(p - g * 0.02)

                        for d in 0..<3 where (f[t] < 0) != (f[t + steps[d]] < 0) {
                            var e1 = steps[(d + 1) % 3], e2 = steps[(d + 2) % 3]
                            if f[t] > 0 { swap(&e1, &e2) }
                            faces += [id, Int(ids[t - e1]), Int(ids[t - e1 - e2]), id, Int(ids[t - e1 - e2]), Int(ids[t - e2])]
                        }
                    }
                }
            }
        }
        return (vertices, refs, faces)
    }
}

// MARK: - Coat pattern

/// Paints the fur: a tan dog with a dark saddle and eye patch, or a grey tabby cat
/// with wavy stripes, a dark cap and a ringed tail; both with a white chest, belly,
/// paws and muzzle. Mirrors the web page's `paint`.
private struct Coat {
    let cat: Bool
    let x: Double, h: Double, l: Double

    func color(at p: V3) -> V3 {
        let a = p.x, b = p.y, c = p.z
        let tan = WhaleGeometry.rgb(cat ? "#bcb0a2" : "#dc8839")
        let ink = WhaleGeometry.rgb(cat ? "#4b4242" : "#492e28")
        let milk = WhaleGeometry.rgb("#ffefd8")
        let u = a - x, v = b - h, w = abs(c)
        let noise = 0.014 * sin(81 * a + 33 * b) * cos(72 * c)
        var col = tan
        func blend(_ color: V3, _ d: Double, _ k: Double = 0.043) {
            col = simd_mix(col, color, V3(repeating: smoothstep(d + noise, -k, k)))
        }
        if cat {
            blend(ink, 0.12 * cos(17 * a + 2 * sin(5 * b) + w * 3) + b * 0.136 - 0.153, 0.104)
            if b > 0.92 && a < -1.54 { blend(ink, 0.125 * cos(23 * c + u * 5) + v * 0.32 - 0.136) }
            if a > 1.76 { blend(ink, 0.22 * cos(17 * (a + b)) - 0.04, 0.14) }
        } else {
            let sa = (a - 0.29) / 1.39, sb = (b - 0.91) / 0.719
            blend(ink, 0.76 - sa * sa - sb * sb, 0.152)
            if u < 0.36 && v > -0.45 { blend(ink, 0.209 - hypot(u + 0.32, v - 0.028), 0.12) }
        }
        // Soft countershading and a fine fur grain, so the coat isn't flat plastic.
        col *= 1.04 - 0.1 * smoothstep(b, 0.1, 0.95)
        let grain1: Double = sin(97 * a + 41 * b + 13 * sin(29 * c))
        let grain2: Double = sin(63 * b - 37 * a + 71 * c)
        col *= 1 + 0.035 * grain1 * grain2
        blend(milk, max(
            l + 0.281 - b + 0.061 * sin(a * 10),
            min(-0.14 - b, 0.95 - abs(a + 0.606)),
            min(-a - 1.172 - 0.626 * b, 0.99 - b),
            min(-u - 0.297, -v - 0.064),
            min(-u - 0.29, 0.064 - w - 0.074 * v),
            a - 2.86
        ))
        return col
    }

    private func smoothstep(_ x: Double, _ lo: Double, _ hi: Double) -> Double {
        if x <= lo { return 0 }
        if x >= hi { return 1 }
        let t = (x - lo) / (hi - lo)
        return t * t * (3 - 2 * t)
    }
}

// MARK: - Primitives

/// Shared by the dog, cat and horse, whose web pages use the same three.js helpers.
extension MeshCollector {
    /// The web page's `oval`: a unit sphere stretched to radii (a, b, d), with `tip`
    /// tapering its y/z cross-section along x, an optional local `deform`, then rotated
    /// (three.js XYZ Euler order: z first, then y, then x) and moved to (x, y, z).
    func shape(_ name: String, _ x: Double, _ y: Double, _ z: Double, _ a: Double, _ b: Double, _ d: Double,
               rx: Double = 0, ry: Double = 0, rz: Double = 0, _ color: String, tip: Double = 0,
               deform: ((V3) -> V3)? = nil) {
        let cols = 44, rows = 30
        let cx = cos(rx), sx = sin(rx), cy = cos(ry), sy = sin(ry), cz = cos(rz), sz = sin(rz)
        let center = V3(x, y, z)
        func place(_ p: V3) -> V3 {
            let q = deform?(p) ?? p
            let r1 = V3(q.x * cz - q.y * sz, q.x * sz + q.y * cz, q.z)
            let r2 = V3(r1.x * cy + r1.z * sy, r1.y, -r1.x * sy + r1.z * cy)
            let r3 = V3(r2.x, r2.y * cx - r2.z * sx, r2.y * sx + r2.z * cx)
            return center + r3
        }
        var vs: [V3] = [], refs: [V3] = [], fs: [Int] = []
        vs.reserveCapacity((cols + 1) * (rows + 1))
        for j in 0...rows {
            let p = Double.pi * Double(j) / Double(rows)
            for i in 0...cols {
                let t = 2 * Double.pi * Double(i) / Double(cols)
                let u = -cos(t) * sin(p), v = cos(p), w = sin(t) * sin(p)
                let taper = 1 - tip * u
                let local = V3(a * u, b * v * taper, d * w * taper)
                vs.append(place(local))
                // A shrunken copy of the same shape lies inside it, even when deformed.
                refs.append(place(local * 0.3))
            }
        }
        for j in 0..<rows {
            for i in 0..<cols {
                let k = j * (cols + 1) + i, n = k + cols + 1
                fs += [k, n, k + 1, n, n + 1, k + 1]
            }
        }
        let rgb = WhaleGeometry.rgb(color)
        add(name, vs, refs, fs) { _ in rgb }
    }

    /// The web page's `line`: a tube of constant radius through the given points.
    func line(_ name: String, _ radius: Double, _ color: String, _ points: [Double]...) {
        line(name, radius, color, points)
    }

    func line(_ name: String, _ radius: Double, _ color: String, _ points: [[Double]]) {
        tube(name, points.map { V3($0[0], $0[1], $0[2]) }, radius: { _ in radius }, color: color, segments: points.count * 10, sides: 12)
    }

    /// The web page's `sweep`: a tube through rows of [x, y, z, radius], its radius
    /// interpolated between the rows.
    func sweep(_ name: String, _ color: String, _ rows: [[Double]]) {
        let radii = rows.map { $0[3] }
        let last = Double(radii.count - 1)
        tube(name, rows.map { V3($0[0], $0[1], $0[2]) }, radius: { t in
            let u = max(0, min(last, t * last))
            let i = min(radii.count - 2, Int(u.rounded(.down)))
            return radii[i] + (radii[i + 1] - radii[i]) * (u - Double(i))
        }, color: color, segments: rows.count * 8, sides: 24)
    }
}
