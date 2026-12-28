import SwiftUI

struct RuleDisputeItem: Identifiable {
    let id = UUID()
    let game: String
    let question: String
    let verdict: String
    let verdictType: VerdictType
    let explanation: String

    enum VerdictType {
        case allowed
        case forbidden
        case rule

        var color: Color {
            switch self {
            case .allowed: return .green
            case .forbidden: return .red
            case .rule: return .blue
            }
        }

        var icon: String {
            switch self {
            case .allowed: return "checkmark.seal.fill"
            case .forbidden: return "xmark.seal.fill"
            case .rule: return "scale.3d"
            }
        }

        var label: String {
            switch self {
            case .allowed: return "TOEGESTAAN"
            case .forbidden: return "VERBODEN"
            case .rule: return "OFFICIËLE REGEL"
            }
        }
    }
}

struct GameRulesKnowledgeView: View {
    @State private var searchText: String = ""
    @State private var selectedGameFilter: String = "Alle"
    @State private var showDisputesOnly: Bool = false

    private let gameFilters = [
        "Alle", "Beverbende", "Balzakken", "Regenwormen", "Love Letter",
        "Ticket to Ride", "30 Seconds", "Cranium", "Qwixx", "Duizenden", "Pig Hole", "Jatten", "Keezen",
        "Bokken Schieten", "Saboteur", "Valse Motten", "Lama Cadabra", "Monopoly Deal", "5 Torens",
        "Wizard", "Take 5!", "L.A.M.A.", "Clever", "Catan", "Wingspan", "Weerwolven", "Kippen Schikken", "Flits", "Flip 7", "Jokeren", "Amerikaans Jokeren", "Schoppenvrouwen", "Verraders aan boord", "Janken", "Beverclan", "Codenames"
    ]

