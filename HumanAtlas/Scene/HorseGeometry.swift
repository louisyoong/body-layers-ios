import Foundation
import simd

/// Swift port of the schematic bay horse from the Horse Atlas web page
/// (`horse.html`). Like the dog and cat, the horse stands with its head toward −x,
/// and its body is one smooth signed-distance surface (`DistanceField`) with the coat
/// painted per vertex. Ears, eyes, nostrils, hooves, mane, tail and organs are ovals,
/// tubes and cylinders, exactly as in the three.js original.
enum HorseGeometry {
    static let scale: Double = 0.29

    static func build(slug: String) -> [AnimalPartMesh] {
        let c = MeshCollector()
        let sides = [-1.0, 1.0]

        // MARK: Coat (fused body surface)

        let field = DistanceField()
        // Barrel, loin, hindquarters and chest.
        field.blob(-0.25, 0.41, 0, 1.51, 0.77, 0.646, 0.04, 0.18)
        field.blob(0.71, 0.49, 0, 1.03, 0.625, 0.54, 0.13, 0.18)
        field.blob(1.27, 0.57, 0, 0.746, 0.729, 0.606, -0.17, 0.154)
        field.blob(-1.07, 0.524, 0, 0.681, 0.833, 0.568, -0.23, 0.18)
        // Neck, then the head tapering to the muzzle.
        field.blob(-1.495, 1.214, 0, 1.168, 0.461, 0.417, -0.976, 0.19)
        field.blob(-1.778, 1.576, 0, 0.86, 0.358, 0.349, -1.114, 0.15)
        field.blob(-2.123, 1.89, 0, 0.463, 0.412, 0.356, 0.61)
        field.blob(-2.492, 1.619, 0, 0.677, 0.239, 0.248, 0.729)
        field.blob(-2.897, 1.253, 0, 0.263, 0.217, 0.242, 0.56)

        var hoofSpots: [(x: Double, z: Double)] = []
        for s in sides {
            let z = s * 0.388, f = -1.145 + s * 0.121, b = 1.263 + s * 0.116
            // Shoulder, haunch, forearm and gaskin muscles.
            field.blob(f, 0.391, z, 0.341, 0.686, 0.267, -0.361, 0.087)
            field.blob(b, 0.336, z, 0.475, 0.771, 0.296, -0.37, 0.091)
            field.blob(f + 0.088, 0.662, z, 0.208, 0.493, 0.188, -0.48, 0.078)
            field.blob(b + 0.202, 0.471, z, 0.251, 0.566, 0.209, 0.183, 0.082)
            // Knee and hock joints, then the leg bones between them.
            field.blob(f - 0.044, -0.929, z, 0.115, 0.148, 0.107)
            field.blob(b + 0.284, -0.914, z, 0.122, 0.156, 0.108)
            field.limb(f + 0.045, -0.062, z, f - 0.044, -0.929, 0.176, 0.094)
            field.limb(f - 0.044, -0.929, z, f - 0.003, -1.745, 0.077, 0.07)
            field.limb(b - 0.207, -0.19, z, b + 0.284, -0.914, 0.21, 0.098)
            field.limb(b + 0.284, -0.914, z, b + 0.21, -1.74, 0.089, 0.071)
            // Fetlock and pastern down to the hoof.
            for a in [f, b + 0.21] {
                field.blob(a, -1.744, z, 0.109, 0.126, 0.107)
                field.limb(a, -1.75, z, a - 0.089, -1.96, 0.083, 0.086)
                hoofSpots.append((a - 0.114, z))
            }
        }

        let surface = field.surface()
        c.add("Coat", surface.vertices, surface.refs, surface.faces) { HorseCoat.color(at: $0) }

        // MARK: Hooves

        for spot in hoofSpots {
            c.hoof(V3(spot.x, -2.018, spot.z))
        }

        // MARK: Ears

        for s in sides {
            // Pointed ovals pinched toward the tip and leaning outward.
            let pinch: (V3) -> V3 = { p in V3(p.x * (1 - 2.12 * p.y), p.y, p.z * (1 - 2.1 * p.y) + s * p.y * 0.31) }
            c.shape("Ears", -2.103, 2.374, s * 0.174, 0.116, 0.282, 0.088, rz: 0.27, "#401e1d", deform: pinch)
            c.shape("Ears", -2.158, 2.408, s * 0.201, 0.073, 0.207, 0.062, rz: 0.27, "#a36551", deform: pinch)
        }

        // MARK: Eyes & nostrils

        for s in sides {
            // Eye: dark lid, brown iris, pupil, catchlight and the line of the lid.
            c.shape("Face", -2.365, 1.987, s * 0.281, 0.105, 0.075, 0.054, rz: 0.164, "#321919")
            c.shape("Face", -2.381, 1.988, s * 0.311, 0.073, 0.048, 0.046, rz: 0.172, "#663419")
            c.shape("Face", -2.391, 1.996, s * 0.333, 0.061, 0.039, 0.03, rz: 0.139, "#130e10")
            c.shape("Face", -2.403, 2.008, s * 0.361, 0.014, 0.013, 0.009, "#ffffff")
            c.line("Face", 0.012, "#22151a", [-2.461, 1.98, s * 0.298], [-2.384, 2.046, s * 0.33], [-2.305, 2.026, s * 0.332])
            // Nostril and the line of the mouth.
            c.shape("Face", -2.99, 1.298, s * 0.205, 0.092, 0.059, 0.031, rz: 0.73, "#543330")
            c.shape("Face", -2.995, 1.299, s * 0.223, 0.078, 0.039, 0.019, rz: 0.78, "#130e11")
            c.line("Face", 0.009, "#211113", [-3.102, 1.134, s * 0.064], [-2.972, 1.125, s * 0.189], [-2.796, 1.161, s * 0.212], [-2.72, 1.205, s * 0.201])
        }

        // MARK: Mane & tail

        // Tapered locks, from the same seeded random numbers as the web page so the
        // mane falls the same way.
        var seed = 73
        func rand() -> Double {
            seed = seed * 16807 % 2_147_483_647
            return Double(seed) / 2_147_483_647
        }
        let lockColors = ["#20161a", "#2f1e20", "#180f15", "#3e2826", "#281923"]
        func lock(_ i: Int, _ rows: [[Double]]) {
            c.taperedTube("Mane", lockColors[i % 5], rows)
        }
        // The mane follows the crest and drapes down the right side of the neck.
        for i in 0..<64 {
            let u = Double(i) / 63
            let x = -2.071 + 1.22 * u, y = 2.257 - 0.96 * u + 0.074 * sin(6 * u)
            let q = rand()
            let d = 0.22 + 0.25 * q + 0.14 * sin(3 * u)
            let z = 0.315 + 0.09 * u + 0.048 * rand()
            lock(i, [[x, y - 0.061, 0, 0.062], [x + 0.042, y + 0.082, 0.104, 0.064], [x + 0.158, y + 0.019, 0.264, 0.05],
                     [x + 0.251, y - 0.165, z, 0.039], [x + 0.271 + 0.066 * q, y - 0.303, z + 0.03, 0.024],
                     [x + 0.341 + 0.113 * q, y - d, z + 0.022, 0.001]])
        }
        // Forelock, falling forward between the ears.
        for i in 0..<19 {
            let z = (rand() - 0.5) * 0.27
            let tipX = -2.56 - rand() * 0.085
            let tipY = 2.061 - rand() * 0.115
            lock(i, [[-2.109, 2.241, z, 0.049], [-2.248, 2.335, z, 0.044], [-2.41, 2.246, z + 0.067, 0.035], [tipX, tipY, z + 0.168, 0.001]])
        }
        // Tail.
        for i in 0..<48 {
            let q = rand() - 0.5, z = (rand() - 0.5) * 0.324
            let tipY = -1.746 + 0.324 * rand()
            lock(i, [[1.736, 0.945, z, 0.064], [2.094 + 0.131 * q, 0.744, z, 0.076], [2.242 + 0.231 * q, 0.03, z, 0.069],
                     [2.315 + 0.292 * q, -0.659, z * 1.27, 0.061], [2.596 + 0.396 * q, -1.27 + 0.082 * q, z * 1.35, 0.037],
                     [2.676 + 0.44 * q, tipY, z * 1.56, 0.001]])
        }

        // MARK: Organs

        for s in sides {
            c.shape("Brain", -2.143, 2.045, s * 0.079, 0.233, 0.163, 0.125, rz: 0.21, "#f3a491")
        }

        c.line("Spinal cord", 0.043, "#ffd698", [-1.98, 2.014, 0], [-1.625, 1.512, 0], [-1.175, 1.139, 0], [0.161, 1.076, 0], [1.66, 0.973, 0])

        let trachea = "#63d8ed"
        c.line("Trachea", 0.078, trachea, [-2.195, 1.65, 0], [-1.987, 1.358, 0], [-1.449, 0.622, 0], [-0.912, 0.542, 0])
        for s in sides {
            c.line("Trachea", 0.046, trachea, [-0.912, 0.542, 0], [-0.637, 0.546, s * 0.246])
        }

        let lungs = "#f08291"
        for s in sides {
            c.shape("Lungs", -0.526, 0.71, s * 0.265, 0.781, 0.292, 0.232, rz: 0.109, lungs, tip: -0.24)
            c.shape("Lungs", -0.533, 0.435, s * 0.301, 0.436, 0.271, 0.231, rz: 0.389, lungs)
        }

        let heart = "#da2c43"
        c.shape("Heart", -0.907, 0.179, 0.058, 0.39, 0.309, 0.298, rz: -1.128, heart, tip: 0.34)
        for s in sides {
            c.shape("Heart", -1.034, 0.337, s * 0.14, 0.164, 0.14, 0.15, heart)
            c.line("Heart", 0.016, "#ffada1", [-1.026, 0.249, s * 0.245 + 0.058], [-0.906, 0.154, s * 0.292 + 0.058], [-0.832, 0.025, s * 0.229 + 0.058])
        }
        // Aorta, arching back along the spine.
        c.line("Heart", 0.062, "#ba2436", [-0.992, 0.352, 0], [-0.965, 0.812, 0], [-0.331, 0.917, 0], [1.417, 0.824, 0])

        c.line("Esophagus", 0.048, "#f6b770", [-2.663, 1.423, 0], [-2.112, 1.769, 0.088], [-1.438, 0.844, 0.145], [-0.82, 0.73, 0.135], [0.171, 0.566, 0.218])

        c.shape("Liver", -0.066, 0.411, -0.243, 0.269, 0.465, 0.253, rz: 0.217, "#a33d47")
        c.shape("Liver", -0.165, 0.265, 0.114, 0.186, 0.331, 0.199, rz: 0.352, "#a33d47")

        c.shape("Stomach", 0.249, 0.516, 0.254, 0.32, 0.212, 0.197, rz: -0.29, "#ea9386")

        c.shape("Spleen", 0.537, 0.533, 0.417, 0.119, 0.377, 0.078, rz: -0.51, "#975797", tip: -0.35)

        for s in sides {
            c.shape("Kidneys", 0.57 + s * 0.236, 0.871, s * 0.21, 0.192, 0.114, 0.126, rz: -0.06, "#ae5262")
        }

        // Small intestine: a long coil of loops in the middle of the abdomen.
        var coil: [[Double]] = []
        for i in 0...80 {
            let u = Double(i) * 0.376
            coil.append([0.39 + Double(i) * 0.009, 0.422 + 0.155 * cos(u), 0.097 + 0.177 * sin(u)])
        }
        c.line("Small intestine", 0.062, "#fab681", coil)

        // The cecum is a pouch whose radius swells and narrows along its length.
        c.sweep("Cecum", "#d48660", [
            [1.262, 0.69, -0.239, 0.01], [1.123, 0.581, -0.285, 0.201], [1.026, 0.226, -0.301, 0.177],
            [0.647, 0.079, -0.243, 0.129], [0.023, -0.107, -0.15, 0.01],
        ])

        c.line("Large colon", 0.112, "#c87972",
               [1.026, 0.099, -0.179], [0.001, -0.179, -0.243], [-0.21, -0.158, 0], [0.035, -0.136, 0.279], [1.029, 0.047, 0.293],
               [1.138, 0.261, 0.272], [0.132, 0.163, 0.349], [0.017, 0.215, 0.034], [0.359, 0.321, -0.213], [0.859, 0.456, -0.149])

        c.line("Small colon", 0.061, "#e39983",
               [0.825, 0.494, -0.163], [0.636, 0.688, 0.084], [1.131, 0.654, 0.154], [0.889, 0.568, 0.214], [1.496, 0.554, 0], [1.829, 0.477, 0])

        c.shape("Urinary bladder", 1.416, 0.232, 0, 0.235, 0.132, 0.144, rz: 0.14, "#f1c269")

        return c.finish(scale: scale)
    }
}

