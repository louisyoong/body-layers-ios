import Foundation

/// Field-guide content for one species, shared by every animal atlas.
struct FieldNotes {
    struct Stat: Hashable {
        let label: String
        let value: String
    }

    struct Section: Hashable {
        let title: String
        let body: String
        var places: [String] = []
    }

    let classification: String
    let headline: String
    let description: String
    let stats: [Stat]
    let fact: String
    let sections: [Section]
    let sourceLabel: String
    let sourceURL: URL
    let credit: String
    var imageFile: String?
    var mirrorImage = false
}

/// One species in an animal atlas, plus its field notes.
struct AnimalSpecies: Identifiable {
    let slug: String
    let name: String
    let latin: String
    /// Short group label for the species chips, e.g. "BALEEN" or "PIGEON".
    let type: String
    let notes: FieldNotes

    var id: String { slug }
}

/// Everything that differs between animal atlases (whales, birds, …). The view model,
/// the atlas screen and the parts sheet are shared and read their content from here,
/// so adding an animal means adding a kind, a catalog and a geometry builder.
struct AnimalAtlasKind: Identifiable {
    let id: String
    /// Top-bar title, e.g. "WHALE ATLAS".
    let title: String
    /// Group label before the latin name in the top bar, e.g. "WHALES".
    let group: String
    /// Header of the parts list in the layers sheet.
    let anatomyHeader: String
    let species: [AnimalSpecies]
    let parts: [BodySystem]
    /// Body-surface parts drawn see-through, with the opacity each fades to, so the
    /// organs inside stay visible.
    let exteriorOpacity: [String: Double]
    /// The part that stays put as the reference shell when the body is exploded.
    let shellId: String
    let build: @Sendable (_ slug: String) -> [AnimalPartMesh]

    func isExterior(_ id: String) -> Bool { exteriorOpacity[id] != nil }

    static let whales = AnimalAtlasKind(
        id: "whales",
        title: "WHALE ATLAS",
        group: "WHALES",
        anatomyHeader: "Whale anatomy",
        species: WhaleCatalog.all.map(\.animalSpecies),
        parts: WhaleCatalog.parts,
        exteriorOpacity: Dictionary(uniqueKeysWithValues: WhaleCatalog.exteriorIds.map { ($0, 0.16) }),
        shellId: "Skin",
        build: { WhaleGeometry.build(slug: $0) }
    )

    static let birds = AnimalAtlasKind(
        id: "birds",
        title: "BIRD ATLAS",
        group: "BIRDS",
        anatomyHeader: "Bird anatomy",
        species: BirdCatalog.all,
        parts: BirdCatalog.parts,
        // The folded wings lie over the organs in the side view, so they fade further.
        exteriorOpacity: ["Plumage": 0.2, "Tail": 0.2, "Wings": 0.06],
        shellId: "Plumage",
        build: { BirdGeometry.build(slug: $0) }
    )
}

extension WhaleSpecies {
    var animalSpecies: AnimalSpecies {
        AnimalSpecies(
            slug: slug,
            name: name,
            latin: latin,
            type: type.uppercased(),
            notes: FieldNotes(
                classification: classification,
                headline: headline,
                description: description,
                stats: [
                    .init(label: "MAX LENGTH", value: length),
                    .init(label: "DIET", value: diet),
                    .init(label: "RANGE", value: habitat),
                ],
                fact: fact,
                sections: [
                    .init(title: "Where they live", body: whereTheyLive, places: places),
                    .init(title: "Movement & behaviour", body: movement),
                    .init(title: "History", body: history),
                    .init(title: "Conservation", body: protection),
                ],
                sourceLabel: "NOAA Fisheries species profile",
                sourceURL: noaaURL,
                credit: "Illustration & species references: NOAA Fisheries. 3D whale is a simplified educational model.",
                imageFile: imageFile,
                // The source gray whale illustration faces the other way.
                mirrorImage: slug == "gray-whale"
            )
        )
    }
}