    private let disputes: [RuleDisputeItem] = [
        // Beverbende
        RuleDisputeItem(
            game: "Beverbende",
            question: "Wat gebeurt er bij een gelijke stand aan het einde?",
            verdict: "Kijk naar de laatste ronde",
            verdictType: .rule,
            explanation: "Als twee of meer spelers na de gekozen rondes hetzelfde aantal punten hebben, wint de speler met de minste punten in de allerlaatste ronde. Is dat ook gelijk, dan delen ze de overwinning!"
        ),
        RuleDisputeItem(
            game: "Beverbende",
            question: "Mag je een Ruilkaart gebruiken tussen twee eigen kaarten?",
            verdict: "Nee, verboden",
            verdictType: .forbidden,
            explanation: "Met een Ruilkaart moet je verplicht één van jouw eigen gedekte kaarten ruilen met één gedekte kaart van een tegenstander. Je mag niet twee eigen kaarten met elkaar ruilen."
        ),
        RuleDisputeItem(
            game: "Beverbende",
            question: "Mag je de bovenste kaart van de aflegstapel pakken?",
            verdict: "Ja, mits actieve speler hem nog niet dekt",
            verdictType: .allowed,
            explanation: "In je beurt mag je kiezen: de blinde trekstapel pakken OF de openliggende bovenste kaart van de aflegstapel. Kies je de aflegstapel, dan moet je deze direct ruilen met een van je eigen kaarten."
        ),

        // Balzakken
        RuleDisputeItem(
            game: "Balzakken",
            question: "Wat gebeurt er als je BALZAK roept maar iemand heeft evenveel punten?",
            verdict: "Valse Balzak (+25 strafpunten)",
            verdictType: .forbidden,
            explanation: "Om een Goeie Balzak te scoren moet je STRIKT minder punten hebben dan alle andere spelers. Bij gelijke stand met een tegenspeler is jouw roep ongeldig en krijg jij 25 strafpunten!"
        ),
        RuleDisputeItem(
            game: "Balzakken",
            question: "Krijg je direct de reset bij exact 69 of 99 punten?",
            verdict: "Ja, onmiddellijk",
            verdictType: .allowed,
            explanation: "Zodra jouw cumulatieve score na een ronde exact op 69 punten eindigt, zakt je score direct terug naar 50. Eindig je exact op 99 punten, zakt je score direct terug naar 75!"
        ),
        RuleDisputeItem(
            game: "Balzakken",
            question: "Hoeveel punten is De Swinger waard als een ander Balzak roept?",
            verdict: "0 punten",
            verdictType: .rule,
            explanation: "De Swinger telt voor 0 strafpunten aan het einde van de ronde. De Lul daarentegen telt als 10 strafpunten!"
        ),

        // Regenwormen
        RuleDisputeItem(
            game: "Regenwormen",
            question: "Mag je een wormsteen stelen als de waarde gelijk is?",
            verdict: "Ja, mits minstens 1 worm gedobbeld",
            verdictType: .allowed,
            explanation: "Als jouw totale dobbelsteenwaarde exact overeenkomt met de bovenste open steen op de stapel van een tegenstander én je hebt minstens 1 worm opzij gelegd, mag je die steen van diens stapel jatten!"
        ),
        RuleDisputeItem(
            game: "Regenwormen",
            question: "Wat als je geen enkele worm hebt gedobbeld?",
            verdict: "Mislukte beurt",
            verdictType: .forbidden,
            explanation: "Je MOET minstens één worm opzij hebben gelegd tijdens je beurt. Is je som hoog genoeg maar heb je 0 wormen, dan is je beurt ongeldig en moet je je bovenste steen inleveren."
        ),

        // Love Letter
        RuleDisputeItem(
            game: "Love Letter",
            question: "Wat gebeurt er als je de Prinses moet afleggen door de Prins?",
            verdict: "Je ligt direct uit de ronde",
            verdictType: .forbidden,
            explanation: "Als een tegenstander de Prins (waarde 5) op jou speelt en jij moet je handkaart afleggen, en dat is de Prinses, lig je per direct uit de ronde. Je bent niet beschermd!"
        ),
        RuleDisputeItem(
            game: "Love Letter",
            question: "Mag je met de Wachter (1) raden op de Wachter?",
            verdict: "Nee, verboden",
            verdictType: .forbidden,
            explanation: "Als je de Wachter speelt, mag je elke kaart van waarde 0 t/m 9 noemen, BEHALVE de Wachter zelf."
        ),

        // Ticket to Ride
        RuleDisputeItem(
            game: "Ticket to Ride",
            question: "Mogen beide dubbele sporen gebruikt worden bij 2 of 3 spelers?",
            verdict: "Nee, slechts één spoor",
            verdictType: .forbidden,
            explanation: "Bij spellen met 2 of 3 spelers mag er slechts één van de dubbele sporen worden geclaimd. Zodra één speler een spoor pakt, is de parallelle verbinding permanent gesloten voor iedereen!"
        ),
        RuleDisputeItem(
            game: "Ticket to Ride",
            question: "Wat levert een ongebruikt station op?",
            verdict: "4 bonuspunten per station",
            verdictType: .rule,
            explanation: "Elk station dat je aan het einde van het spel nog in je voorraad hebt (niet op het bord geplaatst), levert 4 bonuspunten op (maximaal 12 punten bij 3 stations)."
        ),

        // 30 Seconds
        RuleDisputeItem(
            game: "30 Seconds",
            question: "Mag je rijmen of 'klinkt als' gebruiken?",
            verdict: "Nee, streng verboden",
            verdictType: .forbidden,
            explanation: "Je mag geen enkel deel van de naam noemen, niet letterlijk vertalen ('castle' voor kasteel), niet spellen met letters en niet 'rijmt op...' of 'klinkt als...' gebruiken."
        ),

        // Cranium
        RuleDisputeItem(
            game: "Cranium",
            question: "Mag de kleier of tekenaar geluiden maken of gebaren?",
            verdict: "Nee, volledige stilte",
            verdictType: .forbidden,
            explanation: "Bij Creative Cat (tekenen of kleien) mag de actieve speler geen enkel geluid maken, niet praten en geen lichaamstaal/gebaren gebruiken."
        ),

        // Qwixx
        RuleDisputeItem(
            game: "Qwixx",
            question: "Mag je een kruisje links zetten van een bestaand kruisje?",
            verdict: "Nee, nooit meer",
            verdictType: .forbidden,
            explanation: "Rijen lopen altijd strikt van links naar rechts. Een getal dat je eenmaal hebt overgeslagen mag je tijdens de rest van het spel onder geen beding meer aankruisen!"
        ),

        // Keezen
        RuleDisputeItem(
            game: "Keezen",
            question: "Moet je verplicht ruilen met een Boer als er 2 pionnen op het bord staan?",
            verdict: "Ja, verplicht!",
            verdictType: .rule,
            explanation: "Als je een Boer speelt en er staan minstens 2 pionnen op het bord die geruild mogen worden, móét je ruilen, zelfs als dat nadelig uitpakt voor jou of je partner. Pionnen op een startveld of in het honk mogen nooit geruild worden."
        ),
        RuleDisputeItem(
            game: "Keezen",
            question: "Mag je met een 4 direct achteruit je eigen thuishonk / hemel in lopen?",
            verdict: "Nee, verboden",
            verdictType: .forbidden,
            explanation: "Je mag met de 4 wel 4 stappen achteruit lopen vanaf je startveld om zo het hele bord af te snijden, maar je moet het honk altijd voorwaarts inlopen."
        ),
        RuleDisputeItem(
            game: "Keezen",
            question: "Mag je over een pion springen die op zijn eigen startveld staat?",
            verdict: "Nee, geblokkeerd",
            verdictType: .forbidden,
            explanation: "Een pion op zijn eigen startveld is een 'veilige haven' en vormt een ondoordringbare blokkade voor alle andere pionnen. Je mag er niet overheen springen en hem niet slaan."
        ),
        RuleDisputeItem(
            game: "Keezen",
            question: "Wat gebeurt er als je geen enkele geldige zet kunt doen?",
            verdict: "Alle handkaarten weggooien",
            verdictType: .rule,
            explanation: "Als je aan de beurt bent en geen enkele kaart uit je hand geldig kunt spelen, moet je al je resterende kaarten voor deze deelronde afleggen en wachten op de volgende deelronde."
        ),

        // Bokken Schieten
        RuleDisputeItem(
            game: "Bokken Schieten",
            question: "Wat gebeurt er als ik meer geiten heb verzameld dan de heuvel aangeeft?",
            verdict: "0 punten! (Bok geschoten)",
            verdictType: .forbidden,
            explanation: "Als je geitenaantal hoger is dan de heuvelwaarde (geitenlimiet), schiet je een bok en scoor je 0 punten voor die ronde. Spelers met evenveel of minder geiten behouden hun geiten als punten."
        ),
        RuleDisputeItem(
            game: "Bokken Schieten",
            question: "Moet je verplicht kleur bekennen?",
            verdict: "Ja, kleur bekennen verplicht",
            verdictType: .rule,
            explanation: "Je bent verplicht de voorgespeelde kleur te bekennen als je die in je hand hebt. Alleen als je de gevraagde kleur niet hebt, mag je een willekeurige andere kaart spelen."
        ),
        RuleDisputeItem(
            game: "Bokken Schieten",
            question: "Welke kaarten vormen de Heuvel (geitenlimiet)?",
            verdict: "Laagste kaarten van slagen 1 t/m 4",
            verdictType: .rule,
            explanation: "In slagen 1 t/m 4 wordt de laagste gespeelde kaart op de heuvel gelegd. De som van deze 4 kaarten vormt aan het einde van de ronde de maximale geitenlimiet."
        ),

        // Saboteur
        RuleDisputeItem(
            game: "Saboteur",
            question: "Mag je een gangenkaart overdwars aanleggen?",
            verdict: "Nee, altijd verticaal",
            verdictType: .forbidden,
            explanation: "Alle gangenkaarten moeten strikt in dezelfde richting (verticaal) worden aangelegd als de startkaart en de doelkaarten."
        ),
        RuleDisputeItem(
            game: "Saboteur",
            question: "Moeten alle gangen van een nieuwe kaart aansluiten op aangrenzende kaarten?",
            verdict: "Ja, alle zijden moeten passen",
            verdictType: .rule,
            explanation: "Een gangenkaart mag alleen worden aangelegd als alle zijden die grenzen aan reeds liggende kaarten exact op elkaar aansluiten. Een doodlopende weg tegen een open gang mag nooit!"
        ),
        RuleDisputeItem(
            game: "Saboteur",
            question: "Mag je een actiekaart spelen als je gereedschap kapot is?",
            verdict: "Ja, actiekaarten zijn toegestaan",
            verdictType: .allowed,
            explanation: "Met kapot gereedschap (karretje, lamp of pikhouweel) mag je GEEN gangenkaarten meer aanleggen, maar je mag wél nog actiekaarten spelen (zoals repareren, kaart bekijken of steenlawine) of passen."
        ),
        RuleDisputeItem(
            game: "Saboteur",
            question: "Hoeveel goudklompjes krijgen de saboteurs als het goud niet bereikt wordt?",
            verdict: "4, 3 of 2 goudklompjes",
            verdictType: .rule,
            explanation: "Bij 1 saboteur krijgt deze 4 goudklompjes. Bij 2 of 3 saboteurs krijgt ieder 3 goudklompjes. Bij 4 saboteurs krijgt ieder 2 goudklompjes. De goudzoekers krijgen 0."
        ),

        // Valse Motten
        RuleDisputeItem(
            game: "Valse Motten",
            question: "Mag je jouw allerlaatste handkaart door valsspelen wegmoffelen?",
            verdict: "Nee, verboden!",
            verdictType: .forbidden,
            explanation: "De allerlaatste kaart uit je hand moet altijd eerlijk op de aflegstapel worden gespeeld (of via een actiekaart zoals Spin worden weggegeven). Je mag niet winnen door je laatste kaart stiekem te laten verdwijnen."
        ),
        RuleDisputeItem(
            game: "Valse Motten",
            question: "Mag je meerdere kaarten tegelijk laten verdwijnen?",
            verdict: "Nee, maximaal 1 per keer",
            verdictType: .forbidden,
            explanation: "Je mag alleen één kaart per keer stiekem wegmoffelen, en de hand waarmee je je kaarten vasthoudt moet altijd zichtbaar boven tafel blijven."
        ),
        RuleDisputeItem(
            game: "Valse Motten",
            question: "Mag de speler met de Bewakingskever zelf valsspelen?",
            verdict: "Nee, bewaker mag niet valsspelen",
            verdictType: .forbidden,
            explanation: "De Bewakingskever mag niet valsspelen, maar heeft wél één voordeel: hij of zij is de enige speler die een Valse Mot gewoon eerlijk op de aflegstapel mag leggen!"
        ),
        RuleDisputeItem(
            game: "Valse Motten",
            question: "Wat gebeurt er als de Bewakingskever iemand ten onrechte beschuldigt?",
            verdict: "Bewaker pakt zelf 1 strafkaart",
            verdictType: .rule,
            explanation: "Roept de Bewakingskever 'Stop!' maar blijkt de beschuldigde speler helemaal niet te hebben valsgespeeld? Dan moet de Bewakingskever zelf 1 strafkaart van de trekstapel pakken en blijft hij/zij bewaker."
        ),

        // Lama Cadabra
        RuleDisputeItem(
            game: "Lama Cadabra",
            question: "Tellen dubbele kaarten op je hand meerdere keren mee als minpunten?",
            verdict: "Nee, elke waarde telt maar 1×!",
            verdictType: .rule,
            explanation: "Elke unieke kaartwaarde (1 t/m 6 en Lama) telt aan het einde van de ronde maximaal één keer mee. Heb je bijv. drie vieren en twee lama's over? Dan krijg je slechts 4 + 10 = 14 minpunten!"
        ),
        RuleDisputeItem(
            game: "Lama Cadabra",
            question: "Welk fiche mag je inleveren als je al je handkaarten uitspeelt?",
            verdict: "1 wit (-1) OF 1 zwart (-10) fiche",
            verdictType: .allowed,
            explanation: "Als je als eerste al je kaarten kwijtraakt, mag je direct één fiche naar keuze inleveren: een wit fiche van 1 punt óf een zwart fiche van 10 punten!"
        ),
        RuleDisputeItem(
            game: "Lama Cadabra",
            question: "Hoeveel strafpunten kost het blauwe Magische Fiche aan het einde van de ronde?",
            verdict: "+10 minpunten!",
            verdictType: .rule,
            explanation: "Het magische fiche helpt je tijdens de ronde (beurt overslaan), maar als je het aan het einde van de ronde nog voor je hebt liggen kost het 10 strafpunten. Speel een 1 om het door te geven!"
        ),
        RuleDisputeItem(
            game: "Lama Cadabra",
            question: "Mag je nadat je gepast hebt nog meedoen in dezelfde ronde?",
            verdict: "Nee, uitgestapt voor deze ronde",
            verdictType: .forbidden,
            explanation: "Zodra je past leg je je kaarten gedekt neer. Je kunt in deze ronde geen kaarten meer spelen of trekken, en wacht tot de ronde eindigt."
        ),

        // Monopoly Deal
        RuleDisputeItem(
            game: "Monopoly Deal",
            question: "Mag je een 'Zeg gewoon Nee!'-kaart blokkeren met je eigen 'Zeg gewoon Nee!'?",
            verdict: "Ja, dat mag (ook op elkaar!)",
            verdictType: .allowed,
            explanation: "Een 'Zeg gewoon Nee!'-kaart kan op elk moment gespeeld worden om een actie tegen jou te annuleren — inclusief de 'Zeg gewoon Nee!' van je tegenstander! Buiten je beurt telt dit niet als één van je 3 acties."
        ),
        RuleDisputeItem(
            game: "Monopoly Deal",
            question: "Krijg je wisselgeld terug als je te veel betaalt voor huur of schuld?",
            verdict: "Nee, nooit wisselgeld terug!",
            verdictType: .forbidden,
            explanation: "Betaal je bijvoorbeeld met een M5M-biljet terwijl je maar M2M huur schuldig bent? Dan ben je de hele M5M kwijt — er bestaat geen wisselgeld in Monopoly Deal."
        ),
        RuleDisputeItem(
            game: "Monopoly Deal",
            question: "Mag je huur of schuld betalen met kaarten uit je hand?",
            verdict: "Nee, alleen vanaf tafel!",
            verdictType: .forbidden,
            explanation: "Je mag uitsluitend betalen met kaarten uit je bank of straatkaarten die open voor je op tafel liggen. Heb je niets op tafel liggen? Dan hoef je niets te betalen, zelfs al heb je geld op hand."
        ),
        RuleDisputeItem(
            game: "Monopoly Deal",
            question: "Mag je met Sluwe Deal of Gedwongen Deal een kaart uit een complete set stelen/ruilen?",
            verdict: "Nee, alleen met Deal Breaker!",
            verdictType: .forbidden,
            explanation: "Sluwe Deal en Gedwongen Deal mogen nooit gebruikt worden op een complete stratenset. Alleen een Deal Breaker mag een volledige complete set (inclusief huis/hotel) stelen."
        ),
        RuleDisputeItem(
            game: "Monopoly Deal",
            question: "Mag je een straatkaart-joker tijdens de beurt van een ander verplaatsen of omdraaien?",
            verdict: "Nee, alleen in je eigen beurt",
            verdictType: .rule,
            explanation: "Je mag jokers op tafel gratis van kleur wisselen of verplaatsen (telt niet als kaartactie), maar uitsluitend tijdens je eigen beurt!"
        ),

        // 5 Torens
        RuleDisputeItem(
            game: "5 Torens",
            question: "Hoe werken de speciale getallen 8 en 9 precies?",
            verdict: "9 op alles (geen 0) • Alles op 8",
            verdictType: .rule,
            explanation: "Een 9 mag bovenop elk willekeurig getal van dezelfde torensoort gelegd worden, behalve op een 0 (want een 0 sluit de toren definitief af). Bovenop een 8 mag je vervolgens weer élk willekeurig getal van dezelfde soort leggen — zelfs een hoger getal!"
        ),
        RuleDisputeItem(
            game: "5 Torens",
            question: "Mag je een toren met een 0-torentop later nog afbreken of uitbreiden?",
            verdict: "Nee, voorgoed afgesloten!",
            verdictType: .forbidden,
            explanation: "Zodra je een 0 bovenop een toren legt, is die toren definitief voltooid. Je mag er geen kaarten meer opleggen en ook geen kaarten meer van afbreken — maar alle kaarten in die toren tellen dubbel!"
        ),
        RuleDisputeItem(
            game: "5 Torens",
            question: "Hoeveel punten is je hoogste toren waard als er óók een 0-torentop op staat?",
            verdict: "3 punten per kaart!",
            verdictType: .rule,
            explanation: "De bonussen stapelen! Standaard 1 punt per kaart + 1 extra punt voor de 0-torentop + 1 extra punt omdat het je hoogste toren is = 3 punten per kaart!"
        ),
        RuleDisputeItem(
            game: "5 Torens",
            question: "Hoe worden strafpunten voor afgebroken kaarten geteld?",
            verdict: "-1, -2, -3, -4… (oplopend)",
            verdictType: .rule,
            explanation: "Elke extra afgebroken kaart wordt zwaarder bestraft: 1 kaart = -1, 2 kaarten = -3 (-1-2), 3 kaarten = -6 (-1-2-3), 4 kaarten = -10, enz. Onze 5 Torens scoreteller berekent dit automatisch voor je."
        ),

        // 999 Games Uitbreidingen (Wizard, Take 5!, L.A.M.A., Clever, Catan, Wingspan, Weerwolven)
        RuleDisputeItem(
            game: "Wizard",
            question: "Krijg je ook +20 punten als je 0 slagen voorspelt en er precies 0 haalt?",
            verdict: "Ja! Precies +20 punten",
            verdictType: .allowed,
            explanation: "De formule is altijd 20 + (10 × aantal gehaalde slagen) bij een juiste voorspelling. 0 goed voorspeld levert dus mooi +20 punten op!"
        ),
        RuleDisputeItem(
            game: "Take 5!",
            question: "Wat gebeurt er als je kaart lager is dan alle 4 de rijen?",
            verdict: "Kies zelf een rij & pak die",
            verdictType: .rule,
            explanation: "Kun je je kaart nergens aansluiten omdat hij lager is dan alle 4 laatste kaarten? Dan kies je zelf één van de 4 rijen uit, neem je die stierenkoppen en start je met jouw lage kaart een nieuwe rij."
        ),
        RuleDisputeItem(
            game: "L.A.M.A.",
            question: "Mag je een zwart fiche (-10) inleveren als je al je kaarten hebt uitgespeeld?",
            verdict: "Ja, 1 wit OF 1 zwart fiche!",
            verdictType: .allowed,
            explanation: "Zodra je je laatste handkaart uitspeelt eindigt de ronde direct en mag je één fiche naar keuze inleveren: een wit fiche (-1) óf een zwart fiche (-10)!"
        ),
        RuleDisputeItem(
            game: "Clever",
            question: "Hoeveel punten is elke vos waard aan het einde van Clever?",
            verdict: "Gelijk aan je laagste kleurenbalk",
            verdictType: .rule,
            explanation: "Elke verzamelde vos levert net zoveel punten op als je laagst scorende kleurenbalk (Geel, Blauw, Groen, Oranje of Paars). Heb je 0 in één kleur, dan zijn je vossen dus ook 0 punten waard!"
        ),
        RuleDisputeItem(
            game: "Catan",
            question: "Mag je een ontwikkelingskaart spelen in dezelfde beurt waarin je hem koopt?",
            verdict: "Nee (behalve overwinningspunt)",
            verdictType: .forbidden,
            explanation: "Gekochte ontwikkelingskaarten (zoals Ridder of Monopolie) mag je pas vanaf je volgende beurt spelen. Uitzondering: als je met een overwinningspuntkaart direct op 10 punten komt, mag je die meteen tonen en winnen!"
        ),
        RuleDisputeItem(
            game: "Wingspan",
            question: "Tellen overgebleven voedselfiches uit je voorraad mee voor de eindscore?",
            verdict: "Nee, alleen voedsel OP kaarten",
            verdictType: .rule,
            explanation: "Alleen voedselfiches die via vogeleigenschappen op vogelkaarten zijn opgeslagen leveren 1 punt per stuk op. Losse voedselfiches in je voorraad zijn alleen tie-breaker bij gelijke stand."
        ),
        RuleDisputeItem(
            game: "Weerwolven van Wakkerdam",
            question: "Mag de Heks haar levens- en doodsdrankje in dezelfde nacht gebruiken?",
            verdict: "Ja, beide drankjes mogen",
            verdictType: .allowed,
            explanation: "De Heks heeft één levensdrankje en één doodsdrankje voor het hele spel. Ze mag er per nacht nul, één of allebei tegelijk inzetten — en ze mag het levensdrankje ook op zichzelf gebruiken."
        ),
        RuleDisputeItem(
            game: "Flits",
            question: "Mag je in Flits een lagere kaart spelen als de kleur van de ster klopt?",
            verdict: "Ja, een ster in dezelfde kleur mag altijd!",
            verdictType: .allowed,
            explanation: "In Flits mag je óf een kaart met een hogere waarde spelen, óf een kaart met een ster in dezelfde kleur als de bovenste kaart op de aflegstapel — in dat geval mag de waarde ook lager zijn!"
        ),
        RuleDisputeItem(
            game: "Kippen Schikken",
            question: "Tellen 3 kuikens naast elkaar voor 2 paren, en mag een dierenarts meerdere zieke kippen genezen?",
            verdict: "Kuiken = 1 paar (5 pt) • Arts = alle aangrenzende!",
            verdictType: .rule,
            explanation: "Elk kuiken mag maar in één paar zitten, dus 3 kuikens op rij = 1 paar (5 pt) + 1 alleenstaand (0 pt). Eén dierenarts mag wél meerdere horizontaal/verticaal aangrenzende zieke kippen tegelijk naar +6 pt brengen (diagonaal telt nooit!)."
        ),
        RuleDisputeItem(
            game: "Kippen Schikken",
            question: "Wat gebeurt er als 2 hanen in dezelfde rij of kolom liggen?",
            verdict: "Beide hanen = 0 punten!",
            verdictType: .forbidden,
            explanation: "De haan duldt geen concurrentie. Zodra er 2 of meer hanen in dezelfde rij óf dezelfde kolom liggen, leveren al die betrokken hanen 0 punten op in plaats van 4 punten."
        ),
        RuleDisputeItem(
            game: "Flip 7",
            question: "Verdubbelt de ×2-kaart ook de +2/+4/+6/+8/+10 bonuskaarten en de +15 Flip 7-bonus?",
            verdict: "Nee! Alleen de cijferkaarten (0–12)",
            verdictType: .forbidden,
            explanation: "De officiële volgorde in Flip 7 is strikt: eerst de cijferkaarten (0–12) optellen, dán pas ×2 op dat subtotaal, en daarna pas de +2/+4/+6/+8/+10 modifiers en de +15 Flip 7-bonus erbij optellen."
        ),
        RuleDisputeItem(
            game: "Flip 7",
            question: "Tellen je +4 of +10 modifier-kaarten als je bust gaat of als je 0 cijferkaarten hebt?",
            verdict: "Bij Bust = 0 pt • Zonder cijfers (bijv. Freeze) = wél punten!",
            verdictType: .rule,
            explanation: "Ga je Bust door een dubbel cijfer, dan verlies je alles en scoor je 0 punten (ook modifiers vervallen). Stop je vrijwillig of via Freeze met alleen modifiers (zonder bust), dan mag je die modifier-punten wél bijschrijven!"
        ),
        RuleDisputeItem(
            game: "Jokeren",
            question: "Wanneer tellen de strafpunten dubbel bij Jokeren?",
            verdict: "Alleen bij 'in één keer uit' (Hand-rummy)!",
            verdictType: .rule,
            explanation: "Als een speler nog helemaal niets op tafel had liggen en in één enkele beurt al zijn kaarten kwijtspeelt, tellen de strafpunten van alle overige spelers dubbel (×2)."
        ),
        RuleDisputeItem(
            game: "Amerikaans Jokeren",
            question: "Mag je al bijleggen bij andere spelers als je zelf de ronde-opdracht nog niet hebt uitgelegd?",
            verdict: "Nee! Eerst je eigen contract op tafel",
            verdictType: .forbidden,
            explanation: "Bij Amerikaans Jokeren moet je eerst volledig voldoen aan de opdracht van de huidige ronde (bijv. 1× drietal + 1× straat van 4) voordat je kaarten mag aanleggen bij anderen."
        ),
        RuleDisputeItem(
            game: "Schoppenvrouwen",
            question: "Wat is het verschil tussen Schoppenvrouwen en Duizenden?",
            verdict: "Schoppenvrouwen = strafpunten ontwijken (laagste wint)!",
            verdictType: .rule,
            explanation: "Bij Duizenden verzamel je combinaties om als eerste 1000 punten te halen. Schoppenvrouwen (Hartenjagen) is een slagenspel waarbij je juist ♠V, ♥ en (in NL) ♣B wilt vermijden — behalve als je ze állemaal haalt (Mars)!"
        ),
        RuleDisputeItem(
            game: "Verraders aan boord",
            question: "Ben je helemaal uitgeschakeld als je 3 plankkaarten krijgt en overboord gaat?",
            verdict: "Nee! Je blijft je team helpen",
            verdictType: .allowed,
            explanation: "In Verraders aan boord (999 Games) onthul je bij 3 plankkaarten je geheime rol (Piraat of Muiter), maar je mag nog steeds meepraten en je team helpen om te winnen!"
        ),
        RuleDisputeItem(
            game: "Janken",
            question: "Wat moet de volgende speler leggen als er een 5 wordt gespeeld?",
            verdict: "5 of LAGER!",
            verdictType: .rule,
            explanation: "In Janken (999 Games) draait de 5 de regel tijdelijk om: de volgende speler moet een kaart van 5 of lager spelen (en ook meerdere gelijke tegelijk mag!)."
        ),
        RuleDisputeItem(
            game: "Beverclan",
            question: "Wint bij Beverclan net als bij Beverbende de laagste score?",
            verdict: "NEE! Bij Beverclan wint de HOOGSTE score!",
            verdictType: .rule,
            explanation: "In tegenstelling tot Beverbende wil je bij Beverclan juist zoveel mogelijk punten verzamelen: 3 gelijke geeft +15 bonus, 4 gelijke +25 bonus en 5 gelijke betekent DIRECTE WINST van het hele spel!"
        ),
        RuleDisputeItem(
            game: "Codenames",
            question: "Hoeveel woorden mag een team raden bij een hint zoals 'Ruimte 2'?",
            verdict: "Maximaal 3 woorden (getal + 1)!",
            verdictType: .allowed,
            explanation: "Een team moet minstens 1 woord aanwijzen en mag maximaal het genoemde getal + 1 (dus 2 + 1 = 3) woorden aanwijzen om eventueel een gemist woord uit een eerdere ronde alsnog te raden."
        ),
        RuleDisputeItem(
            game: "Regenwormen",
            question: "Wat doet de optionele uitbreiding Regenwormen Extra?",
            verdict: "Stenen 11 & 13, 5 specialisten & 7 Raaf-fiches (+1 worm)",
            verdictType: .rule,
            explanation: "Met Regenwormen Extra (aan te zetten in het setup-scherm) komen stenen 11 en 13 erbij, plus 5 speciale figuren (o.a. Kloek tegen stelen, Wezel voor 1× hergooien, Gouden steen als 9e dobbelsteen en Raaf voor +1 wormfiches)."
        )
    ]

