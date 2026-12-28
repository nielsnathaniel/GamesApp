package nl.nnbp.gamesapp.ui.components

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import nl.nnbp.gamesapp.ui.theme.*

data class DisputeFaqItem(
    val gameName: String,
    val question: String,
    val verdict: String, // "❌ VERBODEN", "✅ TOEGESTAAN", "⚖️ REGEL"
    val answer: String,
    val isVerdictAllowed: Boolean? = null // true = green, false = red, null = blue
)

val AllDisputeFaqs: List<DisputeFaqItem> = listOf(
    // 30 Seconds
    DisputeFaqItem(
        gameName = "30 Seconds",
        question = "Mag je rijmen of 'klinkt als...' gebruiken?",
        verdict = "❌ STRIKT VERBODEN",
        answer = "Nee, volgens de officiële regels is rijmen, 'klinkt als...' of 'begint met...' absoluut verboden.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "30 Seconds",
        question = "Mag je woorden vertalen naar Engels of een andere taal?",
        verdict = "❌ VERBODEN",
        answer = "Nee, vertalingen zijn niet toegestaan. Je mag het begrip alleen omschrijven in de afgesproken speeltaal (meestal Nederlands).",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "30 Seconds",
        question = "Mag je letters spellen of de beginletter noemen?",
        verdict = "❌ VERBODEN",
        answer = "Nee, je mag noch de letters spellen noch de beginletter verklappen.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "30 Seconds",
        question = "Mag je wijzen naar objecten of kleding in de kamer?",
        verdict = "❌ VERBODEN",
        answer = "Nee, wijzen naar tastbare voorwerpen of personen in de ruimte is niet toegestaan.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "30 Seconds",
        question = "Mag je neuriën of melodietjes zingen?",
        verdict = "❌ VERBODEN",
        answer = "Nee, neuriën of fluiten van melodieën is niet toegestaan tenzij het een zangregel betreft.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "30 Seconds",
        question = "Mag je een deel van een samengestelde naam noemen?",
        verdict = "❌ VERBODEN",
        answer = "Nee, geen enkel deel van de naam (bijvoorbeeld 'Barack' als het 'Barack Obama' is) mag worden uitgesproken.",
        isVerdictAllowed = false
    ),

    // Cranium
    DisputeFaqItem(
        gameName = "Cranium",
        question = "Mag je praten of geluidseffecten maken bij Uitbeelden?",
        verdict = "❌ GEEN GELUID",
        answer = "Nee, bij Typetje/Uitbeelden mag de speler geen enkel geluid maken of lippen bewegen.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Cranium",
        question = "Mag je letters of cijfers boetseren met de klei?",
        verdict = "❌ VERBODEN",
        answer = "Letters, cijfers en leestekens zijn strikt verboden bij zowel Kleien als Tekenen.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Cranium",
        question = "Wat als niemand het antwoord weet bij Club Cranium?",
        verdict = "⚖️ BEURT VOORBIJ",
        answer = "Als geen enkel team binnen de tijd het antwoord raadt, eindigt de beurt zonder vooruitgang en is het volgende team aan de beurt.",
        isVerdictAllowed = null
    ),

    // Balzakken
    DisputeFaqItem(
        gameName = "Balzakken",
        question = "Twee spelers roepen tegelijk 'Balzak!', wie krijgt hem?",
        verdict = "⚖️ EERSTE HOORBARE STEM",
        answer = "De speler die als eerste hoorbaar 'Balzak!' riep krijgt de beurt. Bij absolute twijfel telt de speler die de kaart aflegde of op dat moment aan de beurt was.",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "Balzakken",
        question = "Wat gebeurt er als je 'Balzak' roept maar de optelsom klopt niet?",
        verdict = "⚠️ VALSE BALZAK (+25 PT)",
        answer = "Dat is een Valse Balzak! De roeper ontvangt direct 25 strafpunten.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Balzakken",
        question = "Mag je wachten met roepen tot de volgende speler pakt?",
        verdict = "❌ TE LAAT!",
        answer = "Zodra de volgende speler een kaart raakt of aflegt, is het moment voor de vorige ronde definitief voorbij.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Balzakken",
        question = "Wat gebeurt er bij exact 69 of 99 punten?",
        verdict = "✅ HERSTELREGEL",
        answer = "Eindig je precies op 69 punten, dan daalt je score naar 0! Eindig je precies op 99 punten, dan zakt je score naar 50.",
        isVerdictAllowed = true
    ),

    // Beverbende
    DisputeFaqItem(
        gameName = "Beverbende",
        question = "Mag je tussendoor nog even naar je eigen kaarten spieken?",
        verdict = "❌ VERBODEN",
        answer = "Nee! Je mag je eigen kaarten alleen bekijken als een actiekaart (zoals de Spiek-kaart / Verkenner) dit toestaat.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Beverbende",
        question = "Mag je de positie van je 4 kaarten verwisselen?",
        verdict = "❌ POSITIE IS VAST",
        answer = "De 4 posities (links naar rechts) moeten te allen tijde vast op tafel blijven liggen.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Beverbende",
        question = "Wat als degene die 'Laatste ronde' riep toch niet wint?",
        verdict = "⚠️ STRAFKAART",
        answer = "Als de speler die de laatste ronde aankondigde niet de strikt laagste score heeft, krijgt diegene de hoogste kaart van de trekstapel als extra strafkaart!",
        isVerdictAllowed = false
    ),

    // Duizenden
    DisputeFaqItem(
        gameName = "Duizenden",
        question = "Moet je altijd kleur bekennen?",
        verdict = "✅ ALTIJD BEKENNEN",
        answer = "Ja, je bent te allen tijde verplicht de gevraagde kleur te bekennen als je die in de hand hebt.",
        isVerdictAllowed = true
    ),
    DisputeFaqItem(
        gameName = "Duizenden",
        question = "Wanneer mag je voor het eerst tafelpunten neerleggen?",
        verdict = "⚖️ MINIMAAL 40 PUNTEN",
        answer = "Je mag pas kaarten op tafel uitleggen als je in één beurt minstens 40 (of volgens huisregel 50) punten tegelijk op tafel legt.",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "Duizenden",
        question = "Hoeveel strafpunten is Harten Vrouw in je hand bij het uitgaan?",
        verdict = "⚠️ 100 STRAFPUNTEN",
        answer = "De Harten Vrouw in je hand als iemand anders uitspeelt levert 100 strafpunten op! Azen zijn 20 minpunten, plaatjes 10 minpunten.",
        isVerdictAllowed = false
    ),

    // Regenwormen
    DisputeFaqItem(
        gameName = "Regenwormen",
        question = "Mag je een tegel stelen die midden in iemands stapel zit?",
        verdict = "❌ ALLEEN BOVENSTE TEGEL",
        answer = "Je mag alleen de direct zichtbare bovenste tegel van iemands stapel stelen, mits de totale worpwaarde exact gelijk is.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Regenwormen",
        question = "Wat als ik een geldige som heb gegooid maar géén enkele wormsteen bezit?",
        verdict = "❌ WORP MISLUKT",
        answer = "Om een tegel te pakken móét je minimaal 1 dobbelsteen met een worm hebben gekozen. Heb je geen wormen, dan is je beurt direct mislukt!",
        isVerdictAllowed = false
    ),

    // Qwixx
    DisputeFaqItem(
        gameName = "Qwixx",
        question = "Mag je een getal links van een bestaand kruisje alsnog aankruisen?",
        verdict = "❌ NOOIT TERUG NAAR LINKS",
        answer = "Nee, in Qwixx mag je uitsluitend van links naar rechts kruisen. Overgeslagen getallen zijn voor altijd verloren.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Qwixx",
        question = "Wanneer mag je het laatste getal (12 of 2) en het slotje aankruisen?",
        verdict = "⚖️ MINSTENS 5 KRUISJES",
        answer = "Je mag het laatste vakje pas aankruisen als je al minstens 5 eerdere getallen in diezelfde kleurrij hebt aangekruist.",
        isVerdictAllowed = null
    ),

    // Ticket to Ride
    DisputeFaqItem(
        gameName = "Ticket to Ride",
        question = "Mag je beide sporen van een dubbelspoor gebruiken bij 2 of 3 spelers?",
        verdict = "❌ SLECHTS 1 SPOOR BESCHIKBAAR",
        answer = "Bij 2 of 3 spelers is per dubbelspoor slechts 1 spoor beschikbaar. Zodra één speler het spoor bouwt, is het andere spoor voor de rest van het spel geblokkeerd.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Ticket to Ride",
        question = "Mag je twee routes tegelijk leggen in één beurt?",
        verdict = "❌ MAXIMAAL 1 ROUTE PER BEURT",
        answer = "Je mag per beurt maximaal 1 route claimen, of treinkaarten pakken, of bestemmingskaarten trekken.",
        isVerdictAllowed = false
    ),

    // Love Letter
    DisputeFaqItem(
        gameName = "Love Letter",
        question = "Moet je de Gravin (7) spelen als je de Prins (5) of Koning (6) hebt?",
        verdict = "✅ JA, VERPLICHT AFLEGGEN",
        answer = "Ja! Als je de Gravin hebt in combinatie met de Prins of Koning, ben je reglementair verplicht de Gravin direct te spelen.",
        isVerdictAllowed = true
    ),
    DisputeFaqItem(
        gameName = "Love Letter",
        question = "Mag je met de Wachter (1) raden op een andere Wachter?",
        verdict = "❌ VERBODEN",
        answer = "Nee, je mag elke rol van 2 t/m 8 noemen, maar nóóit Wachter zelf.",
        isVerdictAllowed = false
    ),

    // Pig Hole
    DisputeFaqItem(
        gameName = "Pig Hole",
        question = "Wat gebeurt er als je 6 gooit?",
        verdict = "✅ HET GAT IN!",
        answer = "Het varkentje valt door het gat in het midden en verlaat voor altijd het speelbord.",
        isVerdictAllowed = true
    ),
    DisputeFaqItem(
        gameName = "Pig Hole",
        question = "Wat gebeurt er als je gooit op een bezet holletje (1 t/m 5)?",
        verdict = "⚠️ ALLE VARKENS OPPPAKKEN",
        answer = "Je moet alle varkens die op dat moment op het speelbord staan aan je voorraad toevoegen en je beurt is direct voorbij!",
        isVerdictAllowed = false
    ),

    // Keezen
    DisputeFaqItem(
        gameName = "Keezen",
        question = "Moet je verplicht ruilen met een Boer als er 2 pionnen op het bord staan?",
        verdict = "✅ JA, VERPLICHT RUILEN",
        answer = "Als je een Boer speelt en er staan minstens 2 pionnen op het bord die geruild mogen worden, ben je verplicht te ruilen, zelfs als dat nadelig is. Pionnen op een startveld of in het honk mogen nooit geruild worden.",
        isVerdictAllowed = true
    ),
    DisputeFaqItem(
        gameName = "Keezen",
        question = "Mag je met een 4 direct achteruit je eigen thuishonk / hemel in lopen?",
        verdict = "❌ VERBODEN",
        answer = "Je mag met de 4 wel 4 stappen achteruit lopen vanaf je startveld om de baan af te snijden, maar je moet het honk altijd voorwaarts inlopen.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Keezen",
        question = "Mag je over een pion springen die op zijn eigen startveld staat?",
        verdict = "❌ ONPASSEERBAAR GEBLOKKEERD",
        answer = "Een pion op zijn eigen startveld is een veilige haven en vormt een ondoordringbare blokkade voor iedereen. Je mag er niet overheen springen en hem niet slaan.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Keezen",
        question = "Wat gebeurt er als je geen enkele geldige zet kunt doen?",
        verdict = "⚠️ ALLE HANDKAARTEN WEGGOOIEN",
        answer = "Als je aan de beurt bent en geen enkele kaart uit je hand geldig kunt spelen, moet je al je resterende kaarten voor deze deelronde weggooien en wachten op de volgende deelronde.",
        isVerdictAllowed = null
    ),
    // Bokken Schieten
    DisputeFaqItem(
        gameName = "Bokken Schieten",
        question = "Wat gebeurt er als ik meer geiten heb verzameld dan de heuvel?",
        verdict = "❌ 0 PUNTEN (BOK GESCHOTEN)",
        answer = "Als je geitenaantal hoger is dan de heuvelwaarde (geitenlimiet), schiet je een bok en scoor je 0 punten voor die ronde. Spelers met evenveel of minder geiten behouden hun geiten als punten.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Bokken Schieten",
        question = "Moet je verplicht kleur bekennen bij Bokken Schieten?",
        verdict = "⚖️ KLEUR BEKENNEN VERPLICHT",
        answer = "Je bent verplicht de voorgespeelde kleur te bekennen als je die in je hand hebt. Alleen als je de gevraagde kleur niet hebt, mag je een willekeurige andere kaart spelen.",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "Bokken Schieten",
        question = "Welke kaarten vormen de Heuvel (geitenlimiet)?",
        verdict = "⚖️ LAAGSTE KAARTEN SLAGEN 1 T/M 4",
        answer = "In slagen 1 t/m 4 wordt de laagste gespeelde kaart van elke slag op de heuvel gelegd. De som van deze 4 kaarten vormt aan het einde van de ronde de maximale geitenlimiet.",
        isVerdictAllowed = null
    ),
    // Saboteur
    DisputeFaqItem(
        gameName = "Saboteur",
        question = "Mag je een gangenkaart overdwars aanleggen?",
        verdict = "❌ ALTIJD VERTICAAL",
        answer = "Alle gangenkaarten moeten strikt in dezelfde richting (verticaal) worden aangelegd als de startkaart en de doelkaarten.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Saboteur",
        question = "Moeten alle gangen van een nieuwe kaart exact aansluiten?",
        verdict = "⚖️ ALLE ZIJDEN MOETEN PASSEN",
        answer = "Een gangenkaart mag alleen worden aangelegd als alle zijden die grenzen aan reeds liggende kaarten exact op elkaar aansluiten. Een doodlopende weg tegen een open gang mag nooit!",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "Saboteur",
        question = "Mag je een actiekaart spelen als je gereedschap kapot is?",
        verdict = "✅ ACTIEKAARTEN TOEGESTAAN",
        answer = "Met kapot gereedschap (karretje, lamp of pikhouweel) mag je GEEN gangenkaarten meer aanleggen, maar je mag wél nog actiekaarten spelen (zoals repareren, kaart bekijken of steenlawine) of een kaart afleggen en passen.",
        isVerdictAllowed = true
    ),
    DisputeFaqItem(
        gameName = "Saboteur",
        question = "Hoeveel goudklompjes krijgen de saboteurs als het goud niet bereikt wordt?",
        verdict = "⚖️ 4, 3 OF 2 GOUDKLOMPJES",
        answer = "Bij 1 saboteur krijgt deze 4 goudklompjes. Bij 2 of 3 saboteurs krijgt ieder 3 goudklompjes. Bij 4 saboteurs krijgt ieder 2 goudklompjes. De goudzoekers krijgen 0.",
        isVerdictAllowed = null
    ),
    // Valse Motten
    DisputeFaqItem(
        gameName = "Valse Motten",
        question = "Mag je jouw allerlaatste handkaart door valsspelen wegmoffelen?",
        verdict = "❌ VERBODEN",
        answer = "De allerlaatste kaart uit je hand moet altijd eerlijk op de aflegstapel worden gespeeld (of via een actiekaart zoals Spin worden weggegeven). Je mag niet winnen door je laatste kaart stiekem te laten verdwijnen.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Valse Motten",
        question = "Mag je meerdere kaarten tegelijk laten verdwijnen?",
        verdict = "❌ MAXIMAAL 1 PER KEER",
        answer = "Je mag alleen één kaart per keer stiekem wegmoffelen, en de hand waarmee je je kaarten vasthoudt moet altijd zichtbaar boven tafel blijven.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Valse Motten",
        question = "Mag de speler met de Bewakingskever zelf valsspelen?",
        verdict = "❌ BEWAKER MAG NIET VALSSPELEN",
        answer = "De Bewakingskever mag niet valsspelen, maar heeft wél één voordeel: hij of zij is de enige speler die een Valse Mot gewoon eerlijk op de aflegstapel mag leggen!",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Valse Motten",
        question = "Wat gebeurt er als de Bewakingskever iemand ten onrechte beschuldigt?",
        verdict = "⚖️ BEWAKER PAKT 1 STRAFKAART",
        answer = "Roept de Bewakingskever 'Stop!' maar blijkt de beschuldigde speler helemaal niet te hebben valsgespeeld? Dan moet de Bewakingskever zelf 1 strafkaart van de trekstapel pakken en blijft hij/zij bewaker.",
        isVerdictAllowed = null
    ),
    // Lama Cadabra
    DisputeFaqItem(
        gameName = "Lama Cadabra",
        question = "Tellen dubbele kaarten op je hand meerdere keren mee als minpunten?",
        verdict = "⚖️ ELKE WAARDE TELT 1×",
        answer = "Elke unieke kaartwaarde (1 t/m 6 en Lama) telt aan het einde van de ronde maximaal één keer mee. Drie vieren en twee lama's kosten dus slechts 4 + 10 = 14 minpunten!",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "Lama Cadabra",
        question = "Welk fiche mag je inleveren als je al je handkaarten uitspeelt?",
        verdict = "✅ 1 WIT (-1) OF 1 ZWART (-10)",
        answer = "Als je als eerste al je handkaarten kwijtraakt, mag je direct één fiche naar keuze inleveren: een wit fiche van 1 punt óf een zwart fiche van 10 punten!",
        isVerdictAllowed = true
    ),
    DisputeFaqItem(
        gameName = "Lama Cadabra",
        question = "Hoeveel strafpunten kost het blauwe Magische Fiche aan het einde van de ronde?",
        verdict = "⚖️ +10 MINPUNTEN",
        answer = "Het magische fiche helpt je tijdens de ronde (beurt overslaan), maar als je het aan het einde van de ronde nog voor je hebt liggen kost het 10 strafpunten. Speel een 1 om het door te geven!",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "Lama Cadabra",
        question = "Mag je nadat je gepast hebt nog meedoen in dezelfde ronde?",
        verdict = "❌ UITGESTAPT VOOR DEZE RONDE",
        answer = "Zodra je past leg je je kaarten gedekt neer. Je kunt in deze ronde geen kaarten meer spelen of trekken, en wacht tot de ronde eindigt.",
        isVerdictAllowed = false
    ),
    // Monopoly Deal
    DisputeFaqItem(
        gameName = "Monopoly Deal",
        question = "Mag je een 'Zeg gewoon Nee!'-kaart blokkeren met je eigen 'Zeg gewoon Nee!'?",
        verdict = "✅ JA, OOK OP ELKAAR!",
        answer = "Een 'Zeg gewoon Nee!'-kaart kan op elk moment gespeeld worden om een actie tegen jou te annuleren — inclusief de 'Zeg gewoon Nee!' van je tegenstander! Buiten je beurt telt dit niet als één van je 3 acties.",
        isVerdictAllowed = true
    ),
    DisputeFaqItem(
        gameName = "Monopoly Deal",
        question = "Krijg je wisselgeld terug als je te veel betaalt voor huur of schuld?",
        verdict = "❌ NOOIT WISSELGELD TERUG",
        answer = "Betaal je bijvoorbeeld met een M5M-biljet terwijl je maar M2M huur schuldig bent? Dan ben je de hele M5M kwijt — er bestaat geen wisselgeld in Monopoly Deal.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Monopoly Deal",
        question = "Mag je huur of schuld betalen met kaarten uit je hand?",
        verdict = "❌ ALLEEN VANAF TAFEL",
        answer = "Je mag uitsluitend betalen met kaarten uit je bank of straatkaarten die open voor je op tafel liggen. Heb je niets op tafel liggen? Dan hoef je niets te betalen, zelfs al heb je geld op hand.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Monopoly Deal",
        question = "Mag je met Sluwe Deal of Gedwongen Deal een kaart uit een complete set stelen/ruilen?",
        verdict = "❌ ALLEEN MET DEAL BREAKER",
        answer = "Sluwe Deal en Gedwongen Deal mogen nooit gebruikt worden op een complete stratenset. Alleen een Deal Breaker mag een volledige complete set (inclusief huis/hotel) stelen.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Monopoly Deal",
        question = "Mag je een straatkaart-joker tijdens de beurt van een ander verplaatsen of omdraaien?",
        verdict = "⚖️ ALLEEN IN EIGEN BEURT",
        answer = "Je mag jokers op tafel gratis van kleur wisselen of verplaatsen (telt niet als kaartactie), maar uitsluitend tijdens je eigen beurt!",
        isVerdictAllowed = null
    ),
    // 5 Torens
    DisputeFaqItem(
        gameName = "5 Torens",
        question = "Hoe werken de speciale getallen 8 en 9 precies?",
        verdict = "⚖️ 9 OP ALLES (GEEN 0) • ALLES OP 8",
        answer = "Een 9 mag bovenop elk willekeurig getal van dezelfde torensoort gelegd worden, behalve op een 0 (want een 0 sluit de toren af). Bovenop een 8 mag je vervolgens weer elk willekeurig getal van dezelfde soort leggen!",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "5 Torens",
        question = "Mag je een toren met een 0-torentop later nog afbreken of uitbreiden?",
        verdict = "❌ VOORGOED AFGESLOTEN",
        answer = "Zodra je een 0 bovenop een toren legt, is die toren definitief voltooid. Je mag er geen kaarten meer opleggen en niets meer van afbreken — maar alle kaarten in die toren tellen dubbel!",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "5 Torens",
        question = "Hoeveel punten is je hoogste toren waard als er óók een 0-torentop op staat?",
        verdict = "⚖️ 3 PUNTEN PER KAART!",
        answer = "De bonussen stapelen! Standaard 1 punt per kaart + 1 extra punt voor de 0-torentop + 1 extra punt omdat het je hoogste toren is = 3 punten per kaart.",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "5 Torens",
        question = "Hoe worden strafpunten voor afgebroken kaarten geteld?",
        verdict = "⚖️ -1, -2, -3, -4… (OPLOPEND)",
        answer = "Elke extra afgebroken kaart kost meer strafpunten: 1 kaart = -1, 2 kaarten = -3, 3 kaarten = -6, 4 kaarten = -10, enz. De 5 Torens teller berekent dit automatisch.",
        isVerdictAllowed = null
    ),
    // 999 Games Uitbreidingen
    DisputeFaqItem(
        gameName = "Wizard",
        question = "Krijg je ook +20 punten als je 0 slagen voorspelt en er precies 0 haalt?",
        verdict = "✅ JA! PRECIES +20 PUNTEN",
        answer = "De formule is altijd 20 + (10 × aantal gehaalde slagen) bij een juiste voorspelling. 0 goed voorspeld levert dus +20 punten op!",
        isVerdictAllowed = true
    ),
    DisputeFaqItem(
        gameName = "Take 5!",
        question = "Wat gebeurt er als je kaart lager is dan alle 4 de rijen?",
        verdict = "⚖️ KIES ZELF EEN RIJ",
        answer = "Is jouw kaart lager dan alle 4 laatste kaarten? Dan kies je zelf één rij, pak je die stierenkoppen en start jouw kaart een nieuwe rij.",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "L.A.M.A.",
        question = "Mag je een zwart fiche (-10) inleveren bij een lege hand?",
        verdict = "✅ JA, 1 WIT OF 1 ZWART FICHE",
        answer = "Zodra je je laatste handkaart uitspeelt eindigt de ronde en mag je één wit (-1) óf één zwart fiche (-10) inleveren!",
        isVerdictAllowed = true
    ),
    DisputeFaqItem(
        gameName = "Clever",
        question = "Hoeveel punten is elke vos waard aan het einde van Clever?",
        verdict = "⚖️ GELIJK AAN LAAGSTE KLEUR",
        answer = "Elke vos levert net zoveel punten op als je laagst scorende kleurenbalk (Geel, Blauw, Groen, Oranje of Paars).",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "Catan",
        question = "Mag je een ontwikkelingskaart spelen in dezelfde beurt als je hem koopt?",
        verdict = "❌ NEE (BEHALVE PUNTENKAART)",
        answer = "Gekochte ontwikkelingskaarten mag je pas vanaf je volgende beurt spelen — behalve als je met een overwinningspuntkaart direct op 10 punten komt!",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Wingspan",
        question = "Tellen overgebleven voedselfiches uit je voorraad mee voor punten?",
        verdict = "⚖️ ALLEEN VOEDSEL OP KAARTEN",
        answer = "Alleen voedselfiches die via vogeleigenschappen op vogelkaarten liggen zijn 1 punt waard; je losse voorraad is alleen tie-breaker.",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "Weerwolven van Wakkerdam",
        question = "Mag de Heks beide drankjes in dezelfde nacht gebruiken?",
        verdict = "✅ JA, BEIDE DRANKJES MOGEN",
        answer = "De Heks mag in één nacht haar levens- én doodsdrankje inzetten, en mag het levensdrankje ook op zichzelf gebruiken.",
        isVerdictAllowed = true
    ),
    DisputeFaqItem(
        gameName = "Flits",
        question = "Mag je in Flits een lagere kaart spelen als de ster dezelfde kleur heeft?",
        verdict = "✅ JA, STER IN DEZELFDE KLEUR MAG!",
        answer = "In Flits mag je altijd een kaart spelen die een hogere waarde heeft, OF een kaart met een ster in dezelfde kleur als de voorgaande kaart (ook als het getal lager is!). Jokers tellen voor alle kleuren.",
        isVerdictAllowed = true
    ),
    DisputeFaqItem(
        gameName = "Kippen Schikken",
        question = "Tellen 3 kuikens op rij voor 2 paren, en geneest 1 dierenarts meerdere zieke kippen?",
        verdict = "⚖️ 3 KUIKENS = 5 PT • 1 ARTS = ALLE AANGRENZENDE",
        answer = "Elk kuiken telt maar voor 1 paar, dus 3 op rij levert 5 pt op (1 paar + 1 los). Eén dierenarts geneest wél alle horizontaal/verticaal aangrenzende zieke kippen naar +6 pt (diagonaal telt nooit!).",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "Kippen Schikken",
        question = "Wat gebeurt er als 2 hanen in dezelfde rij of kolom liggen?",
        verdict = "❌ ALLE BETROKKEN HANEN = 0 PT",
        answer = "De haan duldt geen concurrentie: liggen er 2 of meer hanen in dezelfde rij of kolom, dan scoor je voor al die hanen 0 punten in plaats van 4 punten.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Flip 7",
        question = "Verdubbelt de ×2-kaart ook de +2/+4/+6/+8/+10 bonuskaarten en de +15 Flip 7-bonus?",
        verdict = "❌ NEE! ALLEEN CIJFERKAARTEN (0–12)",
        answer = "De officiële volgorde in Flip 7 is strikt: eerst je cijferkaarten (0–12) optellen, dán ×2 op dat subtotaal, en daarna pas de +2/+4/+6/+8/+10 modifiers en de +15 Flip 7-bonus erbij optellen.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Flip 7",
        question = "Tellen je +4 of +10 modifier-kaarten als je bust gaat of zonder cijferkaarten?",
        verdict = "⚖️ BUST = 0 PT • ZONDER CIJFERS (BIJV. FREEZE) = WÉL!",
        answer = "Ga je Bust door een dubbel cijfer, dan scoor je 0 punten (ook modifiers vervallen). Stop je zonder bust (bijv. na Freeze) met alleen modifier-kaarten, dan tel je die modifier-punten wél mee!",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "Jokeren",
        question = "Wanneer tellen de strafpunten dubbel bij Jokeren?",
        verdict = "⚖️ ALLEEN BIJ 'IN ÉÉN KEER UIT' (×2)",
        answer = "Als een speler nog niets op tafel had liggen en in één enkele beurt al zijn kaarten kwijtspeelt, tellen de overgebleven strafpunten van alle andere spelers dubbel (×2).",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "Amerikaans Jokeren",
        question = "Mag je al bijleggen bij andere spelers als je zelf het contract nog niet hebt uitgelegd?",
        verdict = "❌ NEE! EERST EIGEN RONDE-OPDRACHT",
        answer = "Bij Amerikaans Jokeren moet je eerst zelf het volledige contract van de huidige ronde (bijv. 1× drietal + 1× straat van 4) op tafel leggen voordat je mag bijleggen.",
        isVerdictAllowed = false
    ),
    DisputeFaqItem(
        gameName = "Schoppenvrouwen",
        question = "Wat is het verschil tussen Schoppenvrouwen en Duizenden?",
        verdict = "⚖️ SCHOPPENVROUWEN = STRAFPUNTEN ONTWIJKEN",
        answer = "Bij Duizenden scoor je punten richting 1000. Bij Schoppenvrouwen (Hartenjagen) ontwijk je ♠V, ♥ en ♣B zodat je de laagste score houdt — behalve als je álle strafkaarten in één ronde haalt (Mars)!",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "Verraders aan boord",
        question = "Ben je helemaal uitgeschakeld als je 3 plankkaarten krijgt en overboord gaat?",
        verdict = "✅ NEE! JE BLIJFT JE TEAM HELPEN",
        answer = "Bij 3 plankkaarten loop je van de plank en onthul je je geheime rol (Piraat of Muiter), maar je ligt niet uit het spel — je mag blijven meepraten en je team helpen winnen!",
        isVerdictAllowed = true
    ),
    DisputeFaqItem(
        gameName = "Janken",
        question = "Wat moet de volgende speler leggen als er een 5 wordt gespeeld?",
        verdict = "⚖️ 5 OF LAGER!",
        answer = "In Janken (999 Games) keert de 5 de regel tijdelijk om: de volgende speler moet een kaart van 5 of lager spelen (meerdere gelijke tegelijk mag ook).",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "Beverclan",
        question = "Wint bij Beverclan net als bij Beverbende de laagste score?",
        verdict = "⚖️ NEE! HOOGSTE SCORE WINT!",
        answer = "In tegenstelling tot Beverbende wil je bij Beverclan juist de hoogste score: 3 gelijke geeft +15 bonus, 4 gelijke +25 bonus en 5 gelijke betekent DIRECTE WINST van het hele spel!",
        isVerdictAllowed = null
    ),
    DisputeFaqItem(
        gameName = "Codenames",
        question = "Hoeveel woorden mag een team raden bij een hint zoals 'Ruimte 2'?",
        verdict = "✅ MAXIMAAL 3 (GETAL + 1)",
        answer = "Een team moet minstens 1 woord aanwijzen en mag maximaal het genoemde getal + 1 woorden aanwijzen om eventueel een gemist woord uit een eerdere ronde alsnog te raden.",
        isVerdictAllowed = true
    ),
    DisputeFaqItem(
        gameName = "Regenwormen",
        question = "Wat voegt de optionele uitbreiding Regenwormen Extra toe?",
        verdict = "⚖️ STENEN 11 & 13 + 5 SPECIALISTEN + 7 RAAF-FICHES",
        answer = "Schakel Regenwormen Extra optioneel in bij de start: stenen 11 en 13 (elk 1 worm), 7 Raaf-wormfiches (+1 worm elk) en 5 specialisten (Kloek, Raaf, Wezel, Ingeblikte worm & Gouden steen).",
        isVerdictAllowed = null
    )
)