/// The rock pigeon from the Avian Atlas web page. Organ copy follows that page;
/// species facts follow the Cornell Lab of Ornithology's species guide.
enum BirdCatalog {
    static let parts: [BodySystem] = [
        BodySystem(id: "Plumage", name: "Body feathers", colorHex: "#91aebe", info: "Overlapping contour feathers streamline the body and trap a layer of warm air. The green and purple shimmer on the neck comes from the feathers' microscopic structure, not from pigment."),
        BodySystem(id: "Wings", name: "Wings", colorHex: "#9ab5cc", info: "Long primary feathers at the wingtip push the bird forward; the feathers closer to the body give lift. Inside, the wing has the same bones as a human arm, with the hand bones fused together."),
        BodySystem(id: "Tail", name: "Tail feathers", colorHex: "#506480", info: "The tail fans open to steer, brake and land, a little like flaps on an airplane wing."),
        BodySystem(id: "Eyes", name: "Eyes", colorHex: "#ffac38", info: "Eyes on the sides of the head give a very wide field of view to spot danger. Pigeons can also see ultraviolet light, which people cannot."),
        BodySystem(id: "Beak", name: "Beak & cere", colorHex: "#465568", info: "The beak is bone covered in keratin, the same material as your fingernails. Pigeons have no teeth. The pale bump at its base, the cere, covers the nostrils."),
        BodySystem(id: "Legs", name: "Legs & feet", colorHex: "#c87872", info: "Scaly legs end in four toes: three pointing forward and one back, for gripping perches and walking on the ground. The joint that looks like a backward knee is really the bird's ankle."),
        BodySystem(id: "Brain", name: "Brain", colorHex: "#ffac98", info: "Coordinates movement, balance and sensory processing. Large areas handle vision and the fine control needed for flight."),
        BodySystem(id: "Trachea", name: "Trachea", colorHex: "#78d9e5", info: "Carries air from the throat toward the lungs. Where it splits in two, a voice box called the syrinx makes the pigeon's coo."),
        BodySystem(id: "Lungs", name: "Lungs & air sacs", colorHex: "#f88e9f", info: "Exchange gases as air sacs move air through the rigid lungs. Unlike human lungs, which fill and empty like balloons, air flows through a bird's lungs in one direction, which supplies the oxygen flight needs."),
        BodySystem(id: "Heart", name: "Heart", colorHex: "#eb394c", info: "Four chambers keep oxygenated and deoxygenated blood separate, as in humans. A bird's heart is larger for its body size and beats much faster."),
        BodySystem(id: "Esophagus", name: "Esophagus", colorHex: "#db976b", info: "Moves swallowed food to the crop and glandular stomach."),
        BodySystem(id: "Crop", name: "Crop", colorHex: "#f7bb69", info: "Temporarily stores and softens food. Both pigeon parents produce crop milk from its lining to feed their chicks."),
        BodySystem(id: "Liver", name: "Liver", colorHex: "#a3394a", info: "Produces bile and processes absorbed nutrients."),
        BodySystem(id: "Proventriculus", name: "Proventriculus", colorHex: "#f3a479", info: "The glandular stomach. It releases acid and enzymes before food enters the gizzard."),
        BodySystem(id: "Gizzard", name: "Gizzard", colorHex: "#cf6281", info: "Muscular walls grind food, often with the help of swallowed grit. It does the job that teeth do for us."),
        BodySystem(id: "Kidneys", name: "Kidneys", colorHex: "#b372c8", info: "Filter blood and remove nitrogenous waste as urates: the white part of bird droppings."),
        BodySystem(id: "Intestines", name: "Intestines", colorHex: "#f19b78", info: "Absorb nutrients and water and carry remaining material toward the cloaca, the single opening birds use for waste and for laying eggs."),
    ]

    static let all: [AnimalSpecies] = [
        AnimalSpecies(
            slug: "rock-pigeon",
            name: "Rock pigeon",
            latin: "Columba livia",
            type: "PIGEON",
            notes: FieldNotes(
                classification: "BIRD / COLUMBIFORMES",
                headline: "A cliff bird that moved into our cities.",
                description: "Wild rock pigeons nest on sea cliffs and rocky gorges. People domesticated them thousands of years ago, and their descendants, the familiar city pigeons, now live in towns on every continent except Antarctica.",
                stats: [
                    .init(label: "LENGTH", value: "29–37 cm"),
                    .init(label: "DIET", value: "Seeds & grains"),
                    .init(label: "RANGE", value: "Worldwide"),
                ],
                fact: "Pigeons can drink by sucking water up like a straw. Most birds have to scoop water and tip their heads back to swallow.",
                sections: [
                    .init(
                        title: "Where they live",
                        body: "Wild rock pigeons are native to Europe, North Africa and western Asia. Feral pigeons treat buildings, bridges and ledges like the cliffs their ancestors nested on.",
                        places: ["Europe", "North Africa", "Western Asia", "Cities worldwide"]
                    ),
                    .init(title: "Finding the way home", body: "Homing pigeons can return to their loft from hundreds of kilometres away. Researchers think they combine the sun's position, Earth's magnetic field and familiar landmarks."),
                    .init(title: "Raising young", body: "Both parents feed their chicks crop milk, a nourishing secretion from the lining of the crop. Only a few birds do this; flamingos and some penguins are among the others."),
                    .init(title: "History", body: "People have kept pigeons for at least 5,000 years, for food and as messengers. Pigeons carried messages across battlefields in both World Wars."),
                    .init(title: "Conservation", body: "Rock pigeons are common and widespread, and are listed as Least Concern."),
                ],
                sourceLabel: "Cornell Lab: Rock Pigeon guide",
                sourceURL: URL(string: "https://www.allaboutbirds.org/guide/Rock_Pigeon")!,
                credit: "Species facts: Cornell Lab of Ornithology. 3D pigeon is a simplified educational model."
            )
        ),
    ]
}
