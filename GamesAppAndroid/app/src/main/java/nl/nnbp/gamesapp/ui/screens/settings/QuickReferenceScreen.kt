package nl.nnbp.gamesapp.ui.screens.settings

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.ExpandLess
import androidx.compose.material.icons.filled.ExpandMore
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import nl.nnbp.gamesapp.ui.theme.AccentOrange
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue

private data class QuickReferenceEntry(
    val title: String,
    val players: String,
    val scoreType: String,
    val rules: List<String>
)

private val quickReferenceEntries: List<QuickReferenceEntry> = listOf(
    QuickReferenceEntry(
        title = "30 Seconds",
        players = "4+ spelers (teams)",
        scoreType = "Eerste bij finish",
        rules = listOf(
            "Teamspel: 2, 3 of 4 teams met minimaal 2 spelers per team.",
            "Beurt: 1 speler omschrijft 5 begrippen in 30 seconden, teamgenoten raden.",
            "Omschrijver rouleert automatisch elke beurt binnen het team.",
            "Dobbelsteen (0, 1 of 2): Deze worp wordt afgetrokken van je aantal goed geraden namen.",
            "Stappen: max(0, geraden - dobbelsteen).",
            "Winnaar: Het eerste team dat de finish (bijv. 35 punten) bereikt!"
        )
    ),
    QuickReferenceEntry(
        title = "5 Torens",
        players = "2–5 spelers",
        scoreType = "Hoogste score wint",
        rules = listOf(
            "Doel: Bouw maximaal 5 torens (Snoep, Spook, Boom, Schroot, Zand) van 15 omlaag naar 0.",
            "Bieden: Elke ronde liggen 5 kaarten open; de hoogste bieder moet zijn geboden aantal direct bouwen.",
            "9-kaart: Mag op elk getal van dezelfde kleur (behalve op een 0).",
            "8-kaart: Elk getal van dezelfde kleur mag bovenop een 8 gelegd worden.",
            "0 (Torentop): Sluit een toren definitief af en verdubbelt alle punten in die toren (2 pt/kaart).",
            "Hoogste toren: +1 extra punt per kaart in je hoogste toren (3 pt/kaart met 0-top!).",
            "Afgebroken kaarten: -1, -2, -3, -4… strafpunten (-n×(n+1)/2)."
        )
    ),
    QuickReferenceEntry(
        title = "Balzakken",
        players = "2–8 spelers",
        scoreType = "Laagste score wint",
        rules = listOf(
            "Doel: Minste punten overhouden (einde bij 100 strafpunten).",
            "Kaarten: Balzakken van -1 (Bruisbal) t/m 11 (Blauwe Bal).",
            "De Swinger: Ruil je hand met een tegenspeler (0 pt als een ander Balzak roept).",
            "De Lul: Tegenstander pakt 2 kaarten (10 strafpunten als een ander Balzak roept!).",
            "BALZAK! roepen: Alleen tijdens je beurt met 5 punten of minder (zonder actiekaart).",
            "Goeie Balzak!: Roeper noteert 0 punten, overige spelers noteren handpunten.",
            "Valse Balzak!: Roeper krijgt 25 strafpunten! Laagste speler noteert 0 punten.",
            "Precies 69 punten: Strafpunten gaan terug naar 50!",
            "Precies 99 punten: Strafpunten gaan terug naar 75!"
        )
    ),
    QuickReferenceEntry(
        title = "Beverbende",
        players = "2–6 spelers",
        scoreType = "Laagste score wint",
        rules = listOf(
            "Doel: Houd aan het einde van het spel de laagste totaalscore over.",
            "Kaartwaardes: 0 t/m 9 (actiekaarten worden bij het einde vervangen door een dichte trekkaart).",
            "Kloppen: Zodra iemand denkt de laagste hand te hebben, klopt diegene voor de laatste beurt van de rest.",
            "Einde: Na het afgesproken aantal rondes wint de speler met de minste punten."
        )
    ),
    QuickReferenceEntry(
        title = "Bokken Schieten",
        players = "2–6 spelers",
        scoreType = "Hoogste score wint",
        rules = listOf(
            "Doel: Kom zo dicht mogelijk bij (of exact op) de waarde van de heuvelkaarten zonder te hoog te zitten.",
            "Heuvelkaarten: Voer tot 4 losse heuvelkaarten per spel/ronde in.",
            "Per spel of rondes: Kies vooraf of je een los spel (1 ronde, dichtstbij wint) of meerdere rondes speelt.",
            "Strafpunten: Gebruik de rode -1 en -5 knoppen voor minpunten."
        )
    ),
    QuickReferenceEntry(
        title = "Boonanza",
        players = "2–7 spelers",
        scoreType = "Meeste munten wint",
        rules = listOf(
            "Doel: Verzamel de meeste bonenmunten door slim bonen te planten, handelen en oogsten.",
            "Volgorde: Je mag de volgorde van je handkaarten nooit veranderen!",
            "Oogsten: Verkoop een bonenveld zodra je genoeg bonen van dezelfde soort hebt voor 1–4 munten.",
            "Einde: Nadat de trekstapel voor de 3e keer leeg is, telt iedereen zijn bonenmunten."
        )
    ),
    QuickReferenceEntry(
        title = "Carcassonne",
        players = "2–6 spelers",
        scoreType = "Hoogste score wint",
        rules = listOf(
            "Weg: 1 punt per tegel zodra de weg aan beide kanten is afgesloten.",
            "Stad: 2 punten per tegel + 2 punten per schild (afgesloten); aan het einde 1 pt per tegel/schild.",
            "Klooster: 9 punten zodra het klooster volledig omringd is (8 tegels eromheen).",
            "Weiland (boeren): 3 punten per aangrenzende afgebouwde stad aan het einde van het spel."
        )
    ),
    QuickReferenceEntry(
        title = "Catan",
        players = "2–6 spelers",
        scoreType = "Eerste bij 10 punten",
        rules = listOf(
            "Dorp = 1 punt • Stad = 2 punten • Overwinningspuntkaart = 1 punt.",
            "Langste Handelsroute (+2 pt): Minimaal 5 aaneengesloten straten (exclusief voor 1 speler).",
            "Grootste Riddermacht (+2 pt): Minimaal 3 gespeelde ridders (exclusief voor 1 speler).",
            "Winnaar: Wie tijdens zijn eigen beurt als eerste 10 overwinningspunten bereikt!"
        )
    ),
    QuickReferenceEntry(
        title = "Clever",
        players = "1–4 spelers",
        scoreType = "Hoogste score wint",
        rules = listOf(
            "5 kleurenbalken: Geel, Blauw, Groen, Oranje en Paars — elke kleur scoort op zijn eigen manier.",
            "Zilveren schaal: Dobbelstenen met een lagere waarde dan je gekozen steen gaan naar de andere spelers.",
            "Vossenbonus: Elke vrijgespeelde vos levert exact de score van jouw laagst scorende kleur op!",
            "Eindscore = som van de 5 kleuren + (aantal vossen × laagste kleur)."
        )
    ),
    QuickReferenceEntry(
        title = "Cranium",
        players = "4+ spelers (teams)",
        scoreType = "Eerste in Cranium Centrale",
        rules = listOf(
            "Teamspel: 2 tot 4 teams strijden op 4 verschillende breingebieden.",
            "🟡 Data Head: Trivia, weetjes, feiten & wetenschap.",
            "🔵 Creative Cat: Tekenen, kleien & sculpturen boetseren.",
            "🔴 Word Worm: Woordpuzzels, anagrammen & achterstevoren spellen.",
            "🟢 Star Performer: Uitbeelden, zingen, neuriën & typetjes nadoen.",
            "🟣 Club Cranium: Alle teams strijden tegelijk; winnaar pakt een bonuspunt!",
            "Timer: 60 seconden per opdracht.",
            "Winnaar: Eerste team in Cranium Centrale dat alle 4 de categorieën heeft voltooid!"
        )
    ),
    QuickReferenceEntry(
        title = "Crockinole",
        players = "2–4 spelers",
        scoreType = "Eerste 3 sets (100 pt)",
        rules = listOf(
            "Ringen: Binnenste gat (20) = 20 pt, binnenring = 15 pt, middenring = 10 pt, buitenring = 5 pt.",
            "Differentieel: Alleen het puntenverschil per ronde gaat naar de rondewinnaar.",
            "Set: 100 punten nodig om een set te winnen.",
            "Wedstrijd: Wie als eerste 3 sets wint, wint de wedstrijd!"
        )
    ),
    QuickReferenceEntry(
        title = "De Crew",
        players = "2–5 spelers",
        scoreType = "Coöperatief (missies)",
        rules = listOf(
            "Coöperatief slagenspel: Jullie winnen of verliezen samen elke missie (1 t/m 50).",
            "Communicatie: Praten over je kaarten is verboden — je mag 1x per missie één hint-fiche plaatsen.",
            "Raketkaarten (1–4) zijn altijd troef; de speler met de 4-raket is commandant.",
            "Logboek: Houd bij welke missies gehaald zijn en in hoeveel pogingen."
        )
    ),
    QuickReferenceEntry(
        title = "De Kwakzalvers van Kakelenburg",
        players = "2–4 spelers",
        scoreType = "Hoogste score na 9 rondes",
        rules = listOf(
            "9 rondes: Trek ingrediënten blind uit je zak en leg ze in je ketel.",
            "Explosie: Komt het totaal aan witte knalerwten boven de 7? Dan ontploft je ketel!",
            "Na explosie: Je moet kiezen — óf overwinningspunten óf ingrediënten kopen (niet allebei).",
            "Robijnen: Gebruik 2 robijnen om je druppel te verplaatsen of je flesje opnieuw te vullen."
        )
    ),
    QuickReferenceEntry(
        title = "De Zoektocht naar El Dorado",
        players = "2–4 spelers",
        scoreType = "Eerste over de finish",
        rules = listOf(
            "Deckbuilding-race: Speel kaarten om door jungle, water, woestijn en basiskampen te bewegen.",
            "Barrières: Wie een barrière opent, bewaart deze als tiebreaker bij een gelijke finish.",
            "Einde: De ronde wordt altijd afgemaakt nadat iemand El Dorado bereikt; bij gelijkspel wint degene met de meeste barrières."
        )
    ),
    QuickReferenceEntry(
        title = "Dizzle",
        players = "1–4 spelers",
        scoreType = "Hoogste score wint",
        rules = listOf(
            "Plaats dobbelstenen aangrenzend aan kruisjes op jouw levelkaart.",
            "Scoor punten met afgesloten velden/vlaggen, edelstenen, puzzelstukken en geopende sloten.",
            "Bommen: Wie als eerste een bom bereikt, kruist 'm aan — de andere spelers krijgen strafpunten!"
        )
    ),
    QuickReferenceEntry(
        title = "Duizenden",
        players = "2–6 spelers",
        scoreType = "Hoogste score (doel 1000)",
        rules = listOf(
            "Joker = 25 punten.",
            "Aas = 20 punten.",
            "Heer / Vrouw / Boer / 10 = 10 punten.",
            "Kaarten 4 t/m 9 = 5 punten.",
            "Schoppen 3 = 100 strafpunten (bij verlies)."
        )
    ),
    QuickReferenceEntry(
        title = "Fifty Fifty",
        players = "2–6 spelers",
        scoreType = "Laagste score wint",
        rules = listOf(
            "Speel met kaarten 1 t/m 50 en probeer zo weinig mogelijk strafkaarten te verzamelen.",
            "Kies voor een vast aantal rondes of speel door tot iemand de straflimiet bereikt.",
            "De speler met de minste strafkaarten aan het einde wint."
        )
    ),
    QuickReferenceEntry(
        title = "Flip 7",
        players = "2–12+ spelers",
        scoreType = "Eerste bij 200 pt wint",
        rules = listOf(
            "Draai kaarten om (0 t/m 12) zonder ooit een dubbel cijfer te krijgen — of stop op tijd om je punten te banken.",
            "Officiële telvolgorde: (1) Som van unieke cijferkaarten → (2) ×2 alléén op de cijferkaarten → (3) +2/+4/+6/+8/+10 modifiers → (4) +15 bonus bij 7 unieke cijferkaarten (Flip 7!).",
            "Bust (dubbel cijfer zonder Second Chance) = 0 punten voor de hele ronde (ook modifiers vervallen).",
            "Actiekaarten: Freeze (verplicht stoppen & banken), Flip Three (direct 3 kaarten trekken), Second Chance (beschermt 1x tegen bust).",
            "Zodra iemand aan het einde van een ronde 200+ punten heeft, wint de speler met de hoogste totaalscore!"
        )
    ),
    QuickReferenceEntry(
        title = "Jokeren",
        players = "2–6 spelers",
        scoreType = "Laagste strafscore wint",
        rules = listOf(
            "Leg combinaties op tafel: setjes (3 of 4 gelijke waarden) of straatjes (3+ opeenvolgende kaarten van dezelfde kleur).",
            "Wie als eerste al zijn kaarten kwijt is scoort 0 strafpunten.",
            "Overgebleven handkaarten: 2 t/m 10 = eigen waarde, Boer/Vrouw/Heer = 10 pt, Aas = 15 pt (of 10/11 pt), Joker = 25 pt (of 50 pt).",
            "In één keer uit (zonder eerder te hebben uitgelegd): strafpunten van alle overige spelers tellen dubbel (×2)!"
        )
    ),
    QuickReferenceEntry(
        title = "Amerikaans Jokeren",
        players = "2–8 spelers",
        scoreType = "Laagste strafscore wint",
        rules = listOf(
            "Speel 7 (of 10) vaste rondes met oplopende opdrachten (contracten): van 2× drietal tot 3× straat van 4.",
            "Je mag pas bijleggen op tafel zodra je zelf het volledige contract van die ronde hebt uitgelegd.",
            "Overgebleven handkaarten: 3–9 = 5 pt, 10/B/V/H = 10 pt, Aas = 15 pt, 2 (wild) = 20 pt, Joker = 25 of 50 pt.",
            "Na alle rondes wint de speler met de laagste totaalscore."
        )
    ),
    QuickReferenceEntry(
        title = "Schoppenvrouwen",
        players = "3–6 spelers (meestal 4)",
        scoreType = "Laagste strafscore wint",
        rules = listOf(
            "Anders dan Duizenden is Schoppenvrouwen (Hartenjagen / Hearts) een slagenspel waarbij je strafpunten moet ontwijken!",
            "Nederlandse variant (32 kaarten, 15 pt/ronde): elke ♥ = 1 pt (8×), Schoppen Vrouw (♠V) = 5 pt, Klaver Boer (♣B) = 2 pt.",
            "52-kaarten / Hearts variant (26 pt/ronde): elke ♥ = 1 pt (13×), Schoppen Vrouw (♠V) = 13 pt.",
            "Mars halen (Shoot the Moon): haalt 1 speler álle strafpunten in een ronde? Dan scoort die speler 0 en krijgen alle anderen +15 (of +26) pt!"
        )
    ),
    QuickReferenceEntry(
        title = "Verraders aan boord",
        players = "3–8 spelers",
        scoreType = "Teamwinst (Piraten vs Muiters)",
        rules = listOf(
            "Officiële 999 Games opstelling: 3–5 spelers = 1 Muiter; 6–8 spelers = 2 Muiters. Schatkist-doel: 3→5, 4→8, 5→11, 6→14, 7→17, 8→20 goudstukken.",
            "Plankkaarten in stapel: 12 (3 sp) oplopend met +2 per extra speler tot 22 (8 sp).",
            "Leg in je beurt een buitkaart gedekt in de schatkist (en bluf of vertel de waarde) óf speel een actiekaart.",
            "Bij 3 plankkaarten ga je overboord en onthul je jouw geheime rol — maar je blijft je team helpen!"
        )
    ),
    QuickReferenceEntry(
        title = "Janken",
        players = "2–6 spelers",
        scoreType = "Laagste strafscore wint (1 verliezer)",
        rules = listOf(
            "Elke speler start met 3 gedekte kaarten, 3 open kaarten daarbovenop en 3 handkaarten.",
            "Speel gelijk of hoger dan de aflegstapel (meerdere gelijke tegelijk mag!). Kun je niet? Pak de hele aflegstapel.",
            "De 5 keert om: de volgende speler moet 5 of lager spelen. 4 gelijke op een rij verwijdert de aflegstapel + extra beurt!",
            "Pas als hand én trekstapel leeg zijn speel je je 3 open kaarten en daarna blind je 3 gedekte kaarten. De laatste speler jankt (+1 strafpunt)!"
        )
    ),
    QuickReferenceEntry(
        title = "Beverclan",
        players = "2–6 spelers",
        scoreType = "Hoogste score wint! (5 gelijke = directe winst)",
        rules = listOf(
            "Grote broer van Beverbende, maar let op: bij Beverclan wint juist de HOOGSTE score!",
            "Elke speler bouwt een beverburcht van 5 kaarten (3 onder, 2 boven) met waarden 0 t/m 9.",
            "Setbonussen: 3 gelijke kaarten = +15 pt • 4 gelijke kaarten = +25 pt • 5 gelijke kaarten = DIRECTE WINST van het hele spel!",
            "Officieel speel je evenveel rondes als spelers (bij 2 spelers: 4 rondes)."
        )
    ),
    QuickReferenceEntry(
        title = "Codenames",
        players = "2–10 spelers (2 teams)",
        scoreType = "Teamwinst (Rood vs Blauw)",
        rules = listOf(
            "5×5 raster van 25 woordkaarten. Alleen de 2 spelleiders (Spymasters) zien de geheime sleutelkaart.",
            "Beginnend team zoekt 9 eigen agenten, andere team 8. Verder zijn er 7 neutrale omstanders en 1 zwarte Huurmoordenaar.",
            "Geef een hint van exact 1 woord + 1 getal (bijv. 'Oceaan 3'). Het team mag maximaal dit getal + 1 woorden aanwijzen.",
            "Raak je de zwarte Huurmoordenaar? Dan verliest jouw team het potje onmiddellijk!"
        )
    ),
    QuickReferenceEntry(
        title = "Flits",
        players = "3–6 spelers",
        scoreType = "Eerste bij 3 punten wint",
        rules = listOf(
            "Speel in je beurt 1 kaart met een hogere waarde dan de aflegstapel, OF een kaart met een ster in dezelfde kleur (waarde mag dan ook lager zijn!).",
            "Jokers hebben geen waarde maar tonen alle kleuren sterren.",
            "Kun of wil je niet spelen? Dan pas je voor de rest van deze ronde.",
            "Rondewinst (+1 punt): De laatste speler die overblijft OF de speler die als eerste zijn laatste kaart uitspeelt.",
            "Winnaar: Wie als eerste 3 punten behaalt, wint het spel!"
        )
    ),
    QuickReferenceEntry(
        title = "Jatten",
        players = "2–6 spelers",
        scoreType = "Eerste 6 dezelfde",
        rules = listOf(
            "Doel: Als eerste 6 kaarten van dezelfde waarde verzamelen!",
            "Einde: Het spel stopt direct zodra iemand 6 dezelfde heeft.",
            "Beurt 1: Leg 1 kaart uit je hand open in je verzameling.",
            "Beurt 2: Steel kaarten blind uit de hand van 1 tegenstander.",
            "Pas op: Trek je 2 dezelfde waarden tijdens het jatten? Beurt voorbij en buit terug!",
            "Oplichter: Steel 1 open kaart naar keuze uit de verzameling van het slachtoffer."
        )
    ),
    QuickReferenceEntry(
        title = "Keer op Keer",
        players = "1–6 spelers",
        scoreType = "Hoogste score wint",
        rules = listOf(
            "Begin altijd in de middelste H-kolom; volgende kruisjes moeten grenzen aan een bestaand kruisje.",
            "Kleurbonus: Volle kleur levert 5 punten op (eerste speler) of 3 punten (latere spelers).",
            "Kolommen: Kolom vol? Scoor de bovenste waarde (eerste) of onderste waarde (later).",
            "Eindscore = kolommen + kleurbonussen + overgebleven jokers (+1) − open sterren (-2)."
        )
    ),
    QuickReferenceEntry(
        title = "Keezen",
        players = "2–6 spelers",
        scoreType = "Eerste alle pionnen thuis",
        rules = listOf(
            "Aas / Heer: Pion op het bord zetten (of 1 stap met Aas).",
            "4: Verplicht 4 stappen achteruit!",
            "7: Mag worden opgesplitst over twee pionnen.",
            "Boer: Ruil een eigen pion met een pion van een ander.",
            "Teamspel: Zodra jouw pionnen binnen zijn, help je je teamgenoot!"
        )
    ),
    QuickReferenceEntry(
        title = "Kippen Schikken",
        players = "2–4 spelers",
        scoreType = "Hoogste score wint",
        rules = listOf(
            "Einde zodra alle 12 kaarten in elk kippenhok open liggen. Alleen horizontaal & verticaal telt — diagonaal telt NOOIT mee!",
            "🐔 Hen (groepen naast elkaar): 1 hen = 1 pt, 2 = 3 pt, 3 = 6 pt, 4 = 10 pt, 5 = 15 pt, 6+ = 21 pt (meerdere groepen apart tellen).",
            "🐥 Kuiken: +5 pt per paar naast elkaar (alleenstaand = 0 pt; 3 op rij = 1 paar = 5 pt; elk kuiken telt maar in 1 paar).",
            "🐓 Haan: +4 pt als geen andere haan in dezelfde rij én kolom ligt; bij 2+ hanen in dezelfde rij/kolom scoren ze allemaal 0 pt!",
            "🥚 Eieren: mogen overal liggen, 1 punt per afgebeeld ei (1, 2 of 3 pt).",
            "🪺 Kloek: +1 punt voor elk ei op horizontaal/verticaal aangrenzende kaarten.",
            "🤒 Zieke kip: −2 pt zonder dierenarts ernaast, maar +6 pt als er horizontaal/verticaal een dierenarts naast ligt!",
            "👩‍⚕️ Dierenarts: zelf 0 pt; geneest elke aangrenzende zieke kip (meerdere artsen bij 1 kip geven geen extra punten)."
        )
    ),
    QuickReferenceEntry(
        title = "Koehandel",
        players = "3–5 spelers",
        scoreType = "Hoogste eindscore wint",
        rules = listOf(
            "Verzamel zoveel mogelijk complete dierkwartetten (4 dezelfde dieren) via veilen en koehandelen.",
            "Dierwaardes: Haan (10), Gans (40), Kat (90), Hond (160), Schaap (250), Geit (350), Ezel (500), Varken (650), Koe (800), Paard (1000).",
            "Geld op hand telt aan het einde NIET mee voor je score!",
            "Eindscore = (som van je complete kwartet-waardes) × (aantal complete kwartetten)."
        )
    ),
    QuickReferenceEntry(
        title = "L.A.M.A.",
        players = "2–6 spelers",
        scoreType = "Laagste score wint (<40)",
        rules = listOf(
            "Speel dezelfde waarde of 1 hoger (op een 6 mag een Lama; op een Lama mag een 1).",
            "Unieke kaarten: Elke kaartwaarde op hand telt maar 1x aan het einde van de ronde (1–6 = waarde, Lama = 10 pt).",
            "Fiches: Wit fiche = 1 strafpunt, Zwart fiche = 10 strafpunten (10 witte mag je altijd wisselen voor 1 zwarte).",
            "Uitgespeeld: Leg je al je kaarten weg? Dan mag je 1 fiche (wit óf zwart!) inleveren.",
            "Einde: Zodra iemand 40+ strafpunten heeft; de speler met de minste punten wint."
        )
    ),
    QuickReferenceEntry(
        title = "Lama Cadabra",
        players = "2–6 spelers",
        scoreType = "Laagste score wint",
        rules = listOf(
            "Magische variant van L.A.M.A. met toverkaarten en extra fiches.",
            "Elke unieke overgebleven kaartwaarde kost strafpunten; speel je hand leeg om fiches kwijt te raken.",
            "Zodra iemand de straflimiet (standaard 40 pt) bereikt, wint de speler met de laagste score."
        )
    ),
    QuickReferenceEntry(
        title = "Ligretto",
        players = "2–8 spelers",
        scoreType = "Hoogste score (doel 99)",
        rules = listOf(
            "Iedereen speelt tegelijk: leg kaarten van 1 t/m 10 op kleur in het midden.",
            "Ronde voorbij zodra iemand zijn Ligretto-stapel leeg heeft en 'Ligretto stop!' roept.",
            "Puntentelling per ronde: +1 punt per gespeelde kaart in het midden, −2 punten per overgebleven kaart op je Ligretto-stapel.",
            "Wie als eerste 99 punten (of gekozen doel) haalt, wint!"
        )
    ),
    QuickReferenceEntry(
        title = "Love Letter",
        players = "2–6 spelers",
        scoreType = "Meeste fiches wint",
        rules = listOf(
            "Doel: Zorg dat jouw liefdesbrief de Prinses bereikt!",
            "Beurt: Trek 1 kaart en speel 1 van je 2 kaarten uit.",
            "Ronde winnen: Enige overgebleven speler OF hoogste handkaart als de trekstapel leeg is.",
            "Sets: Kies bij setup uit Standaard (21 kaarten), Premium (25), Premium+ (26) of stel je eigen set samen.",
            "9: Bisschop (1x) - Raad handkaart; juist levert +1 token op (speler trekt nieuw).",
            "9: Prinses (1x) - Uitgeschakeld als je haar speelt of aflegt.",
            "8: Gravin (1x) - Verplicht spelen als je Koning of Prins hebt.",
            "7: Koning (1x) - Ruil je handkaart met een medespeler.",
            "7: Koningin (1x) - Vergelijk handkaarten; hoogste nummer ligt eruit.",
            "6: Kanonnier (1x) - Uitgeschakeld met deze in je aflegstapel levert +1 token op.",
            "6: Kanselier (2x) - Trek 2 kaarten, houd er 1 en leg er 2 onderop de trekstapel.",
            "5: Graaf (2x) - +1 waarde per graaf in je aflegstapel bij eindtelling.",
            "5: Prins (2x) - Handkaart afleggen en een nieuwe kaart pakken.",
            "4: Kamermeisje (2x) - Beschermd tegen acties tot je volgende beurt.",
            "3: Baron (2x) - Vergelijk handkaarten; laagste getal ligt eruit.",
            "2: Kardinaal (2x) - 2 spelers ruilen van hand, bekijk er stiekem één van.",
            "2: Priester (2x) - Bekijk stiekem de handkaart van een medespeler.",
            "1: Wachter (6x) - Raad de handkaart van een speler; juist = uitgeschakeld.",
            "0: Joker / Nar (1x) - Kies een speler; wint diegene dan krijg jij ook +1 token.",
            "0: Moordenaar (1x) - Wie een Wachter op jou speelt ligt er direct uit.",
            "0: Spion (2x) - +1 token als niemand anders een spion speelt of aflegt."
        )
    ),
    QuickReferenceEntry(
        title = "Monopoly Deal",
        players = "2–5 spelers",
        scoreType = "Eerste 3 complete sets",
        rules = listOf(
            "Doel: Verzamel als eerste 3 complete stratensets in verschillende kleuren!",
            "Beurt: Trek 2 kaarten (of 5 bij lege hand), speel max. 3 kaarten, houd max. 7 kaarten over.",
            "Set-groottes: 2 kaarten (Bruin, Donkerblauw, Nuts), 3 kaarten (Lichtblauw, Roze, Oranje, Rood, Geel, Groen), 4 kaarten (Stations).",
            "Betalen: Alleen vanaf tafel (bank of straten) — nooit uit je hand en nooit wisselgeld terug!",
            "Deal Breaker: Steel een complete set van een tegenstander.",
            "Zeg gewoon Nee!: Blokkeert op elk moment een actiekaart (ook buiten je beurt en ook een andere 'Nee!')."
        )
    ),
    QuickReferenceEntry(
        title = "Nmbr9",
        players = "1–6 spelers",
        scoreType = "Hoogste score wint",
        rules = listOf(
            "Bouw cijfertegels (0–9) in lagen omhoog; een tegel op een hogere laag moet op minstens 2 tegels rusten en mag nooit overhangen.",
            "Laag 0 (grond) = 0 punten • Laag 1 = 1× cijfer • Laag 2 = 2× cijfer • Laag 3 = 3× cijfer, enz.",
            "Na 20 getrokken kaarten telt iedereen zijn totaalscore."
        )
    ),
    QuickReferenceEntry(
        title = "Pig Hole",
        players = "2–6 spelers",
        scoreType = "Eerste 0 varkentjes",
        rules = listOf(
            "Start: Totaal 60 varkentjes verdeeld over het aantal spelers (bijv. 4 spelers = 15 elk, 3 = 20 elk).",
            "Doel: Als eerste al je varkentjes kwijtraken!",
            "Ronde 1: Iedereen gooit maximaal 1x • Ronde 2: max. 2x • Ronde 3+: gooi zovaak door als je durft!",
            "Gooi 1 t/m 5: Zet 1 varkentje in het bijbehorende vakje.",
            "Vakje bezet? Pech! Pak alle varkentjes op dat vakje op, beurt voorbij!",
            "Gooi een 6 (Varkensgat): Gooi 1 varkentje door het gat, permanent kwijt!",
            "Winnaar: Degene die als eerste op 0 varkentjes komt."
        )
    ),
    QuickReferenceEntry(
        title = "Quickstop",
        players = "2–8 spelers",
        scoreType = "Laagste score wint",
        rules = listOf(
            "Doel: Zo min mogelijk strafpunten (bliksemschichten ⚡️) verzamelen; minste strafpunten wint!",
            "Kaarten: Elke speler start elke ronde met 5 letterkaarten.",
            "Spelverloop: Roep zo snel mogelijk een passend woord bij het thema en leg je letter af.",
            "Wissel van thema: Na 3 goede antwoorden wordt het volgende thema voorgelezen.",
            "Rondewinst: Wie als eerste al zijn handkaarten kwijt is, krijgt 0 strafpunten.",
            "Strafpunten: Overige spelers tellen de bliksems ⚡️ op hun overgebleven handkaarten.",
            "Einde spel: Zodra iemand 40 strafpunten (of gekozen limiet) bereikt."
        )
    ),
    QuickReferenceEntry(
        title = "Qwinto",
        players = "1–6 spelers",
        scoreType = "Hoogste score wint",
        rules = listOf(
            "Gooi 1, 2 of 3 gekleurde dobbelstenen; schrijf de som in een rij van één van de gegooide kleuren.",
            "Getallen in elke rij moeten van links naar rechts strikt oplopen; in een kolom mogen geen dubbele getallen staan.",
            "Volle rij: Het meest rechtse getal telt als score! Onvolledige rij: 1 punt per ingevuld vakje.",
            "Vijfhoeken: Is een hele verticale kolom gevuld? Dan scoor je het getal in de vijfhoek extra!",
            "Misworp: −5 punten. Het spel eindigt bij 2 volle rijen of 4 misworpen."
        )
    ),
    QuickReferenceEntry(
        title = "Qwixx",
        players = "2–5 spelers",
        scoreType = "Hoogste score wint",
        rules = listOf(
            "Rijen: Rood & Geel lopen op (2 ➔ 12), Groen & Blauw lopen af (12 ➔ 2).",
            "Aankruisen: Altijd van links naar rechts; overgeslagen getallen mag je niet meer aankruisen.",
            "Rij sluiten: Minstens 5 kruisjes in die rij + het laatste getal (12 of 2) aankruisen.",
            "Misworp: -5 punten als je tijdens je beurt als actieve speler niets kunt of wilt aankruisen.",
            "Puntentelling per rij: 1x=1pt, 2x=3pt, 3x=6pt, 4x=10pt, ..., 12x=78pt (n×(n+1)/2).",
            "Einde: Zodra 2 rijen gesloten zijn of iemand 4 misworpen heeft."
        )
    ),
    QuickReferenceEntry(
        title = "Regenwormen",
        players = "2–7 spelers",
        scoreType = "Meeste wormen wint",
        rules = listOf(
            "Gooi de 8 dobbelstenen en leg per worp alle stenen van één nog niet gekozen waarde opzij (worm = 5).",
            "Je moet minstens één worm hebben gegooid om een tegel (21–36) van de tafel of bovenop de stapel van een ander te pakken.",
            "Mislukte worp: Leg je bovenste tegel terug op tafel en draai de hoogste vrije tegel op tafel om.",
            "Optionele uitbreiding (Regenwormen Extra): Voegt stenen 11 & 13 (elk 1 worm), 7 Raaf-wormfiches (+1 worm elk) en 5 specialisten (Ingeblikte worm, Kloek, Raaf, Wezel & Gouden steen) toe.",
            "Winnaar: Wie na de laatste tegel de meeste regenwormen heeft verzameld!"
        )
    ),
    QuickReferenceEntry(
        title = "Risk",
        players = "2–6 spelers",
        scoreType = "Werelddominantie / Opdracht",
        rules = listOf(
            "Versterking: Aantal gebieden ÷ 3 (minimaal 3 legers) + continentbonussen + ingeleverde kaarten-sets.",
            "Aanval: Aanvaller gooit max. 3 dobbelstenen, verdediger max. 2; bij gelijk oog wint de verdediger!",
            "Winnaar: Wie zijn geheime opdracht voltooit of de hele wereld verovert."
        )
    ),
    QuickReferenceEntry(
        title = "Saboteur",
        players = "3–10 spelers",
        scoreType = "Meeste goudklompjes (3 rondes)",
        rules = listOf(
            "Geheime rollen: Goudzoekers bouwen een tunnel naar het goud; Saboteurs proberen dit te verhinderen.",
            "Rondewinst Goudzoekers: Verdelen goudkaarten (1–3 klompjes) beginnend bij de vinder.",
            "Rondewinst Saboteurs: 1 saboteur = 4 klompjes, 2–3 saboteurs = 3 elk, 4 saboteurs = 2 elk.",
            "Na 3 rondes wint de speler met de meeste goudklompjes."
        )
    ),
    QuickReferenceEntry(
        title = "Take 5!",
        players = "2–10 spelers",
        scoreType = "Laagste score wint (<66)",
        rules = listOf(
            "Iedereen kiest tegelijk 1 kaart; deze worden van laag naar hoog aangelegd op de rij met het dichtstbijzijnde lagere getal.",
            "6e kaart: Moet je de 6e kaart in een rij leggen? Dan pak je de eerste 5 kaarten (met stierenkoppen) als strafpunten!",
            "Lager dan alle rijen: Kies zelf een hele rij om op te pakken en start die rij opnieuw met jouw lage kaart.",
            "Einde: Zodra iemand 66 stierenkoppen heeft — de speler met de minste stierenkoppen wint!"
        )
    ),
    QuickReferenceEntry(
        title = "Ticket to Ride",
        players = "2–5 spelers",
        scoreType = "Hoogste score wint",
        rules = listOf(
            "Doel: Meeste punten scoren met treinroutes en bestemmingskaarten.",
            "Routepunten: 1 wagon=1pt, 2=2pt, 3=4pt, 4=7pt, 5=10pt, 6=15pt, 8=21pt.",
            "Voltooide tickets: Leveren de aangegeven punten op.",
            "Mislukte tickets: Punten worden als strafpunten afgetrokken.",
            "Langste aaneengesloten route: +10 bonuspunten.",
            "Globetrotter (meeste voltooide tickets): +10 bonuspunten.",
            "Ongebruikte stations: 4 punten per station (max. 12 pt)."
        )
    ),
    QuickReferenceEntry(
        title = "Valse Motten",
        players = "3–5 spelers",
        scoreType = "Laagste score wint",
        rules = listOf(
            "Valsspelen mag (en moet voor de Valse Mot!), behalve voor de Bewakingskever!",
            "Strafpunten per overgebleven kaart: Valse Mot = 10 pt, Actiekaart = 5 pt, Cijferkaart = 1 pt.",
            "Kies vooraf tussen een verlieslimiet of een vast aantal rondes — meeste minpunten verliest!"
        )
    ),
    QuickReferenceEntry(
        title = "Weerwolven van Wakkerdam",
        players = "6–16 spelers",
        scoreType = "Teamwinst (Dorp vs. Wolven)",
        rules = listOf(
            "Nacht: De spelleider roept de rollen wakker (Ziener, Weerwolven, Heks, Cupido, enz.).",
            "Dag: Het dorp ontwaakt, ziet het slachtoffer en stemt gezamenlijk één verdachte weg.",
            "Winst Dorp: Alle Weerwolven zijn uitgeschakeld.",
            "Winst Weerwolven: Alle onschuldige burgers zijn uitgeschakeld (of wolven zijn in de meerderheid)."
        )
    ),
    QuickReferenceEntry(
        title = "Wingspan",
        players = "1–5 spelers",
        scoreType = "Hoogste score wint",
        rules = listOf(
            "4 rondes (8, 7, 6 en 5 acties): Vogels spelen, Voedsel pakken, Eieren leggen of Vogelkaarten trekken.",
            "Eindtelling (6 categorieën): Vogelpunten + Bonuskaarten + Einde-ronde doelen + Eieren (1 pt) + Voedsel op kaarten (1 pt) + Weggestopte kaarten (1 pt).",
            "Gelijkspel: Speler met het meeste ongebruikte voedsel wint."
        )
    ),
    QuickReferenceEntry(
        title = "Wizard",
        players = "3–6 spelers",
        scoreType = "Hoogste score wint",
        rules = listOf(
            "Ronde 1 krijgt iedereen 1 kaart, ronde 2 twee kaarten, enz. (3 sp=20 r, 4 sp=15 r, 5 sp=12 r, 6 sp=10 r).",
            "Voorspel vooraf hoeveel slagen je gaat halen; kleur bekennen is verplicht (behalve met Tovenaar of Nar).",
            "Exact goed geboden: 20 punten + 10 punten per gehaalde slag!",
            "Fout geboden: −10 punten per slag verschil (te veel of te weinig)."
        )
    )
)