    private var filteredDisputes: [RuleDisputeItem] {
        disputes.filter { item in
            let matchesFilter = (selectedGameFilter == "Alle") || (item.game.localizedCaseInsensitiveContains(selectedGameFilter))
            if !matchesFilter { return false }

            if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                return true
            }

            let query = searchText.lowercased()
            return item.game.lowercased().contains(query) ||
                   item.question.lowercased().contains(query) ||
                   item.explanation.lowercased().contains(query) ||
                   item.verdict.lowercased().contains(query)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Zoekbalk
                searchHeader

                // Spel filter chips
                filterChips

                // Lijst met discussies en regels
                List {
                    Section {
                        ForEach(filteredDisputes) { item in
                            disputeCard(item)
                        }
                    } header: {
                        HStack {
                            Image(systemName: "scale.3d")
                                .foregroundColor(.blue)
                            Text("Wie heeft gelijk? (\(filteredDisputes.count) kwesties)")
                                .font(.caption)
                                .fontWeight(.bold)
                        }
                    }

                    if filteredDisputes.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "questionmark.folder")
                                .font(.system(size: 32))
                                .foregroundColor(.secondary)
                            Text("Geen discussies gevonden voor '\(searchText)'")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Spelregels & Scheidsrechter")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Search Header
    private var searchHeader: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)