// MARK: - Coat pattern

/// Paints a bay coat: reddish-brown body shading darker toward the topline, black
/// lower legs, muzzle and eye patches, a white blaze down the face and white socks on
/// two diagonal legs. Mirrors the web page's `paint`. three.js mixes these colors in
/// linear space, so this does too before converting back to sRGB.
private enum HorseCoat {
    private static func linear(_ hex: String) -> V3 {
        let c = WhaleGeometry.rgb(hex)
        return V3(pow(c.x, 2.2), pow(c.y, 2.2), pow(c.z, 2.2))
    }

    private static let bay = linear("#bb5523")
    private static let liver = linear("#552321")
    private static let black = linear("#24171a")
    private static let milk = linear("#ffedda")

    static func color(at p: V3) -> V3 {
        let a = p.x, b = p.y, c = p.z
        func mark(_ x: Double, _ y: Double, _ r: Double, _ t: Double) -> Double {
            exp(-(pow((a - x) / r, 2) + pow((b - y) / t, 2)))
        }
        var col = bay
        func blend(_ color: V3, _ amount: Double) { col += (color - col) * amount }

        blend(liver, 0.69 * smoothstep(b, 0.66, 1.45))
        blend(black, 0.78 * mark(-2.37, 1.99, 0.174, 0.129) + 0.45 * mark(-2.08, 2.289, 0.37, 0.183))
        // Muscle highlights over the hindquarters, shoulder, neck and cheek, plus a
        // faint hair-grain noise.
        var shade: Double = 0.79 + 0.28 * sin(4 * b - 1.3 * a)
        shade += 0.58 * mark(1.47, 0.673, 0.53, 0.43) + 0.57 * mark(-1.22, 0.389, 0.34, 0.67)
        shade += 0.39 * mark(-1.62, 1.31, 0.31, 0.62) + 0.36 * mark(-2.276, 1.75, 0.29, 0.18)
        shade += 0.037 * sin(a * 126 + c * 146) * cos(b * 159)
        col *= shade
        blend(black, smoothstep(-b, 0.19, 1.04))
        if a < -2.5 { blend(black, smoothstep(-a, 2.655, 3.08)) }
        if a < -2.315 && b > 1.05 {
            let spots: Double = 0.083 * mark(-2.474, 2.145, 0.122, 0.137) + 0.036 * mark(-3.02, 1.49, 0.13, 0.128)
            let blaze: Double = 0.047 + spots - abs(c + 0.012 * sin(14 * b))
            blend(milk, smoothstep(blaze, -0.016, 0.015))
        }
        if (a > 0) == (c > 0) { blend(milk, smoothstep(-b + 0.043 * cos(a * 14), 1.46, 1.51)) }

        let clamped = simd_clamp(col, V3(repeating: 0), V3(repeating: 1))
        return V3(pow(clamped.x, 1 / 2.2), pow(clamped.y, 1 / 2.2), pow(clamped.z, 1 / 2.2))
    }