private fun stripQuickRefArticle(title: String): String {
    val trimmed = title.trim()
    val lower = trimmed.lowercase()
    val articles = listOf("de ", "het ", "een ", "'t ", "the ", "a ", "an ")
    for (article in articles) {
        if (lower.startsWith(article)) {
            return lower.removePrefix(article).trim()
        }
    }
    return lower
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun QuickReferenceScreen(
    onNavigateBack: () -> Unit
) {
    var searchQuery by remember { mutableStateOf("") }
    var expandedTitles by remember { mutableStateOf(setOf<String>()) }

    val sortedEntries = remember {
        quickReferenceEntries.sortedWith(
            compareBy<QuickReferenceEntry> { stripQuickRefArticle(it.title) }
                .thenBy { it.title.lowercase() }
        )
    }

    val filteredEntries = remember(searchQuery) {
        val q = searchQuery.trim()
        if (q.isEmpty()) {
            sortedEntries
        } else {
            sortedEntries.filter { entry ->
                entry.title.contains(q, ignoreCase = true) ||
                    entry.players.contains(q, ignoreCase = true) ||
                    entry.scoreType.contains(q, ignoreCase = true) ||
                    entry.rules.any { it.contains(q, ignoreCase = true) }
            }
        }
    }

    LaunchedEffect(searchQuery) {
        val q = searchQuery.trim()
        expandedTitles = if (q.isEmpty()) {
            emptySet()
        } else if (filteredEntries.size <= 3) {
            filteredEntries.map { it.title }.toSet()
        } else {
            expandedTitles
        }
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Text(
                        text = "Spelregels & Quick Reference",
                        style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold)
                    )
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                            contentDescription = "Terug"
                        )
                    }
                }
            )
        }
    ) { paddingValues ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
        ) {
            // Zoekbalk altijd bovenaan
            OutlinedTextField(
                value = searchQuery,
                onValueChange = { searchQuery = it },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 8.dp),
                placeholder = { Text("Zoek op spel of regel...") },
                leadingIcon = {
                    Icon(Icons.Default.Search, contentDescription = null)
                },
                trailingIcon = {
                    if (searchQuery.isNotEmpty()) {
                        IconButton(onClick = { searchQuery = "" }) {
                            Icon(Icons.Default.Close, contentDescription = "Wis zoekopdracht")
                        }
                    }
                },
                singleLine = true,
                shape = RoundedCornerShape(14.dp)
            )

            Text(
                text = "${filteredEntries.size} van ${quickReferenceEntries.size} spellen",
                style = MaterialTheme.typography.labelMedium,
                color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.6f),
                modifier = Modifier.padding(horizontal = 20.dp, vertical = 4.dp)
            )

            if (filteredEntries.isEmpty()) {
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(32.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Icon(
                            imageVector = Icons.Default.Search,
                            contentDescription = null,
                            modifier = Modifier.size(48.dp),
                            tint = Color.Gray
                        )
                        Spacer(modifier = Modifier.height(10.dp))
                        Text(
                            text = "Geen spelregels gevonden",
                            style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold)
                        )
                        Spacer(modifier = Modifier.height(4.dp))
                        Text(
                            text = "Geen resultaten voor \"$searchQuery\". Probeer een andere spelnaam of zoekterm.",
                            style = MaterialTheme.typography.bodySmall,
                            color = Color.Gray
                        )
                    }
                }
            } else {
                LazyColumn(
                    modifier = Modifier.fillMaxSize(),
                    contentPadding = PaddingValues(horizontal = 16.dp, vertical = 8.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    items(filteredEntries, key = { it.title }) { entry ->
                        val isExpanded = expandedTitles.contains(entry.title)
                        Card(
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(14.dp),
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                        ) {
                            Column(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable {
                                        expandedTitles = if (isExpanded) {
                                            expandedTitles - entry.title
                                        } else {
                                            expandedTitles + entry.title
                                        }
                                    }
                                    .padding(14.dp)
                            ) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.SpaceBetween
                                ) {
                                    Text(
                                        text = entry.title,
                                        style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
                                        modifier = Modifier.weight(1f)
                                    )
                                    Icon(
                                        imageVector = if (isExpanded) Icons.Default.ExpandLess else Icons.Default.ExpandMore,
                                        contentDescription = null,
                                        tint = Color.Gray
                                    )
                                }

                                AnimatedVisibility(visible = isExpanded) {
                                    Column(
                                        modifier = Modifier.padding(top = 10.dp),
                                        verticalArrangement = Arrangement.spacedBy(6.dp)
                                    ) {
                                        Row(
                                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                                            modifier = Modifier.padding(bottom = 4.dp)
                                        ) {
                                            Box(
                                                modifier = Modifier
                                                    .clip(RoundedCornerShape(8.dp))
                                                    .background(PrimaryBlue.copy(alpha = 0.14f))
                                                    .padding(horizontal = 8.dp, vertical = 3.dp)
                                            ) {
                                                Text(
                                                    text = entry.players,
                                                    fontSize = 11.sp,
                                                    fontWeight = FontWeight.SemiBold,
                                                    color = PrimaryBlue
                                                )
                                            }
                                            Box(
                                                modifier = Modifier
                                                    .clip(RoundedCornerShape(8.dp))
                                                    .background(AccentOrange.copy(alpha = 0.14f))
                                                    .padding(horizontal = 8.dp, vertical = 3.dp)
                                            ) {
                                                Text(
                                                    text = entry.scoreType,
                                                    fontSize = 11.sp,
                                                    fontWeight = FontWeight.SemiBold,
                                                    color = AccentOrange
                                                )
                                            }
                                        }

                                        entry.rules.forEach { rule ->
                                            Row(
                                                verticalAlignment = Alignment.Top,
                                                horizontalArrangement = Arrangement.spacedBy(6.dp)
                                            ) {
                                                Text(
                                                    text = "•",
                                                    style = MaterialTheme.typography.bodySmall.copy(fontWeight = FontWeight.Bold),
                                                    color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.7f)
                                                )
                                                Text(
                                                    text = rule,
                                                    style = MaterialTheme.typography.bodySmall,
                                                    color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.8f)
                                                )
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