@Composable
fun WieHeeftGelijkDialog(
    initialGameFilter: String? = null,
    onDismiss: () -> Unit
) {
    var searchQuery by remember { mutableStateOf("") }
    var selectedGame by remember { mutableStateOf(initialGameFilter ?: "Alle") }
    var expandedItemIndex by remember { mutableStateOf<Int?>(null) }

    val distinctGames = remember {
        listOf("Alle") + AllDisputeFaqs.map { it.gameName }.distinct()
    }

    val filteredList = remember(searchQuery, selectedGame) {
        AllDisputeFaqs.filter { item ->
            val matchesGame = selectedGame == "Alle" || item.gameName.equals(selectedGame, ignoreCase = true)
            val matchesSearch = searchQuery.isBlank() ||
                    item.question.contains(searchQuery, ignoreCase = true) ||
                    item.answer.contains(searchQuery, ignoreCase = true) ||
                    item.gameName.contains(searchQuery, ignoreCase = true) ||
                    item.verdict.contains(searchQuery, ignoreCase = true)
            matchesGame && matchesSearch
        }
    }

    Dialog(onDismissRequest = onDismiss) {
        Card(
            modifier = Modifier
                .fillMaxWidth()
                .padding(vertical = 12.dp),
            shape = RoundedCornerShape(24.dp),
            colors = CardDefaults.cardColors(containerColor = SurfaceDark)
        ) {
            Column(
                modifier = Modifier
                    .padding(20.dp)
                    .fillMaxWidth()
            ) {
                // Header
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Box(
                            modifier = Modifier
                                .size(36.dp)
                                .clip(CircleShape)
                                .background(PrimaryBlue.copy(alpha = 0.2f)),
                            contentAlignment = Alignment.Center
                        ) {
                            Text("⚖️", fontSize = 18.sp)
                        }
                        Spacer(modifier = Modifier.width(10.dp))
                        Column {
                            Text(
                                text = "Wie heeft gelijk?",
                                style = MaterialTheme.typography.titleLarge,
                                fontWeight = FontWeight.Bold,
                                color = Color.White
                            )
                            Text(
                                text = "Bordspel Scheidsrechter & FAQ",
                                style = MaterialTheme.typography.bodySmall,
                                color = Color.White.copy(alpha = 0.6f)
                            )
                        }
                    }
                    IconButton(onClick = onDismiss) {
                        Icon(Icons.Default.Close, contentDescription = "Sluiten", tint = Color.White)
                    }
                }

                Spacer(modifier = Modifier.height(14.dp))

                // Zoekbalk
                OutlinedTextField(
                    value = searchQuery,
                    onValueChange = { searchQuery = it },
                    modifier = Modifier.fillMaxWidth(),
                    placeholder = { Text("Zoek regel of twistpunt...") },
                    leadingIcon = { Icon(Icons.Default.Search, contentDescription = null) },
                    singleLine = true,
                    shape = RoundedCornerShape(14.dp),
                    colors = OutlinedTextFieldDefaults.colors(
                        focusedContainerColor = CardBackground,
                        unfocusedContainerColor = CardBackground,
                        focusedBorderColor = PrimaryBlue,
                        unfocusedBorderColor = Color.White.copy(alpha = 0.15f)
                    )
                )

                Spacer(modifier = Modifier.height(10.dp))

                // Game filter chips
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    distinctGames.forEach { g ->
                        val isSel = g == selectedGame
                        FilterChip(
                            selected = isSel,
                            onClick = { selectedGame = g },
                            label = { Text(g, fontSize = 12.sp) },
                            shape = RoundedCornerShape(12.dp)
                        )
                    }
                }

                Spacer(modifier = Modifier.height(12.dp))

                // Vragenlijst
                if (filteredList.isEmpty()) {
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(180.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Text("🤷‍♂️", fontSize = 32.sp)
                            Spacer(modifier = Modifier.height(8.dp))
                            Text(
                                "Geen regels gevonden voor \"$searchQuery\"",
                                color = Color.White.copy(alpha = 0.6f),
                                fontSize = 13.sp
                            )
                        }
                    }
                } else {
                    LazyColumn(
                        modifier = Modifier
                            .fillMaxWidth()
                            .weight(1f, fill = false)
                            .heightIn(max = 380.dp),
                        verticalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        items(filteredList) { item ->
                            val index = AllDisputeFaqs.indexOf(item)
                            val isExpanded = expandedItemIndex == index

                            val verdictColor = when (item.isVerdictAllowed) {
                                true -> SuccessGreen
                                false -> WarningRed
                                null -> PrimaryBlue
                            }

                            Card(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable {
                                        expandedItemIndex = if (isExpanded) null else index
                                    },
                                shape = RoundedCornerShape(14.dp),
                                colors = CardDefaults.cardColors(containerColor = CardBackground),
                                border = if (isExpanded) androidx.compose.foundation.BorderStroke(1.dp, verdictColor.copy(alpha = 0.6f)) else null
                            ) {
                                Column(modifier = Modifier.padding(14.dp)) {
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        Surface(
                                            color = verdictColor.copy(alpha = 0.18f),
                                            shape = RoundedCornerShape(6.dp)
                                        ) {
                                            Text(
                                                text = item.verdict,
                                                color = verdictColor,
                                                fontSize = 10.sp,
                                                fontWeight = FontWeight.Bold,
                                                modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
                                            )
                                        }

                                        Text(
                                            text = item.gameName,
                                            fontSize = 11.sp,
                                            color = Color.White.copy(alpha = 0.5f),
                                            fontWeight = FontWeight.Medium
                                        )
                                    }

                                    Spacer(modifier = Modifier.height(8.dp))

                                    Text(
                                        text = item.question,
                                        fontWeight = FontWeight.Bold,
                                        color = Color.White,
                                        fontSize = 14.sp
                                    )

                                    AnimatedVisibility(visible = isExpanded) {
                                        Column(modifier = Modifier.padding(top = 10.dp)) {
                                            HorizontalDivider(color = Color.White.copy(alpha = 0.08f))
                                            Spacer(modifier = Modifier.height(8.dp))
                                            Text(
                                                text = item.answer,
                                                fontSize = 13.sp,
                                                color = Color.White.copy(alpha = 0.85f),
                                                lineHeight = 18.sp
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
