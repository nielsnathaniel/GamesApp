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
