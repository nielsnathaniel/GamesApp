package nl.nnbp.gamesapp.data.model

enum class GameType(
    val id: String,
    val displayName: String,
    val isLowestScoreWins: Boolean,
    val minPlayers: Int,
    val maxPlayers: Int,
    val description: String,
    val iconName: String
) {
    NMBR9(
        id = "Nmbr9",
        displayName = "Nmbr9",
        isLowestScoreWins = false,
        minPlayers = 1,
        maxPlayers = 6,
        description = "Puzzel- en cijferspel met lagenvermenigvuldigers",
        iconName = "extension"
    ),
    BEVERBENDE(
        id = "Beverbende",
        displayName = "Beverbende",
        isLowestScoreWins = true,
        minPlayers = 2,
        maxPlayers = 6,
        description = "Tactisch kaartspel waarbij de laagste score wint",
        iconName = "pets"
    ),
    DUIZENDEN(
        id = "Duizenden",
        displayName = "Duizenden",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 6,
        description = "Klassiek kaartspel met melds, slagen en minpunten",
        iconName = "style"
    ),
    CROCKINOLE(
        id = "Crockinole",
        displayName = "Crockinole",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 4,
        description = "Traditioneel schijvenspel met 20-gaten en differentieel verloop",
        iconName = "radio_button_checked"
    ),
    REGENWORMEN(
        id = "Regenwormen",
        displayName = "Regenwormen",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 7,
        description = "Spannend dobbelspel rondom stenen en wormen",
        iconName = "bug_report"
    ),
    JATTEN(
        id = "Jatten",
        displayName = "Jatten",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 6,
        description = "Kaartspel met push-your-luck. Als eerste 6 dezelfde wint!",
        iconName = "pan_tool"
    ),
    BALZAKKEN(
        id = "Balzakken",
        displayName = "Balzakken",
        isLowestScoreWins = true,
        minPlayers = 2,
        maxPlayers = 8,
        description = "Kaartspel met 69 en 99 straffen, Valse Balzak en Balzak!",
        iconName = "sports_baseball"
    ),
    LOVE_LETTER(
        id = "Love Letter",
        displayName = "Love Letter",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 6,
        description = "Deductiekaartspel vol geheimen en tactiek",
        iconName = "favorite"
    ),
    QWIXX(
        id = "Qwixx",
        displayName = "Qwixx",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 5,
        description = "Dobbelspel met 4 kleurrijen en misworpen",
        iconName = "casino"
    ),
    PIG_HOLE(
        id = "Pig Hole",
        displayName = "Pig Hole",
        isLowestScoreWins = true,
        minPlayers = 2,
        maxPlayers = 6,
        description = "Het varkensgat: raak als eerste al je varkentjes kwijt!",
        iconName = "savings"
    ),
    TICKET_TO_RIDE(
        id = "Ticket to Ride",
        displayName = "Ticket to Ride",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 5,
        description = "Bordspel met routes, treinkleuren en bestemmingskaarten",
        iconName = "train"
    ),
    QUICKSTOP(
        id = "Quickstop",
        displayName = "Quickstop",
        isLowestScoreWins = true,
        minPlayers = 2,
        maxPlayers = 7,
        description = "Razendsnel partyspel: roep woorden en ontwijk bliksems",
        iconName = "flash_on"
    ),
    THIRTY_SECONDS(
        id = "30 Seconds",
        displayName = "30 Seconds",
        isLowestScoreWins = false,
        minPlayers = 4,
        maxPlayers = 12,
        description = "Razendsnel partyspel in teams met 30-seconden timer",
        iconName = "timer"
    ),
    CRANIUM(
        id = "Cranium",
        displayName = "Cranium",
        isLowestScoreWins = false,
        minPlayers = 4,
        maxPlayers = 16,
        description = "Vier categorieën creativiteit en breinbrekers voor teams",
        iconName = "psychology"
    ),
    FIFTY_FIFTY(
        id = "Fifty Fifty",
        displayName = "Fifty Fifty",
        isLowestScoreWins = true,
        minPlayers = 2,
        maxPlayers = 6,
        description = "White Goblin kaartspel: ontwijk strafkaarten en de vos!",
        iconName = "layers"
    ),
    RISK(
        id = "Risk",
        displayName = "Risk",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 6,
        description = "Wereldheerschappij assistent: gevechtsdobbelstenen, blitz, versterkingen en missies",
        iconName = "military_tech"
    ),
    KEEZEN(
        id = "Keezen",
        displayName = "Keezen",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 8,
        description = "Hollands bordspel met speelkaarten: help je teamgenoot en breng al je pionnen binnen!",
        iconName = "style"
    ),
    BOKKEN_SCHIETEN(
        id = "Bokken Schieten",
        displayName = "Bokken Schieten",
        isLowestScoreWins = false,
        minPlayers = 3,
        maxPlayers = 6,
        description = "Slagenspel met geiten en de heuvel: blijf onder de geitenlimiet!",
        iconName = "pets"
    ),
    SABOTEUR(
        id = "Saboteur",
        displayName = "Saboteur",
        isLowestScoreWins = false,
        minPlayers = 3,
        maxPlayers = 10,
        description = "Verborgen rollenspel: graaf naar het goud of saboteer de mijn!",
        iconName = "handyman"
    ),
    VALSE_MOTTEN(
        id = "Valse Motten",
        displayName = "Valse Motten",
        isLowestScoreWins = true,
        minPlayers = 3,
        maxPlayers = 6,
        description = "Valsspelen is verplicht! Minste strafpunten wint, meeste minpunten verliest.",
        iconName = "bug_report"
    ),
    LAMA_CADABRA(
        id = "Lama Cadabra",
        displayName = "Lama Cadabra",
        isLowestScoreWins = true,
        minPlayers = 2,
        maxPlayers = 6,
        description = "Leg Alle Minpunten Af met magie! Unieke kaarten 1× tellen, minste fiches wint.",
        iconName = "auto_awesome"
    ),
    MONOPOLY_DEAL(
        id = "Monopoly Deal",
        displayName = "Monopoly Deal",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 5,
        description = "Ruil, steel en win! Verzamel als eerste 3 complete stratensets.",
        iconName = "style"
    ),
    FIVE_TOWERS(
        id = "5 Torens",
        displayName = "5 Torens",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 5,
        description = "Bied slim, bouw 5 torens van 15 naar 0 & scoor dubbel met 0-torentoppen!",
        iconName = "layers"
    ),
    WIZARD(
        id = "Wizard",
        displayName = "Wizard",
        isLowestScoreWins = false,
        minPlayers = 3,
        maxPlayers = 6,
        description = "Slagenspel: voorspel exact je slagen (+20 + 10/slag, fout -10 per verschil).",
        iconName = "auto_awesome"
    ),
    TAKE_5(
        id = "Take 5!",
        displayName = "Take 5!",
        isLowestScoreWins = true,
        minPlayers = 2,
        maxPlayers = 10,
        description = "Ontwijk rijen vol stierenkoppen! Einde bij 66 strafpunten, minste wint.",
        iconName = "style"
    ),
    LAMA_CLASSIC(
        id = "L.A.M.A.",
        displayName = "L.A.M.A.",
        isLowestScoreWins = true,
        minPlayers = 2,
        maxPlayers = 6,
        description = "Leg Alle Minpunten Af! Unieke kaarten 1× tellen, einde bij 40 pt.",
        iconName = "pets"
    ),
    BOONANZA(
        id = "Boonanza",
        displayName = "Boonanza",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 7,
        description = "Bonen verbouwen, handelen en oogsten voor de meeste bonenmunten.",
        iconName = "eco"
    ),
    LIGRETTO(
        id = "Ligretto",
        displayName = "Ligretto",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 8,
        description = "Razendsnel kaarten stapelen: +1 per gespeelde kaart, -2 per Ligretto-kaart over.",
        iconName = "flash_on"
    ),
    KOEHANDEL(
        id = "Koehandel",
        displayName = "Koehandel",
        isLowestScoreWins = false,
        minPlayers = 3,
        maxPlayers = 5,
        description = "Bied op dierkwartetten! Eindscore = som kwartetwaarden × aantal kwartetten.",
        iconName = "gavel"
    ),
    DE_CREW(
        id = "De Crew",
        displayName = "De Crew",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 5,
        description = "Coöperatief ruimteslagenspel met 50 missies en pogingen-logboek.",
        iconName = "rocket_launch"
    ),
    KEER_OP_KEER(
        id = "Keer op Keer",
        displayName = "Keer op Keer",
        isLowestScoreWins = false,
        minPlayers = 1,
        maxPlayers = 6,
        description = "Roll-and-write klassieker: kolommen, kleurbonussen, jokers (+1) & sterren (-2).",
        iconName = "casino"
    ),
    CLEVER(
        id = "Clever",
        displayName = "Clever",
        isLowestScoreWins = false,
        minPlayers = 1,
        maxPlayers = 4,
        description = "5 kleurenbalken + automatische vossenbonus (× laagste kleur).",
        iconName = "casino"
    ),
    QWINTO(
        id = "Qwinto",
        displayName = "Qwinto",
        isLowestScoreWins = false,
        minPlayers = 1,
        maxPlayers = 6,
        description = "3 gekleurde rijen, vijfhoek-kolommen & misworpen (-5 pt).",
        iconName = "casino"
    ),
    DIZZLE(
        id = "Dizzle",
        displayName = "Dizzle",
        isLowestScoreWins = false,
        minPlayers = 1,
        maxPlayers = 4,
        description = "Dobbelpuzzel met kruisjes, edelstenen, sloten en bommen.",
        iconName = "casino"
    ),
    WINGSPAN(
        id = "Wingspan",
        displayName = "Wingspan",
        isLowestScoreWins = false,
        minPlayers = 1,
        maxPlayers = 5,
        description = "Officiële 6-categorieën eindscore: vogels, bonussen, doelen, eieren, voedsel & kaarten.",
        iconName = "eco"
    ),
    CATAN(
        id = "Catan",
        displayName = "Catan",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 6,
        description = "Live overwinningspunten: dorpen, steden, Langste Handelsroute & Grootste Riddermacht.",
        iconName = "hexagon"
    ),
    CARCASSONNE(
        id = "Carcassonne",
        displayName = "Carcassonne",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 6,
        description = "Live scorespoor voor wegen, steden, kloosters en weilanden.",
        iconName = "castle"
    ),
    KWAKZALVERS(
        id = "De Kwakzalvers van Kakelenburg",
        displayName = "De Kwakzalvers van Kakelenburg",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 4,
        description = "9 rondes punten, robijnen & ketel-explosies tracker.",
        iconName = "science"
    ),
    EL_DORADO(
        id = "De Zoektocht naar El Dorado",
        displayName = "De Zoektocht naar El Dorado",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 4,
        description = "Expeditie-race met barrières-teller en finish bij El Dorado.",
        iconName = "explore"
    ),
    WEERWOLVEN(
        id = "Weerwolven van Wakkerdam",
        displayName = "Weerwolven van Wakkerdam",
        isLowestScoreWins = false,
        minPlayers = 6,
        maxPlayers = 16,
        description = "Spelleider-assistent: rollen verdelen, nacht/dag-fasen en levend/dood bijhouden.",
        iconName = "nightlight"
    ),
    KIPPEN_SCHIKKEN(
        id = "Kippen Schikken",
        displayName = "Kippen Schikken",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 4,
        description = "Schik hennen, kuikens, hanen, eieren, kloeken, zieke kippen & dierenartsen in je hok!",
        iconName = "pets"
    ),
    FLITS(
        id = "Flits",
        displayName = "Flits",
        isLowestScoreWins = false,
        minPlayers = 3,
        maxPlayers = 6,
        description = "Speel hoger of een ster in dezelfde kleur — eerste speler bij 3 punten wint!",
        iconName = "bolt"
    ),
    FLIP_7(
        id = "Flip 7",
        displayName = "Flip 7",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 12,
        description = "Push-your-luck kaartspel met cijfers 0–12, ×2 & bonuskaarten — eerste bij 200 punten wint!",
        iconName = "style"
    ),
    JOKEREN(
        id = "Jokeren",
        displayName = "Jokeren",
        isLowestScoreWins = true,
        minPlayers = 2,
        maxPlayers = 6,
        description = "Klassiek Nederlands kaartspel met setjes, straatjes, jokers & ×2 in één keer uit!",
        iconName = "style"
    ),
    AMERIKAANS_JOKEREN(
        id = "Amerikaans Jokeren",
        displayName = "Amerikaans Jokeren",
        isLowestScoreWins = true,
        minPlayers = 2,
        maxPlayers = 8,
        description = "Contract-jokeren met 7 of 10 vaste ronde-opdrachten — laagste strafscore wint!",
        iconName = "star"
    ),
    SCHOPPENVROUWEN(
        id = "Schoppenvrouwen",
        displayName = "Schoppenvrouwen",
        isLowestScoreWins = true,
        minPlayers = 3,
        maxPlayers = 6,
        description = "Slagenspel (Hartenjagen): ontwijk ♠V, ♥ en ♣B of haal een Mars — laagste score wint!",
        iconName = "style"
    ),
    VERRADERS_AAN_BOORD(
        id = "Verraders aan boord",
        displayName = "Verraders aan boord",
        isLowestScoreWins = false,
        minPlayers = 3,
        maxPlayers = 8,
        description = "999 Games bluf- en deductiespel: vul de schatkist als Piraten of saboteer als Muiter!",
        iconName = "flag"
    ),
    JANKEN(
        id = "Janken",
        displayName = "Janken",
        isLowestScoreWins = true,
        minPlayers = 2,
        maxPlayers = 6,
        description = "999 Games kaartspel met 3 hand-, 3 open & 3 blinde kaarten — wie als laatste overblijft jankt!",
        iconName = "local_fire_department"
    ),
    BEVERCLAN(
        id = "Beverclan",
        displayName = "Beverclan",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 6,
        description = "999 Games kaartspel: bouw de sterkste 5-kaarten beverburcht (+15/+25 bonus of 5 gelijke = directe winst!).",
        iconName = "pets"
    ),
    CODENAMES(
        id = "Codenames",
        displayName = "Codenames",
        isLowestScoreWins = false,
        minPlayers = 2,
        maxPlayers = 10,
        description = "White Goblin Games spionagespel (Rood vs Blauw) met 5×5 sleutelkaart, zandloper & teamscorebord.",
        iconName = "search"
    );

    companion object {
        fun fromId(id: String): GameType? {
            return entries.firstOrNull {
                it.id.equals(id, ignoreCase = true) ||
                it.displayName.equals(id, ignoreCase = true) ||
                it.name.equals(id, ignoreCase = true)
            }
        }
    }
}
