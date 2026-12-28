package nl.nnbp.gamesapp.ui.components

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import nl.nnbp.gamesapp.R
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue

fun getGameLogoResId(gameType: GameType): Int? {
    return when (gameType) {
        GameType.BALZAKKEN -> R.drawable.game_balzakken
        GameType.BEVERBENDE -> R.drawable.game_beverbende
        GameType.DUIZENDEN -> R.drawable.game_duizenden
        GameType.FIFTY_FIFTY -> R.drawable.game_fiftyfifty
        GameType.JATTEN -> R.drawable.game_jatten
        GameType.LOVE_LETTER -> R.drawable.game_loveletter
        GameType.NMBR9 -> R.drawable.game_nmbr9
        GameType.PIG_HOLE -> R.drawable.game_pighole
        GameType.QUICKSTOP -> R.drawable.game_quickstop
        GameType.QWIXX -> R.drawable.game_qwixx
        GameType.REGENWORMEN -> R.drawable.game_regenwormen
        GameType.TICKET_TO_RIDE -> R.drawable.game_tickettoride
        GameType.RISK -> R.drawable.game_risk
        GameType.KEEZEN -> R.drawable.game_keezen
        GameType.BOKKEN_SCHIETEN -> R.drawable.game_bokkenschieten
        GameType.SABOTEUR -> R.drawable.game_saboteur
        GameType.VALSE_MOTTEN -> R.drawable.game_valsemotten
        GameType.LAMA_CADABRA -> R.drawable.game_lamacadabra
        GameType.MONOPOLY_DEAL -> R.drawable.game_monopolydeal
        GameType.FIVE_TOWERS -> R.drawable.game_fivetowers
        GameType.WIZARD -> R.drawable.game_wizard
        GameType.TAKE_5 -> R.drawable.game_take5
        GameType.LAMA_CLASSIC -> R.drawable.game_lamaclassic
        GameType.BOONANZA -> R.drawable.game_boonanza
        GameType.LIGRETTO -> R.drawable.game_ligretto
        GameType.KOEHANDEL -> R.drawable.game_koehandel
        GameType.DE_CREW -> R.drawable.game_decrew
        GameType.KEER_OP_KEER -> R.drawable.game_keeropkeer
        GameType.CLEVER -> R.drawable.game_clever
        GameType.QWINTO -> R.drawable.game_qwinto
        GameType.DIZZLE -> R.drawable.game_dizzle
        GameType.WINGSPAN -> R.drawable.game_wingspan
        GameType.CATAN -> R.drawable.game_catan
        GameType.CARCASSONNE -> R.drawable.game_carcassonne
        GameType.KWAKZALVERS -> R.drawable.game_kwakzalvers
        GameType.EL_DORADO -> R.drawable.game_eldorado
        GameType.WEERWOLVEN -> R.drawable.game_weerwolven
        GameType.KIPPEN_SCHIKKEN -> R.drawable.game_kippenschikken
        GameType.FLITS -> R.drawable.game_flits
        GameType.FLIP_7 -> R.drawable.game_flip7
        GameType.JOKEREN -> R.drawable.game_jokeren
        GameType.AMERIKAANS_JOKEREN -> R.drawable.game_amerikaansjokeren
        GameType.SCHOPPENVROUWEN -> R.drawable.game_schoppenvrouwen
        GameType.VERRADERS_AAN_BOORD -> R.drawable.game_verradersaanboord
        GameType.JANKEN -> R.drawable.game_janken
        GameType.BEVERCLAN -> R.drawable.game_beverclan
        GameType.CODENAMES -> R.drawable.game_codenames
        else -> null
    }
}

