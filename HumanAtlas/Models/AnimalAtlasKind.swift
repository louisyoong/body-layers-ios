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

    static let dogs = AnimalAtlasKind(
        id: "dogs",
        title: "DOG ATLAS",
        group: "DOGS",
        anatomyHeader: "Dog anatomy",
        species: [DogCatCatalog.dog],
        parts: DogCatCatalog.parts(cat: false),
        exteriorOpacity: DogCatCatalog.exteriorOpacity,
        shellId: "Coat",
        build: { DogCatGeometry.build(slug: $0) }
    )

    static let cats = AnimalAtlasKind(
        id: "cats",
        title: "CAT ATLAS",
        group: "CATS",
        anatomyHeader: "Cat anatomy",
        species: [DogCatCatalog.cat],
        parts: DogCatCatalog.parts(cat: true),
        exteriorOpacity: DogCatCatalog.exteriorOpacity,
        shellId: "Coat",
        build: { DogCatGeometry.build(slug: $0) }
    )

    static let horses = AnimalAtlasKind(
        id: "horses",
        title: "HORSE ATLAS",
        group: "HORSES",
        anatomyHeader: "Horse anatomy",
        species: [HorseCatalog.horse],
        parts: HorseCatalog.parts,
        exteriorOpacity: HorseCatalog.exteriorOpacity,
        shellId: "Coat",
        build: { HorseGeometry.build(slug: $0) }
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

/// The domestic dog and cat from the Dog & Cat Atlas web page. Organ copy follows that
/// page; species facts follow Encyclopaedia Britannica.
enum DogCatCatalog {
    /// The coat and ears fade so the organs inside show through; the face stays solid.
    static let exteriorOpacity: [String: Double] = ["Coat": 0.19, "Ears": 0.12]

    static func parts(cat: Bool) -> [BodySystem] {
        [
            BodySystem(id: "Coat", name: "Coat", colorHex: cat ? "#bcb0a2" : "#dc8839", info: cat
                ? "Fur keeps the body warm and dry. This cat wears a tabby coat: dark stripes over grey, a dark-ringed tail and a white chest and paws."
                : "Fur keeps the body warm and dry. This dog has a tan coat with a dark saddle on its back and white on its chest, belly and paws."),
            BodySystem(id: "Ears", name: "Ears", colorHex: cat ? "#78685f" : "#542f22", info: cat
                ? "More than 30 muscles let a cat swivel each ear on its own to pinpoint a sound. Cats hear much higher pitches than people do."
                : "Dogs hear much higher pitches than people do. Floppy ears like these are a result of domestication; wolves' ears stand upright."),
            BodySystem(id: "Face", name: cat ? "Eyes, nose & whiskers" : "Eyes & nose", colorHex: cat ? "#5dbea6" : "#ac6023", info: cat
                ? "A reflective layer behind the retina helps cats see in dim light, which is why their eyes shine in the dark. Stiff whiskers sense air currents and nearby objects."
                : "A dog's nose has many times more scent receptors than a person's, and the wet nose helps capture scent. A reflective layer behind the retina helps dogs see in dim light."),
            BodySystem(id: "Brain", name: "Brain", colorHex: "#fbb29e", info: "Processes sensory information and coordinates movement and behaviour."),
            BodySystem(id: "Spinal cord", name: "Spinal cord", colorHex: "#ffd6a3", info: "Carries signals between the brain and body and coordinates reflexes."),
            BodySystem(id: "Trachea", name: "Trachea", colorHex: "#6cdae6", info: "Conducts air from the larynx to the two main bronchi."),
            BodySystem(id: "Lungs", name: "Lungs", colorHex: "#f1879a", info: "Exchange oxygen and carbon dioxide between air and blood."),
            BodySystem(id: "Heart", name: "Heart", colorHex: "#e62e46", info: "Pumps blood through the lungs and the rest of the body. The aorta arches back from the heart to carry blood along the spine."),
            BodySystem(id: "Esophagus", name: "Esophagus", colorHex: "#ffba75", info: "Muscular contractions move swallowed food into the stomach."),
            BodySystem(id: "Liver", name: "Liver", colorHex: "#aa384b", info: "Processes nutrients and produces bile to help digest fats."),
            BodySystem(id: "Stomach", name: "Stomach", colorHex: "#f69583", info: "Stores food and mixes it with acid and digestive enzymes."),
            BodySystem(id: "Spleen", name: "Spleen", colorHex: "#ab659b", info: "Filters blood and supports the immune response."),
            BodySystem(id: "Kidneys", name: "Kidneys", colorHex: "#bc596a", info: "Filter blood and produce urine, helping regulate fluid balance."),
            BodySystem(id: "Small intestine", name: "Small intestine", colorHex: "#f8b582", info: "Completes much of digestion and absorbs nutrients."),
            BodySystem(id: "Large intestine", name: "Large intestine", colorHex: "#c78065", info: "Absorbs water and moves waste toward the rectum."),
            BodySystem(id: "Urinary bladder", name: "Urinary bladder", colorHex: "#f3d264", info: "Stores urine until it leaves the body through the urethra."),
        ]
    }

    static let dog = AnimalSpecies(
        slug: "domestic-dog",
        name: "Domestic dog",
        latin: "Canis lupus familiaris",
        type: "DOG",
        notes: FieldNotes(
            classification: "MAMMAL / CARNIVORA",
            headline: "The first animal people domesticated.",
            description: "Dogs descend from wolves that began living alongside people more than 15,000 years ago, before farming began. Selective breeding has since produced hundreds of breeds, from tiny toy dogs to giant mastiffs.",
            stats: [
                .init(label: "WEIGHT", value: "1–90+ kg"),
                .init(label: "DIET", value: "Omnivore"),
                .init(label: "LIFESPAN", value: "10–13 years"),
            ],
            fact: "Dogs sweat only through their paw pads. To cool down, they pant, letting moisture evaporate from the tongue and airways.",
            sections: [
                .init(
                    title: "Where they live",
                    body: "Dogs live wherever people do. Besides pets, there are free-roaming village dogs and feral dogs on every inhabited continent.",
                    places: ["Worldwide", "Alongside people"]
                ),
                .init(title: "Senses", body: "Smell is a dog's strongest sense; trained dogs can detect tiny traces of explosives, drugs and even some diseases. Dogs also hear higher-pitched sounds than people can."),
                .init(title: "Working dogs", body: "People bred dogs for herding, guarding, hunting, pulling sleds and finding people. Today they also guide blind people and assist people with other disabilities."),
                .init(title: "History", body: "Dogs were domesticated from wolves, probably in Eurasia, and travelled with people around the world. They are the only large carnivore people have domesticated."),
            ],
            sourceLabel: "Britannica: Dog",
            sourceURL: URL(string: "https://www.britannica.com/animal/dog")!,
            credit: "Species facts: Encyclopaedia Britannica. 3D dog is a simplified educational model."
        )
    )

    static let cat = AnimalSpecies(
        slug: "domestic-cat",
        name: "Domestic cat",
        latin: "Felis catus",
        type: "CAT",
        notes: FieldNotes(
            classification: "MAMMAL / CARNIVORA",
            headline: "A small hunter that moved in with farmers.",
            description: "Cats descend from the African wildcat of the Near East. They were likely drawn to early farming villages by the mice living in stored grain, and people welcomed them as pest control.",
            stats: [
                .init(label: "WEIGHT", value: "3–6 kg"),
                .init(label: "DIET", value: "Carnivore"),
                .init(label: "LIFESPAN", value: "12–18 years"),
            ],
            fact: "When a cat falls, it twists its body in midair to turn its feet toward the ground. This is called the righting reflex.",
            sections: [
                .init(
                    title: "Where they live",
                    body: "Cats live on every continent except Antarctica, as pets, on farms and as feral colonies.",
                    places: ["Worldwide", "Alongside people"]
                ),
                .init(title: "Built to hunt", body: "Cats are obligate carnivores: they need nutrients found in meat. Retractable claws stay sharp inside their sheaths, and cats stalk and pounce rather than chase."),
                .init(title: "Senses", body: "Cats see well in dim light and hear high-pitched sounds, such as the squeaks of mice. Their whiskers help them judge gaps and sense movement in the dark."),
                .init(title: "History", body: "A cat buried with a person on Cyprus about 9,500 years ago is some of the earliest evidence of people living closely with cats. Ancient Egyptians later revered them."),
            ],
            sourceLabel: "Britannica: Cat",
            sourceURL: URL(string: "https://www.britannica.com/animal/cat")!,
            credit: "Species facts: Encyclopaedia Britannica. 3D cat is a simplified educational model."
        )
    )
}

/// The domestic horse from the Horse Atlas web page. Organ copy follows that page;
/// species facts follow Encyclopaedia Britannica.
enum HorseCatalog {
    /// The coat, mane and ears fade so the organs inside show through; the face and
    /// hooves stay solid.
    static let exteriorOpacity: [String: Double] = ["Coat": 0.19, "Mane": 0.12, "Ears": 0.12]

    static let parts: [BodySystem] = [
        BodySystem(id: "Coat", name: "Coat", colorHex: "#bb5523", info: "This horse is a bay: a reddish-brown body with black lower legs, a white blaze down the face and white socks on two legs. A horse's coat grows thicker in winter and sheds in spring."),
        BodySystem(id: "Mane", name: "Mane & tail", colorHex: "#2f1e20", info: "Long, coarse hair on the neck and tail. The tail swishes away flies, and the mane and forelock help shed rain and shade the eyes."),
        BodySystem(id: "Ears", name: "Ears", colorHex: "#401e1d", info: "Each ear can turn on its own to catch sounds from almost any direction. Where a horse points its ears shows what it is paying attention to."),
        BodySystem(id: "Face", name: "Eyes & nostrils", colorHex: "#663419", info: "Horses have some of the largest eyes of any land mammal. Set on the sides of the head, they see almost all the way around. Horses breathe only through their nostrils, never through the mouth."),
        BodySystem(id: "Hooves", name: "Hooves", colorHex: "#392f2d", info: "Each leg ends in a single toe protected by a hoof of keratin, the same material as your fingernails. Hooves grow continuously and wear down as the horse moves."),
        BodySystem(id: "Brain", name: "Brain", colorHex: "#f3a491", info: "Coordinates movement, balance and responses to sensory information."),
        BodySystem(id: "Spinal cord", name: "Spinal cord", colorHex: "#ffd698", info: "Carries signals between the brain and body."),
        BodySystem(id: "Trachea", name: "Trachea", colorHex: "#63d8ed", info: "Conducts air down the neck and branches into the two main bronchi."),
        BodySystem(id: "Lungs", name: "Lungs", colorHex: "#f08291", info: "Exchange oxygen and carbon dioxide during breathing."),
        BodySystem(id: "Heart", name: "Heart", colorHex: "#da2c43", info: "Pumps blood through the lungs and around the body. The aorta arches back from the heart to carry blood along the spine."),
        BodySystem(id: "Esophagus", name: "Esophagus", colorHex: "#f6b770", info: "Moves feed from the throat to the stomach."),
        BodySystem(id: "Liver", name: "Liver", colorHex: "#a33d47", info: "Processes nutrients and produces bile. Horses have no gallbladder."),
        BodySystem(id: "Stomach", name: "Stomach", colorHex: "#ea9386", info: "A relatively small chamber where acid and enzymes begin protein digestion."),
        BodySystem(id: "Spleen", name: "Spleen", colorHex: "#975797", info: "Filters blood and stores red blood cells that can be released during exercise."),
        BodySystem(id: "Kidneys", name: "Kidneys", colorHex: "#ae5262", info: "Filter blood, regulate fluid balance and produce urine."),
        BodySystem(id: "Small intestine", name: "Small intestine", colorHex: "#fab681", info: "Absorbs nutrients before digesta passes into the cecum."),
        BodySystem(id: "Cecum", name: "Cecum", colorHex: "#d48660", info: "A large blind pouch on the right side where microbes ferment dietary fibre."),
        BodySystem(id: "Large colon", name: "Large colon", colorHex: "#c87972", info: "Microbes continue fermenting fibre here. The colon also absorbs water."),
        BodySystem(id: "Small colon", name: "Small colon", colorHex: "#e39983", info: "Absorbs water and forms fecal balls before they pass into the rectum."),
        BodySystem(id: "Urinary bladder", name: "Urinary bladder", colorHex: "#f1c269", info: "Stores urine until it leaves through the urethra."),
    ]

    static let horse = AnimalSpecies(
        slug: "domestic-horse",
        name: "Domestic horse",
        latin: "Equus caballus",
        type: "HORSE",
        notes: FieldNotes(
            classification: "MAMMAL / PERISSODACTYLA",
            headline: "A grazer built to run.",
            description: "People domesticated horses about 4,000 years ago on the grasslands of western Eurasia. Horses changed how people travelled, farmed and fought, and hundreds of breeds now range from small ponies to heavy draft horses.",
            stats: [
                .init(label: "WEIGHT", value: "350–1,000 kg"),
                .init(label: "DIET", value: "Herbivore"),
                .init(label: "LIFESPAN", value: "25–30 years"),
            ],
            fact: "Horses can doze standing up. A system of tendons and ligaments locks their legs in place, so they don't fall over when they relax.",
            sections: [
                .init(
                    title: "Where they live",
                    body: "Domestic horses live wherever people keep them. Feral herds roam free in places such as the American West, where they are called mustangs, and Australia, where they are called brumbies.",
                    places: ["Worldwide", "American West", "Australia"]
                ),
                .init(title: "Digesting grass", body: "Horses graze for much of the day. Their stomach is small, and most of the work happens in the cecum and large colon, where microbes ferment tough plant fibre."),
                .init(title: "Senses", body: "With eyes on the sides of the head, a horse can see almost all the way around itself, which helps it spot predators. Its ears turn independently toward sounds."),
                .init(title: "History", body: "For thousands of years horses pulled carts and ploughs, carried riders and messengers, and went to war. Machines replaced most working horses in the 20th century, but many are still used for sport, riding and farm work."),
            ],
            sourceLabel: "Britannica: Horse",
            sourceURL: URL(string: "https://www.britannica.com/animal/horse")!,
            credit: "Species facts: Encyclopaedia Britannica. 3D horse is a simplified educational model."
        )
    )
}