            TextField("Zoek discussie, regel of uitzondering...", text: $searchText)
                .textFieldStyle(.plain)

            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    // MARK: - Filter Chips
    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(gameFilters, id: \.self) { filter in
                    let isSelected = selectedGameFilter == filter
                    Button(action: {
                        HapticManager.shared.light()
                        selectedGameFilter = filter
                    }) {
                        Text(filter)
                            .font(.caption)
                            .fontWeight(isSelected ? .bold : .medium)
                            .foregroundColor(isSelected ? .white : .primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(isSelected ? Color.blue : Color(UIColor.secondarySystemBackground))
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 6)
        }
    }

    // MARK: - Dispute Card
    private func disputeCard(_ item: RuleDisputeItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.game.uppercased())
                        .font(.system(size: 10, weight: .black))
                        .foregroundColor(.blue)

                    Text(item.question)
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                }

                Spacer()

                // Oordeel Badge
                HStack(spacing: 4) {
                    Image(systemName: item.verdictType.icon)
                        .font(.system(size: 10))
                    Text(item.verdictType.label)
                        .font(.system(size: 9, weight: .black))
                }
                .foregroundColor(item.verdictType.color)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(item.verdictType.color.opacity(0.12))
                .clipShape(Capsule())
            }

            Text(item.verdict)
                .font(.footnote)
                .fontWeight(.semibold)
                .foregroundColor(item.verdictType.color)

            Text(item.explanation)
                .font(.caption)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 4)
    }
}

struct GameRulesKnowledgeView_Previews: PreviewProvider {
    static var previews: some View {
        GameRulesKnowledgeView()
    }
}