fun getGameLogoResIdByName(name: String): Int? {
    val norm = name.trim().lowercase().replace(" ", "")
    return when {
        norm.contains("balzak") -> R.drawable.game_balzakken
        norm.contains("beverclan") -> R.drawable.game_beverclan
        norm.contains("bever") -> R.drawable.game_beverbende
        norm.contains("duizend") -> R.drawable.game_duizenden
        norm.contains("fifty") -> R.drawable.game_fiftyfifty
        norm.contains("jat") -> R.drawable.game_jatten
        norm.contains("love") -> R.drawable.game_loveletter
        norm.contains("nmbr") -> R.drawable.game_nmbr9
        norm.contains("pighole") || norm.contains("varken") -> R.drawable.game_pighole
        norm.contains("quick") -> R.drawable.game_quickstop
        norm.contains("qwixx") -> R.drawable.game_qwixx
        norm.contains("regenworm") || norm.contains("worm") -> R.drawable.game_regenwormen
        norm.contains("ticket") || norm.contains("trein") -> R.drawable.game_tickettoride
        norm.contains("risk") -> R.drawable.game_risk
        norm.contains("keez") -> R.drawable.game_keezen
        norm.contains("bok") || norm.contains("geit") -> R.drawable.game_bokkenschieten
        norm.contains("sabot") || norm.contains("mijn") -> R.drawable.game_saboteur
        norm.contains("mot") -> R.drawable.game_valsemotten
        norm.contains("lama") || norm.contains("cadabra") -> R.drawable.game_lamacadabra
        norm.contains("monopoly") || norm.contains("deal") -> R.drawable.game_monopolydeal
        norm.contains("toren") || norm.contains("tower") -> R.drawable.game_fivetowers
        norm.contains("wizard") -> R.drawable.game_wizard
        norm.contains("take5") -> R.drawable.game_take5
        norm == "l.a.m.a." || norm == "lama" -> R.drawable.game_lamaclassic
        norm.contains("boonanza") || norm.contains("bohnanza") -> R.drawable.game_boonanza
        norm.contains("ligretto") -> R.drawable.game_ligretto
        norm.contains("koehandel") -> R.drawable.game_koehandel
        norm.contains("crew") -> R.drawable.game_decrew
        norm.contains("keeropkeer") -> R.drawable.game_keeropkeer
        norm.contains("clever") -> R.drawable.game_clever
        norm.contains("qwinto") -> R.drawable.game_qwinto
        norm.contains("dizzle") -> R.drawable.game_dizzle
        norm.contains("wingspan") -> R.drawable.game_wingspan
        norm.contains("catan") -> R.drawable.game_catan
        norm.contains("carcassonne") -> R.drawable.game_carcassonne
        norm.contains("kwakzalver") -> R.drawable.game_kwakzalvers
        norm.contains("dorado") -> R.drawable.game_eldorado
        norm.contains("weerwol") -> R.drawable.game_weerwolven
        norm.contains("kippen") || norm.contains("schikken") -> R.drawable.game_kippenschikken
        norm.contains("flits") -> R.drawable.game_flits
        norm.contains("flip7") || norm.contains("flip") -> R.drawable.game_flip7
        norm.contains("amerikaansjoker") -> R.drawable.game_amerikaansjokeren
        norm.contains("joker") -> R.drawable.game_jokeren
        norm.contains("schoppenvrouw") || norm.contains("hartenjag") -> R.drawable.game_schoppenvrouwen
        norm.contains("verrader") || norm.contains("muiter") -> R.drawable.game_verradersaanboord
        norm.contains("janken") -> R.drawable.game_janken
        norm.contains("codenames") || norm.contains("codename") -> R.drawable.game_codenames
        else -> null
    }
}

@Composable
fun GameLogoImage(
    gameType: GameType,
    modifier: Modifier = Modifier,
    size: Dp = 56.dp,
    cornerRadius: Dp = 14.dp
) {
    val resId = getGameLogoResId(gameType)
    if (resId != null) {
        Image(
            painter = painterResource(id = resId),
            contentDescription = gameType.displayName,
            contentScale = ContentScale.Crop,
            modifier = modifier
                .size(size)
                .clip(RoundedCornerShape(cornerRadius))
        )
    } else {
        Box(
            modifier = modifier
                .size(size)
                .clip(RoundedCornerShape(cornerRadius))
                .background(PrimaryBlue.copy(alpha = 0.12f)),
            contentAlignment = Alignment.Center
        ) {
            Icon(
                imageVector = when (gameType) {
                    GameType.THIRTY_SECONDS -> Icons.Default.Timer
                    GameType.CRANIUM -> Icons.Default.Psychology
                    GameType.CROCKINOLE -> Icons.Default.RadioButtonChecked
                    else -> Icons.Default.Casino
                },
                contentDescription = gameType.displayName,
                tint = PrimaryBlue,
                modifier = Modifier.size(size * 0.55f)
            )
        }
    }
}

@Composable
fun GameLogoImageByName(
    gameName: String,
    modifier: Modifier = Modifier,
    size: Dp = 44.dp,
    cornerRadius: Dp = 10.dp
) {
    val resId = getGameLogoResIdByName(gameName)
    if (resId != null) {
        Image(
            painter = painterResource(id = resId),
            contentDescription = gameName,
            contentScale = ContentScale.Crop,
            modifier = modifier
                .size(size)
                .clip(RoundedCornerShape(cornerRadius))
        )
    } else {
        Box(
            modifier = modifier
                .size(size)
                .clip(RoundedCornerShape(cornerRadius))
                .background(PrimaryBlue.copy(alpha = 0.12f)),
            contentAlignment = Alignment.Center
        ) {
            Icon(
                imageVector = when {
                    gameName.contains("30", ignoreCase = true) -> Icons.Default.Timer
                    gameName.contains("cranium", ignoreCase = true) -> Icons.Default.Psychology
                    gameName.contains("crok", ignoreCase = true) -> Icons.Default.RadioButtonChecked
                    else -> Icons.Default.Casino
                },
                contentDescription = gameName,
                tint = PrimaryBlue,
                modifier = Modifier.size(size * 0.55f)
            )
        }
    }
}
