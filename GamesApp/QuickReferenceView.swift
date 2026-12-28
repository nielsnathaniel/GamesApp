import SwiftUI

struct QuickReferenceGameEntry: Identifiable {
    let id: String
    let title: String
    let players: String
    let scoreType: String
    let rules: [String]
}

struct SpelregelsQuickReferenceView: View {
    @State private var searchText: String = ""
    @State private var expandedIDs: Set<String> = []

    private let entries: [QuickReferenceGameEntry] = [
        QuickReferenceGameEntry(
            id: "30 Seconds",
            title: "30 Seconds",
            players: "4+ spelers (teams)",
            scoreType: "Eerste bij finish",
            rules: [
                "Teamspel: 2, 3 of 4 teams met minimaal 2 spelers per team.",
                "Beurt: 1 speler omschrijft 5 begrippen in 30 seconden, teamgenoten raden.",
                "Omschrijver rouleert automatisch elke beurt binnen het team.",
                "Dobbelsteen (0, 1 of 2): Deze worp wordt afgetrokken van je aantal goed geraden namen.",
                "Stappen: max(0, geraden - dobbelsteen).",
                "Winnaar: Het eerste team dat de finish (bijv. 35 punten) bereikt!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "5 Torens",
            title: "5 Torens",
            players: "2–5 spelers",
            scoreType: "Hoogste score wint",
            rules: [
                "Doel: Bouw maximaal 5 torens (Snoep, Spook, Boom, Schroot, Zand) van 15 omlaag naar 0.",
                "Bieden: Elke ronde liggen 5 kaarten open; de hoogste bieder moet zijn geboden aantal direct bouwen.",
                "9-kaart: Mag op elk getal van dezelfde kleur (behalve op een 0).",
                "8-kaart: Elk getal van dezelfde kleur mag bovenop een 8 gelegd worden.",
                "0 (Torentop): Sluit een toren definitief af en verdubbelt alle punten in die toren (2 pt/kaart).",
                "Hoogste toren: +1 extra punt per kaart in je hoogste toren (3 pt/kaart met 0-top!).",
                "Afgebroken kaarten: -1, -2, -3, -4… strafpunten (-n×(n+1)/2)."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Balzakken",
            title: "Balzakken",
            players: "2–8 spelers",
            scoreType: "Laagste score wint",
            rules: [
                "Doel: Minste punten overhouden (einde bij 100 strafpunten).",
                "Kaarten: Balzakken van -1 (Bruisbal) t/m 11 (Blauwe Bal).",
                "De Swinger: Ruil je hand met een tegenspeler (0 pt als een ander Balzak roept).",
                "De Lul: Tegenstander pakt 2 kaarten (10 strafpunten als een ander Balzak roept!).",
                "BALZAK! roepen: Alleen tijdens je beurt met 5 punten of minder (zonder actiekaart).",
                "Goeie Balzak!: Roeper noteert 0 punten, overige spelers noteren handpunten.",
                "Valse Balzak!: Roeper krijgt 25 strafpunten! Laagste speler noteert 0 punten.",
                "Precies 69 punten: Strafpunten gaan terug naar 50!",
                "Precies 99 punten: Strafpunten gaan terug naar 75!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Beverbende",
            title: "Beverbende",
            players: "2–6 spelers",
            scoreType: "Laagste score wint",
            rules: [
                "Doel: Houd aan het einde van het spel de laagste totaalscore over.",
                "Kaartwaardes: 0 t/m 9 (actiekaarten worden bij het einde vervangen door een dichte trekkaart).",
                "Kloppen: Zodra iemand denkt de laagste hand te hebben, klopt diegene voor de laatste beurt van de rest.",
                "Einde: Na het afgesproken aantal rondes wint de speler met de minste punten."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Bokken Schieten",
            title: "Bokken Schieten",
            players: "2–6 spelers",
            scoreType: "Hoogste score wint",
            rules: [
                "Doel: Kom zo dicht mogelijk bij (of exact op) de waarde van de heuvelkaarten zonder te hoog te zitten.",
                "Heuvelkaarten: Voer tot 4 losse heuvelkaarten per spel/ronde in.",
                "Per spel of rondes: Kies vooraf of je een los spel (1 ronde, dichtstbij wint) of meerdere rondes speelt.",
                "Strafpunten: Gebruik de rode -1 en -5 knoppen voor minpunten."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Boonanza",
            title: "Boonanza",
            players: "2–7 spelers",
            scoreType: "Meeste munten wint",
            rules: [
                "Doel: Verzamel de meeste bonenmunten door slim bonen te planten, handelen en oogsten.",
                "Volgorde: Je mag de volgorde van je handkaarten nooit veranderen!",
                "Oogsten: Verkoop een bonenveld zodra je genoeg bonen van dezelfde soort hebt voor 1–4 munten.",
                "Einde: Nadat de trekstapel voor de 3e keer leeg is, telt iedereen zijn bonenmunten."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Carcassonne",
            title: "Carcassonne",
            players: "2–6 spelers",
            scoreType: "Hoogste score wint",
            rules: [
                "Weg: 1 punt per tegel zodra de weg aan beide kanten is afgesloten.",
                "Stad: 2 punten per tegel + 2 punten per schild (afgesloten); aan het einde 1 pt per tegel/schild.",
                "Klooster: 9 punten zodra het klooster volledig omringd is (8 tegels eromheen).",
                "Weiland (boeren): 3 punten per aangrenzende afgebouwde stad aan het einde van het spel."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Catan",
            title: "Catan",
            players: "2–6 spelers",
            scoreType: "Eerste bij 10 punten",
            rules: [
                "Dorp = 1 punt • Stad = 2 punten • Overwinningspuntkaart = 1 punt.",
                "Langste Handelsroute (+2 pt): Minimaal 5 aaneengesloten straten (exclusief voor 1 speler).",
                "Grootste Riddermacht (+2 pt): Minimaal 3 gespeelde ridders (exclusief voor 1 speler).",
                "Winnaar: Wie tijdens zijn eigen beurt als eerste 10 overwinningspunten bereikt!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Clever",
            title: "Clever",
            players: "1–4 spelers",
            scoreType: "Hoogste score wint",
            rules: [
                "5 kleurenbalken: Geel, Blauw, Groen, Oranje en Paars — elke kleur scoort op zijn eigen manier.",
                "Zilveren schaal: Dobbelstenen met een lagere waarde dan je gekozen steen gaan naar de andere spelers.",
                "Vossenbonus: Elke vrijgespeelde vos levert exact de score van jouw laagst scorende kleur op!",
                "Eindscore = som van de 5 kleuren + (aantal vossen × laagste kleur)."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Cranium",
            title: "Cranium",
            players: "4+ spelers (teams)",
            scoreType: "Eerste in Cranium Centrale",
            rules: [
                "Teamspel: 2 tot 4 teams strijden op 4 verschillende breingebieden.",
                "🟡 Data Head: Trivia, weetjes, feiten & wetenschap.",
                "🔵 Creative Cat: Tekenen, kleien & sculpturen boetseren.",
                "🔴 Word Worm: Woordpuzzels, anagrammen & achterstevoren spellen.",
                "🟢 Star Performer: Uitbeelden, zingen, neuriën & typetjes nadoen.",
                "🟣 Club Cranium: Alle teams strijden tegelijk; winnaar pakt een bonuspunt!",
                "Timer: 60 seconden per opdracht.",
                "Winnaar: Eerste team in Cranium Centrale dat alle 4 de categorieën heeft voltooid!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Crockinole",
            title: "Crockinole",
            players: "2–4 spelers",
            scoreType: "Eerste 3 sets (100 pt)",
            rules: [
                "Ringen: Binnenste gat (20) = 20 pt, binnenring = 15 pt, middenring = 10 pt, buitenring = 5 pt.",
                "Differentieel: Alleen het puntenverschil per ronde gaat naar de rondewinnaar.",
                "Set: 100 punten nodig om een set te winnen.",
                "Wedstrijd: Wie als eerste 3 sets wint, wint de wedstrijd!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "De Crew",
            title: "De Crew",
            players: "2–5 spelers",
            scoreType: "Coöperatief (missies)",
            rules: [
                "Coöperatief slagenspel: Jullie winnen of verliezen samen elke missie (1 t/m 50).",
                "Communicatie: Praten over je kaarten is verboden — je mag 1x per missie één hint-fiche plaatsen.",
                "Raketkaarten (1–4) zijn altijd troef; de speler met de 4-raket is commandant.",
                "Logboek: Houd bij welke missies gehaald zijn en in hoeveel pogingen."
            ]
        ),
        QuickReferenceGameEntry(
            id: "De Kwakzalvers van Kakelenburg",
            title: "De Kwakzalvers van Kakelenburg",
            players: "2–4 spelers",
            scoreType: "Hoogste score na 9 rondes",
            rules: [
                "9 rondes: Trek ingrediënten blind uit je zak en leg ze in je ketel.",
                "Explosie: Komt het totaal aan witte knalerwten boven de 7? Dan ontploft je ketel!",
                "Na explosie: Je moet kiezen — óf overwinningspunten óf ingrediënten kopen (niet allebei).",
                "Robijnen: Gebruik 2 robijnen om je druppel te verplaatsen of je flesje opnieuw te vullen."
            ]
        ),
        QuickReferenceGameEntry(
            id: "De Zoektocht naar El Dorado",
            title: "De Zoektocht naar El Dorado",
            players: "2–4 spelers",
            scoreType: "Eerste over de finish",
            rules: [
                "Deckbuilding-race: Speel kaarten om door jungle, water, woestijn en basiskampen te bewegen.",
                "Barrières: Wie een barrière opent, bewaart deze als tiebreaker bij een gelijke finish.",
                "Einde: De ronde wordt altijd afgemaakt nadat iemand El Dorado bereikt; bij gelijkspel wint degene met de meeste barrières."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Dizzle",
            title: "Dizzle",
            players: "1–4 spelers",
            scoreType: "Hoogste score wint",
            rules: [
                "Plaats dobbelstenen aangrenzend aan kruisjes op jouw levelkaart.",
                "Scoor punten met afgesloten velden/vlaggen, edelstenen, puzzelstukken en geopende sloten.",
                "Bommen: Wie als eerste een bom bereikt, kruist 'm aan — de andere spelers krijgen strafpunten!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Duizenden",
            title: "Duizenden",
            players: "2–6 spelers",
            scoreType: "Hoogste score (doel 1000)",
            rules: [
                "Joker = 25 punten.",
                "Aas = 20 punten.",
                "Heer / Vrouw / Boer / 10 = 10 punten.",
                "Kaarten 4 t/m 9 = 5 punten.",
                "Schoppen 3 = 100 strafpunten (bij verlies)."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Fifty Fifty",
            title: "Fifty Fifty",
            players: "2–6 spelers",
            scoreType: "Laagste score wint",
            rules: [
                "Speel met kaarten 1 t/m 50 en probeer zo weinig mogelijk strafkaarten te verzamelen.",
                "Kies voor een vast aantal rondes of speel door tot iemand de straflimiet bereikt.",
                "De speler met de minste strafkaarten aan het einde wint."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Flip 7",
            title: "Flip 7",
            players: "2–12+ spelers",
            scoreType: "Eerste bij 200 pt wint",
            rules: [
                "Draai kaarten om (0 t/m 12) zonder ooit een dubbel cijfer te krijgen — of stop op tijd om je punten te banken.",
                "Officiële telvolgorde: (1) Som van unieke cijferkaarten → (2) ×2 alléén op de cijferkaarten → (3) +2/+4/+6/+8/+10 modifiers → (4) +15 bonus bij 7 unieke cijferkaarten (Flip 7!).",
                "Bust (dubbel cijfer zonder Second Chance) = 0 punten voor de hele ronde (ook modifiers vervallen).",
                "Actiekaarten: Freeze (verplicht stoppen & banken), Flip Three (direct 3 kaarten trekken), Second Chance (beschermt 1x tegen bust).",
                "Zodra iemand aan het einde van een ronde 200+ punten heeft, wint de speler met de hoogste totaalscore!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Jokeren",
            title: "Jokeren",
            players: "2–6 spelers",
            scoreType: "Laagste strafscore wint",
            rules: [
                "Leg combinaties op tafel: setjes (3 of 4 gelijke waarden) of straatjes (3+ opeenvolgende kaarten van dezelfde kleur).",
                "Wie als eerste al zijn kaarten kwijt is scoort 0 strafpunten.",
                "Overgebleven handkaarten: 2 t/m 10 = eigen waarde, Boer/Vrouw/Heer = 10 pt, Aas = 15 pt (of 10/11 pt), Joker = 25 pt (of 50 pt).",
                "In één keer uit (zonder eerder te hebben uitgelegd): strafpunten van alle overige spelers tellen dubbel (×2)!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Amerikaans Jokeren",
            title: "Amerikaans Jokeren",
            players: "2–8 spelers",
            scoreType: "Laagste strafscore wint",
            rules: [
                "Speel 7 (of 10) vaste rondes met oplopende opdrachten (contracten): van 2× drietal tot 3× straat van 4.",
                "Je mag pas bijleggen op tafel zodra je zelf het volledige contract van die ronde hebt uitgelegd.",
                "Overgebleven handkaarten: 3–9 = 5 pt, 10/B/V/H = 10 pt, Aas = 15 pt, 2 (wild) = 20 pt, Joker = 25 of 50 pt.",
                "Na alle rondes wint de speler met de laagste totaalscore."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Schoppenvrouwen",
            title: "Schoppenvrouwen",
            players: "3–6 spelers (meestal 4)",
            scoreType: "Laagste strafscore wint",
            rules: [
                "Anders dan Duizenden is Schoppenvrouwen (Hartenjagen / Hearts) een slagenspel waarbij je strafpunten moet ontwijken!",
                "Nederlandse variant (32 kaarten, 15 pt/ronde): elke ♥ = 1 pt (8×), Schoppen Vrouw (♠V) = 5 pt, Klaver Boer (♣B) = 2 pt.",
                "52-kaarten / Hearts variant (26 pt/ronde): elke ♥ = 1 pt (13×), Schoppen Vrouw (♠V) = 13 pt.",
                "Mars halen (Shoot the Moon): haalt 1 speler álle strafpunten in een ronde? Dan scoort die speler 0 en krijgen alle anderen +15 (of +26) pt!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Verraders aan boord",
            title: "Verraders aan boord",
            players: "3–8 spelers",
            scoreType: "Teamwinst (Piraten vs Muiters)",
            rules: [
                "Officiële 999 Games opstelling: 3–5 spelers = 1 Muiter; 6–8 spelers = 2 Muiters. Schatkist-doel: 3→5, 4→8, 5→11, 6→14, 7→17, 8→20 goudstukken.",
                "Plankkaarten in stapel: 12 (3 sp) oplopend met +2 per extra speler tot 22 (8 sp).",
                "Leg in je beurt een buitkaart gedekt in de schatkist (en bluf of vertel de waarde) óf speel een actiekaart.",
                "Bij 3 plankkaarten ga je overboord en onthul je jouw geheime rol — maar je blijft je team helpen!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Janken",
            title: "Janken",
            players: "2–6 spelers",
            scoreType: "Laagste strafscore wint (1 verliezer)",
            rules: [
                "Elke speler start met 3 gedekte kaarten, 3 open kaarten daarbovenop en 3 handkaarten.",
                "Speel gelijk of hoger dan de aflegstapel (meerdere gelijke tegelijk mag!). Kun je niet? Pak de hele aflegstapel.",
                "De 5 keert om: de volgende speler moet 5 of lager spelen. 4 gelijke op een rij verwijdert de hele aflegstapel + extra beurt!",
                "Pas als hand én trekstapel leeg zijn speel je je 3 open kaarten en daarna blind je 3 gedekte kaarten. De laatste speler jankt (+1 strafpunt)!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Beverclan",
            title: "Beverclan",
            players: "2–6 spelers",
            scoreType: "Hoogste score wint! (5 gelijke = directe winst)",
            rules: [
                "Grote broer van Beverbende, maar let op: bij Beverclan wint juist de HOOGSTE score!",
                "Elke speler bouwt een beverburcht van 5 kaarten (3 onder, 2 boven) met waarden 0 t/m 9.",
                "Setbonussen: 3 gelijke kaarten = +15 pt • 4 gelijke kaarten = +25 pt • 5 gelijke kaarten = DIRECTE WINST van het hele spel!",
                "Officieel speel je evenveel rondes als spelers (bij 2 spelers: 4 rondes)."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Codenames",
            title: "Codenames",
            players: "2–10 spelers (2 teams)",
            scoreType: "Teamwinst (Rood vs Blauw)",
            rules: [
                "5×5 raster van 25 woordkaarten. Alleen de 2 spelleiders (Spymasters) zien de geheime sleutelkaart.",
                "Beginnend team zoekt 9 eigen agenten, andere team 8. Verder zijn er 7 neutrale omstanders en 1 zwarte Huurmoordenaar.",
                "Geef een hint van exact 1 woord + 1 getal (bijv. 'Oceaan 3'). Het team mag maximaal dit getal + 1 woorden aanwijzen.",
                "Raak je de zwarte Huurmoordenaar? Dan verliest jouw team het potje onmiddellijk!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Flits",
            title: "Flits",
            players: "3–6 spelers",
            scoreType: "Eerste bij 3 punten wint",
            rules: [
                "Speel in je beurt 1 kaart met een hogere waarde dan de aflegstapel, OF een kaart met een ster in dezelfde kleur (waarde mag dan ook lager zijn!).",
                "Jokers hebben geen waarde maar tonen alle kleuren sterren.",
                "Kun of wil je niet spelen? Dan pas je voor de rest van deze ronde.",
                "Rondewinst (+1 punt): De laatste speler die overblijft OF de speler die als eerste zijn laatste kaart uitspeelt.",
                "Winnaar: Wie als eerste 3 punten behaalt, wint het spel!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Jatten",
            title: "Jatten",
            players: "2–6 spelers",
            scoreType: "Eerste 6 dezelfde",
            rules: [
                "Doel: Als eerste 6 kaarten van dezelfde waarde verzamelen!",
                "Einde: Het spel stopt direct zodra iemand 6 dezelfde heeft.",
                "Beurt 1: Leg 1 kaart uit je hand open in je verzameling.",
                "Beurt 2: Steel kaarten blind uit de hand van 1 tegenstander.",
                "Pas op: Trek je 2 dezelfde waarden tijdens het jatten? Beurt voorbij en buit terug!",
                "Oplichter: Steel 1 open kaart naar keuze uit de verzameling van het slachtoffer."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Keer op Keer",
            title: "Keer op Keer",
            players: "1–6 spelers",
            scoreType: "Hoogste score wint",
            rules: [
                "Begin altijd in de middelste H-kolom; volgende kruisjes moeten grenzen aan een bestaand kruisje.",
                "Kleurbonus: Volle kleur levert 5 punten op (eerste speler) of 3 punten (latere spelers).",
                "Kolommen: Kolom vol? Scoor de bovenste waarde (eerste) of onderste waarde (later).",
                "Eindscore = kolommen + kleurbonussen + overgebleven jokers (+1) − open sterren (-2)."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Keezen",
            title: "Keezen",
            players: "2–6 spelers",
            scoreType: "Eerste alle pionnen thuis",
            rules: [
                "Aas / Heer: Pion op het bord zetten (of 1 stap met Aas).",
                "4: Verplicht 4 stappen achteruit!",
                "7: Mag worden opgesplitst over twee pionnen.",
                "Boer: Ruil een eigen pion met een pion van een ander.",
                "Teamspel: Zodra jouw pionnen binnen zijn, help je je teamgenoot!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Kippen Schikken",
            title: "Kippen Schikken",
            players: "2–4 spelers",
            scoreType: "Hoogste score wint",
            rules: [
                "Einde zodra alle 12 kaarten in elk kippenhok open liggen. Alleen horizontaal & verticaal telt — diagonaal telt NOOIT mee!",
                "🐔 Hen (groepen naast elkaar): 1 hen = 1 pt, 2 = 3 pt, 3 = 6 pt, 4 = 10 pt, 5 = 15 pt, 6+ = 21 pt (meerdere groepen apart tellen).",
                "🐥 Kuiken: +5 pt per paar naast elkaar (alleenstaand = 0 pt; 3 op rij = 1 paar = 5 pt; elk kuiken telt maar in 1 paar).",
                "🐓 Haan: +4 pt als geen andere haan in dezelfde rij én kolom ligt; bij 2+ hanen in dezelfde rij/kolom scoren ze allemaal 0 pt!",
                "🥚 Eieren: mogen overal liggen, 1 punt per afgebeeld ei (1, 2 of 3 pt).",
                "🪺 Kloek: +1 punt voor elk ei op horizontaal/verticaal aangrenzende kaarten.",
                "🤒 Zieke kip: −2 pt zonder dierenarts ernaast, maar +6 pt als er horizontaal/verticaal een dierenarts naast ligt!",
                "👩‍⚕️ Dierenarts: zelf 0 pt; geneest elke aangrenzende zieke kip (meerdere artsen bij 1 kip geven geen extra punten)."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Koehandel",
            title: "Koehandel",
            players: "3–5 spelers",
            scoreType: "Hoogste eindscore wint",
            rules: [
                "Verzamel zoveel mogelijk complete dierkwartetten (4 dezelfde dieren) via veilen en koehandelen.",
                "Dierwaardes: Haan (10), Gans (40), Kat (90), Hond (160), Schaap (250), Geit (350), Ezel (500), Varken (650), Koe (800), Paard (1000).",
                "Geld op hand telt aan het einde NIET mee voor je score!",
                "Eindscore = (som van je complete kwartet-waardes) × (aantal complete kwartetten)."
            ]
        ),
        QuickReferenceGameEntry(
            id: "L.A.M.A.",
            title: "L.A.M.A.",
            players: "2–6 spelers",
            scoreType: "Laagste score wint (<40)",
            rules: [
                "Speel dezelfde waarde of 1 hoger (op een 6 mag een Lama; op een Lama mag een 1).",
                "Unieke kaarten: Elke kaartwaarde op hand telt maar 1x aan het einde van de ronde (1–6 = waarde, Lama = 10 pt).",
                "Fiches: Wit fiche = 1 strafpunt, Zwart fiche = 10 strafpunten (10 witte mag je altijd wisselen voor 1 zwarte).",
                "Uitgespeeld: Leg je al je kaarten weg? Dan mag je 1 fiche (wit óf zwart!) inleveren.",
                "Einde: Zodra iemand 40+ strafpunten heeft; de speler met de minste punten wint."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Lama Cadabra",
            title: "Lama Cadabra",
            players: "2–6 spelers",
            scoreType: "Laagste score wint",
            rules: [
                "Magische variant van L.A.M.A. met toverkaarten en extra fiches.",
                "Elke unieke overgebleven kaartwaarde kost strafpunten; speel je hand leeg om fiches kwijt te raken.",
                "Zodra iemand de straflimiet (standaard 40 pt) bereikt, wint de speler met de laagste score."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Ligretto",
            title: "Ligretto",
            players: "2–8 spelers",
            scoreType: "Hoogste score (doel 99)",
            rules: [
                "Iedereen speelt tegelijk: leg kaarten van 1 t/m 10 op kleur in het midden.",
                "Ronde voorbij zodra iemand zijn Ligretto-stapel leeg heeft en 'Ligretto stop!' roept.",
                "Puntentelling per ronde: +1 punt per gespeelde kaart in het midden, −2 punten per overgebleven kaart op je Ligretto-stapel.",
                "Wie als eerste 99 punten (of gekozen doel) haalt, wint!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Love Letter",
            title: "Love Letter",
            players: "2–6 spelers",
            scoreType: "Meeste fiches wint",
            rules: [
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
            ]
        ),
        QuickReferenceGameEntry(
            id: "Monopoly Deal",
            title: "Monopoly Deal",
            players: "2–5 spelers",
            scoreType: "Eerste 3 complete sets",
            rules: [
                "Doel: Verzamel als eerste 3 complete stratensets in verschillende kleuren!",
                "Beurt: Trek 2 kaarten (of 5 bij lege hand), speel max. 3 kaarten, houd max. 7 kaarten over.",
                "Set-groottes: 2 kaarten (Bruin, Donkerblauw, Nuts), 3 kaarten (Lichtblauw, Roze, Oranje, Rood, Geel, Groen), 4 kaarten (Stations).",
                "Betalen: Alleen vanaf tafel (bank of straten) — nooit uit je hand en nooit wisselgeld terug!",
                "Deal Breaker: Steel een complete set van een tegenstander.",
                "Zeg gewoon Nee!: Blokkeert op elk moment een actiekaart (ook buiten je beurt en ook een andere 'Nee!')."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Nmbr9",
            title: "Nmbr9",
            players: "1–6 spelers",
            scoreType: "Hoogste score wint",
            rules: [
                "Bouw cijfertegels (0–9) in lagen omhoog; een tegel op een hogere laag moet op minstens 2 tegels rusten en mag nooit overhangen.",
                "Laag 0 (grond) = 0 punten • Laag 1 = 1× cijfer • Laag 2 = 2× cijfer • Laag 3 = 3× cijfer, enz.",
                "Na 20 getrokken kaarten telt iedereen zijn totaalscore."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Pig Hole",
            title: "Pig Hole",
            players: "2–6 spelers",
            scoreType: "Eerste 0 varkentjes",
            rules: [
                "Start: Totaal 60 varkentjes verdeeld over het aantal spelers (bijv. 4 spelers = 15 elk, 3 = 20 elk).",
                "Doel: Als eerste al je varkentjes kwijtraken!",
                "Ronde 1: Iedereen gooit maximaal 1x • Ronde 2: max. 2x • Ronde 3+: gooi zovaak door als je durft!",
                "Gooi 1 t/m 5: Zet 1 varkentje in het bijbehorende vakje.",
                "Vakje bezet? Pech! Pak alle varkentjes op dat vakje op, beurt voorbij!",
                "Gooi een 6 (Varkensgat): Gooi 1 varkentje door het gat, permanent kwijt!",
                "Winnaar: Degene die als eerste op 0 varkentjes komt."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Quickstop",
            title: "Quickstop",
            players: "2–8 spelers",
            scoreType: "Laagste score wint",
            rules: [
                "Doel: Zo min mogelijk strafpunten (bliksemschichten ⚡️) verzamelen; minste strafpunten wint!",
                "Kaarten: Elke speler start elke ronde met 5 letterkaarten.",
                "Spelverloop: Roep zo snel mogelijk een passend woord bij het thema en leg je letter af.",
                "Wissel van thema: Na 3 goede antwoorden wordt het volgende thema voorgelezen.",
                "Rondewinst: Wie als eerste al zijn handkaarten kwijt is, krijgt 0 strafpunten.",
                "Strafpunten: Overige spelers tellen de bliksems ⚡️ op hun overgebleven handkaarten.",
                "Einde spel: Zodra iemand 40 strafpunten (of gekozen limiet) bereikt."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Qwinto",
            title: "Qwinto",
            players: "1–6 spelers",
            scoreType: "Hoogste score wint",
            rules: [
                "Gooi 1, 2 of 3 gekleurde dobbelstenen; schrijf de som in een rij van één van de gegooide kleuren.",
                "Getallen in elke rij moeten van links naar rechts strikt oplopen; in een kolom mogen geen dubbele getallen staan.",
                "Volle rij: Het meest rechtse getal telt als score! Onvolledige rij: 1 punt per ingevuld vakje.",
                "Vijfhoeken: Is een hele verticale kolom gevuld? Dan scoor je het getal in de vijfhoek extra!",
                "Misworp: −5 punten. Het spel eindigt bij 2 volle rijen of 4 misworpen."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Qwixx",
            title: "Qwixx",
            players: "2–5 spelers",
            scoreType: "Hoogste score wint",
            rules: [
                "Rijen: Rood & Geel lopen op (2 ➔ 12), Groen & Blauw lopen af (12 ➔ 2).",
                "Aankruisen: Altijd van links naar rechts; overgeslagen getallen mag je niet meer aankruisen.",
                "Rij sluiten: Minstens 5 kruisjes in die rij + het laatste getal (12 of 2) aankruisen.",
                "Misworp: -5 punten als je tijdens je beurt als actieve speler niets kunt of wilt aankruisen.",
                "Puntentelling per rij: 1x=1pt, 2x=3pt, 3x=6pt, 4x=10pt, ..., 12x=78pt (n×(n+1)/2).",
                "Einde: Zodra 2 rijen gesloten zijn of iemand 4 misworpen heeft."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Regenwormen",
            title: "Regenwormen",
            players: "2–7 spelers",
            scoreType: "Meeste wormen wint",
            rules: [
                "Gooi de 8 dobbelstenen en leg per worp alle stenen van één nog niet gekozen waarde opzij (worm = 5).",
                "Je moet minstens één worm hebben gegooid om een tegel (21–36) van de tafel of bovenop de stapel van een ander te pakken.",
                "Mislukte worp: Leg je bovenste tegel terug op tafel en draai de hoogste vrije tegel op tafel om.",
                "Optionele uitbreiding (Regenwormen Extra): Voegt stenen 11 & 13 (elk 1 worm), 7 Raaf-wormfiches (+1 worm elk) en 5 specialisten (Ingeblikte worm, Kloek, Raaf, Wezel & Gouden steen) toe.",
                "Winnaar: Wie na de laatste tegel de meeste regenwormen heeft verzameld!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Risk",
            title: "Risk",
            players: "2–6 spelers",
            scoreType: "Werelddominantie / Opdracht",
            rules: [
                "Versterking: Aantal gebieden ÷ 3 (minimaal 3 legers) + continentbonussen + ingeleverde kaarten-sets.",
                "Aanval: Aanvaller gooit max. 3 dobbelstenen, verdediger max. 2; bij gelijk oog wint de verdediger!",
                "Winnaar: Wie zijn geheime opdracht voltooit of de hele wereld verovert."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Saboteur",
            title: "Saboteur",
            players: "3–10 spelers",
            scoreType: "Meeste goudklompjes (3 rondes)",
            rules: [
                "Geheime rollen: Goudzoekers bouwen een tunnel naar het goud; Saboteurs proberen dit te verhinderen.",
                "Rondewinst Goudzoekers: Verdelen goudkaarten (1–3 klompjes) beginnend bij de vinder.",
                "Rondewinst Saboteurs: 1 saboteur = 4 klompjes, 2–3 saboteurs = 3 elk, 4 saboteurs = 2 elk.",
                "Na 3 rondes wint de speler met de meeste goudklompjes."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Take 5!",
            title: "Take 5!",
            players: "2–10 spelers",
            scoreType: "Laagste score wint (<66)",
            rules: [
                "Iedereen kiest tegelijk 1 kaart; deze worden van laag naar hoog aangelegd op de rij met het dichtstbijzijnde lagere getal.",
                "6e kaart: Moet je de 6e kaart in een rij leggen? Dan pak je de eerste 5 kaarten (met stierenkoppen) als strafpunten!",
                "Lager dan alle rijen: Kies zelf een hele rij om op te pakken en start die rij opnieuw met jouw lage kaart.",
                "Einde: Zodra iemand 66 stierenkoppen heeft — de speler met de minste stierenkoppen wint!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Ticket to Ride",
            title: "Ticket to Ride",
            players: "2–5 spelers",
            scoreType: "Hoogste score wint",
            rules: [
                "Doel: Meeste punten scoren met treinroutes en bestemmingskaarten.",
                "Routepunten: 1 wagon=1pt, 2=2pt, 3=4pt, 4=7pt, 5=10pt, 6=15pt, 8=21pt.",
                "Voltooide tickets: Leveren de aangegeven punten op.",
                "Mislukte tickets: Punten worden als strafpunten afgetrokken.",
                "Langste aaneengesloten route: +10 bonuspunten.",
                "Globetrotter (meeste voltooide tickets): +10 bonuspunten.",
                "Ongebruikte stations: 4 punten per station (max. 12 pt)."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Valse Motten",
            title: "Valse Motten",
            players: "3–5 spelers",
            scoreType: "Laagste score wint",
            rules: [
                "Valsspelen mag (en moet voor de Valse Mot!), behalve voor de Bewakingskever!",
                "Strafpunten per overgebleven kaart: Valse Mot = 10 pt, Actiekaart = 5 pt, Cijferkaart = 1 pt.",
                "Kies vooraf tussen een verlieslimiet of een vast aantal rondes — meeste minpunten verliest!"
            ]
        ),
        QuickReferenceGameEntry(
            id: "Weerwolven van Wakkerdam",
            title: "Weerwolven van Wakkerdam",
            players: "6–16 spelers",
            scoreType: "Teamwinst (Dorp vs. Wolven)",
            rules: [
                "Nacht: De spelleider roept de rollen wakker (Ziener, Weerwolven, Heks, Cupido, enz.).",
                "Dag: Het dorp ontwaakt, ziet het slachtoffer en stemt gezamenlijk één verdachte weg.",
                "Winst Dorp: Alle Weerwolven zijn uitgeschakeld.",
                "Winst Weerwolven: Alle onschuldige burgers zijn uitgeschakeld (of wolven zijn in de meerderheid)."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Wingspan",
            title: "Wingspan",
            players: "1–5 spelers",
            scoreType: "Hoogste score wint",
            rules: [
                "4 rondes (8, 7, 6 en 5 acties): Vogels spelen, Voedsel pakken, Eieren leggen of Vogelkaarten trekken.",
                "Eindtelling (6 categorieën): Vogelpunten + Bonuskaarten + Einde-ronde doelen + Eieren (1 pt) + Voedsel op kaarten (1 pt) + Weggestopte kaarten (1 pt).",
                "Gelijkspel: Speler met het meeste ongebruikte voedsel wint."
            ]
        ),
        QuickReferenceGameEntry(
            id: "Wizard",
            title: "Wizard",
            players: "3–6 spelers",
            scoreType: "Hoogste score wint",
            rules: [
                "Ronde 1 krijgt iedereen 1 kaart, ronde 2 twee kaarten, enz. (3 sp=20 r, 4 sp=15 r, 5 sp=12 r, 6 sp=10 r).",
                "Voorspel vooraf hoeveel slagen je gaat halen; kleur bekennen is verplicht (behalve met Tovenaar of Nar).",
                "Exact goed geboden: 20 punten + 10 punten per gehaalde slag!",
                "Fout geboden: −10 punten per slag verschil (te veel of te weinig)."
            ]
        )
    ]

    private func alphabeticalSortKey(for title: String) -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        let articles = ["de ", "het ", "een ", "'t ", "the ", "a ", "an "]
        for article in articles {
            if lower.hasPrefix(article) {
                return String(trimmed.dropFirst(article.count)).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return trimmed
    }

    private var sortedEntries: [QuickReferenceGameEntry] {
        entries.sorted {
            let k1 = alphabeticalSortKey(for: $0.title)
            let k2 = alphabeticalSortKey(for: $1.title)
            let cmp = k1.localizedCaseInsensitiveCompare(k2)
            if cmp != .orderedSame { return cmp == .orderedAscending }
            return $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
        }
    }

    private var filteredEntries: [QuickReferenceGameEntry] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return sortedEntries }
        return sortedEntries.filter { entry in
            entry.title.localizedCaseInsensitiveContains(query)
                || entry.players.localizedCaseInsensitiveContains(query)
                || entry.scoreType.localizedCaseInsensitiveContains(query)
                || entry.rules.contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }

    var body: some View {
        List {
            if filteredEntries.isEmpty {
                ContentUnavailableView(
                    "Geen spelregels gevonden",
                    systemImage: "magnifyingglass",
                    description: Text("Geen resultaten voor \"\(searchText)\". Probeer een andere spelnaam of zoekterm.")
                )
            } else {
                Section(
                    header: Text("\(filteredEntries.count) van \(entries.count) spellen")
                ) {
                    ForEach(filteredEntries) { entry in
                        DisclosureGroup(
                            isExpanded: Binding(
                                get: { expandedIDs.contains(entry.id) },
                                set: { newValue in
                                    if newValue {
                                        expandedIDs.insert(entry.id)
                                    } else {
                                        expandedIDs.remove(entry.id)
                                    }
                                }
                            )
                        ) {
                            VStack(alignment: .leading, spacing: 7) {
                                HStack(spacing: 8) {
                                    Label(entry.players, systemImage: "person.2.fill")
                                        .font(.caption2)
                                        .foregroundColor(.blue)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.blue.opacity(0.12))
                                        .clipShape(Capsule())

                                    Text(entry.scoreType)
                                        .font(.caption2)
                                        .foregroundColor(.orange)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.orange.opacity(0.12))
                                        .clipShape(Capsule())
                                }
                                .padding(.bottom, 2)

                                ForEach(entry.rules, id: \.self) { rule in
                                    HStack(alignment: .top, spacing: 6) {
                                        Text("•")
                                            .fontWeight(.bold)
                                            .foregroundColor(.secondary)
                                        Text(rule)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                        } label: {
                            HStack(spacing: 10) {
                                Text(entry.title)
                                    .font(.headline)
                                    .foregroundColor(.primary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Spelregels & Quick Reference")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $searchText,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Zoek op spel of regel..."
        )
        .onChange(of: searchText) { _, newValue in
            let q = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if q.isEmpty {
                expandedIDs.removeAll()
            } else if filteredEntries.count <= 3 {
                expandedIDs = Set(filteredEntries.map(\.id))
            }
        }
    }
}