    private static func smoothstep(_ x: Double, _ lo: Double, _ hi: Double) -> Double {
        if x <= lo { return 0 }
        if x >= hi { return 1 }
        let t = (x - lo) / (hi - lo)
        return t * t * (3 - 2 * t)
    }
}

// MARK: - Primitives

private extension MeshCollector {
    /// The web page's hoof: a cylinder narrowing from 0.151 at the ground to 0.104 at
    /// the top, 0.187 tall, stretched 1.24× front to back and tipped 0.137 rad about z.
    func hoof(_ center: V3) {
        let sides = 32, top = 0.104, bottom = 0.151, half = 0.187 / 2
        let tilt = 0.137, ct = cos(tilt), st = sin(tilt)
        func place(_ p: V3) -> V3 {
            let q = V3(p.x * 1.24, p.y, p.z)
            return center + V3(q.x * ct - q.y * st, q.x * st + q.y * ct, q.z)
        }
        var vs: [V3] = [], fs: [Int] = []
        // Side wall: a bottom and a top ring.
        for (y, r) in [(-half, bottom), (half, top)] {
            for i in 0...sides {
                let t = 2 * Double.pi * Double(i) / Double(sides)
                vs.append(place(V3(r * cos(t), y, r * sin(t))))
            }
        }
        for i in 0..<sides {
            let a = i, b = i + sides + 1
            fs += [a, a + 1, b, b, a + 1, b + 1]
        }
        // Flat caps, each its own ring so their normals stay flat.
        for (y, r) in [(-half, bottom), (half, top)] {
            let mid = vs.count
            vs.append(place(V3(0, y, 0)))
            for i in 0...sides {
                let t = 2 * Double.pi * Double(i) / Double(sides)
                vs.append(place(V3(r * cos(t), y, r * sin(t))))
            }
            for i in 0..<sides { fs += [mid, mid + 1 + i, mid + 2 + i] }
        }
        // Every face points away from the hoof's middle (it's convex).
        let rgb = WhaleGeometry.rgb("#392f2d")
        add("Hooves", vs, Array(repeating: center, count: vs.count), fs) { _ in rgb }
    }

    /// A mane or tail lock: like `sweep`, but with 8 sides instead of 24. The 131
    /// locks are thin enough that it looks the same, with a third of the triangles.
    func taperedTube(_ name: String, _ color: String, _ rows: [[Double]]) {
        let radii = rows.map { $0[3] }
        let last = Double(radii.count - 1)
        tube(name, rows.map { V3($0[0], $0[1], $0[2]) }, radius: { t in
            let u = max(0, min(last, t * last))
            let i = min(radii.count - 2, Int(u.rounded(.down)))
            return radii[i] + (radii[i + 1] - radii[i]) * (u - Double(i))
        }, color: color, segments: rows.count * 8, sides: 8)
    }
}
