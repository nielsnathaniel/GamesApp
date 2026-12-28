package nl.nnbp.gamesapp

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.NavType
import androidx.navigation.compose.*
import androidx.navigation.navArgument
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.ui.components.AppOnboardingDialog
import nl.nnbp.gamesapp.ui.navigation.Screen
import nl.nnbp.gamesapp.ui.screens.games.GamesOverviewScreen
import nl.nnbp.gamesapp.ui.screens.games.balzakken.BalzakkenScreen
import nl.nnbp.gamesapp.ui.screens.games.beverbende.BeverbendeScreen
import nl.nnbp.gamesapp.ui.screens.games.cranium.CraniumScreen
import nl.nnbp.gamesapp.ui.screens.games.crockinole.CrockinoleScreen
import nl.nnbp.gamesapp.ui.screens.games.duizenden.DuizendenScreen
import nl.nnbp.gamesapp.ui.screens.games.fiftyfifty.FiftyFiftyScreen
import nl.nnbp.gamesapp.ui.screens.games.risk.RiskScreen
import nl.nnbp.gamesapp.ui.screens.games.jatten.JattenScreen
import nl.nnbp.gamesapp.ui.screens.games.loveletter.LoveLetterScreen
import nl.nnbp.gamesapp.ui.screens.games.nmbr9.Nmbr9Screen
import nl.nnbp.gamesapp.ui.screens.games.pighole.PigHoleScreen
import nl.nnbp.gamesapp.ui.screens.games.quickstop.QuickstopScreen
import nl.nnbp.gamesapp.ui.screens.games.qwixx.QwixxScreen
import nl.nnbp.gamesapp.ui.screens.games.regenwormen.RegenwormenScreen
import nl.nnbp.gamesapp.ui.screens.games.thirtyseconds.ThirtySecondsScreen
import nl.nnbp.gamesapp.ui.screens.games.tickettoride.TicketToRideScreen
import nl.nnbp.gamesapp.ui.screens.games.keezen.KeezenScreen
import nl.nnbp.gamesapp.ui.screens.games.bokkenschieten.BokkenSchietenScreen
import nl.nnbp.gamesapp.ui.screens.games.saboteur.SaboteurScreen
import nl.nnbp.gamesapp.ui.screens.games.valsemotten.ValseMottenScreen
import nl.nnbp.gamesapp.ui.screens.games.lamacadabra.LamaCadabraScreen
import nl.nnbp.gamesapp.ui.screens.games.monopolydeal.MonopolyDealScreen
import nl.nnbp.gamesapp.ui.screens.games.fivetowers.FiveTowersScreen
import nl.nnbp.gamesapp.ui.screens.games.nineninenine.WizardScreen
import nl.nnbp.gamesapp.ui.screens.games.nineninenine.NineNineNineCardGameScreen
import nl.nnbp.gamesapp.ui.screens.games.nineninenine.NineNineNineDiceGameScreen
import nl.nnbp.gamesapp.ui.screens.games.nineninenine.NineNineNineBoardGameScreen
import nl.nnbp.gamesapp.ui.screens.games.nineninenine.KippenSchikkenScreen
import nl.nnbp.gamesapp.ui.screens.games.nineninenine.FlitsScreen
import nl.nnbp.gamesapp.ui.screens.games.nineninenine.VerradersAanBoordScreen
import nl.nnbp.gamesapp.ui.screens.games.nineninenine.JankenScreen
import nl.nnbp.gamesapp.ui.screens.games.nineninenine.BeverclanScreen
import nl.nnbp.gamesapp.ui.screens.games.nineninenine.CodenamesScreen
import nl.nnbp.gamesapp.ui.screens.games.flip7.Flip7Screen
import nl.nnbp.gamesapp.ui.screens.games.classiccards.JokerenScreen
import nl.nnbp.gamesapp.ui.screens.games.classiccards.AmerikaansJokerenScreen
import nl.nnbp.gamesapp.ui.screens.games.classiccards.SchoppenvrouwenScreen
import nl.nnbp.gamesapp.ui.screens.settings.CloudSyncScreen
import nl.nnbp.gamesapp.ui.screens.settings.GegevensbeheerScreen
import nl.nnbp.gamesapp.ui.screens.settings.KippenAITrainerScreen
import nl.nnbp.gamesapp.ui.screens.settings.OpgeslagenSpelersScreen
import nl.nnbp.gamesapp.ui.screens.settings.QuickReferenceScreen
import nl.nnbp.gamesapp.ui.screens.settings.SettingsScreen
import nl.nnbp.gamesapp.ui.screens.settings.SpelsessiesBeheerScreen
import nl.nnbp.gamesapp.ui.screens.statistics.StatisticsScreen
import nl.nnbp.gamesapp.ui.theme.GamesAppTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            val scoreManager = remember { nl.nnbp.gamesapp.data.ScoreManager.getInstance(applicationContext) }
            val themeMode by scoreManager.themeMode.collectAsState()
            val isDark = when (themeMode) {
                "LIGHT" -> false
                "SYSTEM" -> androidx.compose.foundation.isSystemInDarkTheme()
                else -> true
            }

            GamesAppTheme(darkTheme = isDark) {
                val onboardingPrefs = remember { getSharedPreferences("games_app_onboarding_prefs", MODE_PRIVATE) }
                var showOnboarding by remember { mutableStateOf(!onboardingPrefs.getBoolean("has_seen_onboarding_v1", false)) }

                Surface(
                    modifier = Modifier.fillMaxSize(),
                    color = MaterialTheme.colorScheme.background
                ) {
                    GamesAppMainShell()
                    if (showOnboarding) {
                        AppOnboardingDialog(
                            onFinish = {
                                onboardingPrefs.edit().putBoolean("has_seen_onboarding_v1", true).apply()
                                showOnboarding = false
                            }
                        )
                    }
                }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        nl.nnbp.gamesapp.data.CloudSyncManager.getInstance(applicationContext).syncNowIfNeeded()
    }
}

@Composable
fun GamesAppMainShell() {
    val navController = rememberNavController()
    val navBackStackEntry by navController.currentBackStackEntryAsState()
    val currentRoute = navBackStackEntry?.destination?.route

    val isTopLevelRoute = currentRoute in listOf(
        Screen.Games.route,
        Screen.Statistics.route,
        Screen.Settings.route
    )

    Scaffold(
        bottomBar = {
            if (isTopLevelRoute) {
                NavigationBar {
                    Screen.bottomNavItems.filterNotNull().forEach { screen ->
                        NavigationBarItem(
                            icon = { screen.icon?.let { Icon(it, contentDescription = screen.title) } },
                            label = { Text(screen.title) },
                            selected = currentRoute == screen.route,
                            onClick = {
                                navController.navigate(screen.route) {
                                    popUpTo(navController.graph.findStartDestination().id) {
                                        saveState = true
                                    }
                                    launchSingleTop = true
                                    restoreState = true
                                }
                            }
                        )
                    }
                }
            }
        }
    ) { innerPadding ->
        NavHost(
            navController = navController,
            startDestination = Screen.Games.route,
            modifier = Modifier.padding(innerPadding)
        ) {
            composable(Screen.Games.route) {
                GamesOverviewScreen(
                    onGameSelected = { game ->
                        navController.navigate(Screen.GameSetup.createRoute(game.id, resume = false))
                    },
                    onResumeActiveGame = { gameId ->
                        navController.navigate(Screen.GameSetup.createRoute(gameId, resume = true))
                    }
                )
            }

            composable(Screen.Statistics.route) {
                StatisticsScreen(
                    onNavigateToSessions = {
                        navController.navigate(Screen.SpelsessiesBeheer.route)
                    }
                )
            }

            composable(Screen.Settings.route) {
                SettingsScreen(
                    onNavigateToPlayers = {
                        navController.navigate(Screen.OpgeslagenSpelers.route)
                    },
                    onNavigateToSessions = {
                        navController.navigate(Screen.SpelsessiesBeheer.route)
                    },
                    onNavigateToDataManagement = {
                        navController.navigate(Screen.Gegevensbeheer.route)
                    },
                    onNavigateToCloudSync = {
                        navController.navigate(Screen.CloudSync.route)
                    },
                    onNavigateToQuickReference = {
                        navController.navigate(Screen.QuickReference.route)
                    },
                    onNavigateToKippenAITrainer = {
                        navController.navigate(Screen.KippenAITrainer.route)
                    }
                )
            }

            composable(Screen.QuickReference.route) {
                QuickReferenceScreen(
                    onNavigateBack = { navController.popBackStack() }
                )
            }

            composable(Screen.KippenAITrainer.route) {
                KippenAITrainerScreen(
                    onNavigateBack = { navController.popBackStack() }
                )
            }

            composable(Screen.Gegevensbeheer.route) {
                GegevensbeheerScreen(
                    onNavigateBack = { navController.popBackStack() },
                    onNavigateToPlayers = { navController.navigate(Screen.OpgeslagenSpelers.route) },
                    onNavigateToSessions = { navController.navigate(Screen.SpelsessiesBeheer.route) },
                    onNavigateToCloudSync = { navController.navigate(Screen.CloudSync.route) }
                )
            }

            composable(Screen.CloudSync.route) {
                CloudSyncScreen(
                    onNavigateBack = { navController.popBackStack() }
                )
            }

            composable(Screen.OpgeslagenSpelers.route) {
                OpgeslagenSpelersScreen(
                    onNavigateBack = { navController.popBackStack() }
                )
            }

            composable(Screen.SpelsessiesBeheer.route) {
                SpelsessiesBeheerScreen(
                    onNavigateBack = { navController.popBackStack() }
                )
            }

            // Route handler voor elk van de 16 spellen
            composable(
                route = Screen.GameSetup.route,
                arguments = listOf(
                    navArgument("gameId") { type = NavType.StringType },
                    navArgument("resume") {
                        type = NavType.BoolType
                        defaultValue = false
                    }
                )
            ) { backStackEntry ->
                val gameId = backStackEntry.arguments?.getString("gameId") ?: ""
                val resume = backStackEntry.arguments?.getBoolean("resume") ?: false
                val gameType = GameType.fromId(gameId) ?: GameType.BALZAKKEN

                when (gameType) {
                    GameType.BALZAKKEN -> BalzakkenScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.BEVERBENDE -> BeverbendeScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.DUIZENDEN -> DuizendenScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.CROCKINOLE -> CrockinoleScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.NMBR9 -> Nmbr9Screen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.REGENWORMEN -> RegenwormenScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.JATTEN -> JattenScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.LOVE_LETTER -> LoveLetterScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.QWIXX -> QwixxScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.PIG_HOLE -> PigHoleScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.TICKET_TO_RIDE -> TicketToRideScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.QUICKSTOP -> QuickstopScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.THIRTY_SECONDS -> ThirtySecondsScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.CRANIUM -> CraniumScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.FIFTY_FIFTY -> FiftyFiftyScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.RISK -> RiskScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.KEEZEN -> KeezenScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.BOKKEN_SCHIETEN -> BokkenSchietenScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.SABOTEUR -> SaboteurScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.VALSE_MOTTEN -> ValseMottenScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.LAMA_CADABRA -> LamaCadabraScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.MONOPOLY_DEAL -> MonopolyDealScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.FIVE_TOWERS -> FiveTowersScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.WIZARD -> WizardScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.TAKE_5, GameType.LAMA_CLASSIC, GameType.BOONANZA, GameType.LIGRETTO, GameType.KOEHANDEL, GameType.DE_CREW ->
                        NineNineNineCardGameScreen(gameType = gameType, onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.KEER_OP_KEER, GameType.CLEVER, GameType.QWINTO, GameType.DIZZLE ->
                        NineNineNineDiceGameScreen(gameType = gameType, onNavigateBack = { navController.popBackStack() })
                    GameType.WINGSPAN, GameType.CATAN, GameType.CARCASSONNE, GameType.KWAKZALVERS, GameType.EL_DORADO, GameType.WEERWOLVEN ->
                        NineNineNineBoardGameScreen(gameType = gameType, onNavigateBack = { navController.popBackStack() })
                    GameType.KIPPEN_SCHIKKEN ->
                        KippenSchikkenScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.FLITS ->
                        FlitsScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.FLIP_7 ->
                        Flip7Screen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.JOKEREN ->
                        JokerenScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.AMERIKAANS_JOKEREN ->
                        AmerikaansJokerenScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.SCHOPPENVROUWEN ->
                        SchoppenvrouwenScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.VERRADERS_AAN_BOORD ->
                        VerradersAanBoordScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.JANKEN ->
                        JankenScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.BEVERCLAN ->
                        BeverclanScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                    GameType.CODENAMES ->
                        CodenamesScreen(onNavigateBack = { navController.popBackStack() }, autoResume = resume)
                }
            }
        }
    }
}
