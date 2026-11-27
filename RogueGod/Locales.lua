local _, ns = ...

-- English first; the Spanish client overwrites what it has
local L = {
	PREFIX = "|cfffff468RogueGod:|r ",
	SUBTITLE = "Quality of life for rogues",
	YARDS = "yd",
	METERS = "m",
	SECONDS = "%ds",
	NONE = "none",
	NOT_IN_COMBAT = "can't do that in combat.",
	OTHER_CLASS = "only for a rogue: on this character it stays hidden.",
	UNLOCKED = "displays unlocked: drag them where you want, then lock them (right-click the minimap button).",
	LOCKED = "displays locked.",
	REMINDERS = "Reminders",

	-- Poisons
	HAND_MAIN = "Main hand",
	HAND_OFF = "Off hand",
	HAND_MAIN_SHORT = "MH",
	HAND_OFF_SHORT = "OH",
	POISON_NAMES = {
		instant = "Instant Poison", deadly = "Deadly Poison", crippling = "Crippling Poison",
		mindnumbing = "Mind-numbing Poison", wound = "Wound Poison",
	},
	POISON_AUTO = "The last one you put on it",
	POISON_NONE = "No poison",
	POISON_NO_WEAPON = "no weapon",
	POISON_LEFT = "Poisoned: %s left, %d charges",
	POISON_NONE_BAGS = "No %s in your bags, nor any other poison you can use.",
	CLICK_POISON = "Click: put on %s (you have %d)",
	POISON_STOCK = "Poisons in your bags",
	POISON_STOCK_HINT = "The reminder shows with fewer than %d of the ones you use.",
	POISON_BAGS = "poisons in your bags: %s.",
	POISON_HIDDEN = "(the game hides your weapons' poisons right now: this is the last it said)",

	-- Slice and Dice
	SLICE_NAME = "Slice and Dice",
	SLICE_MISSING = "No %s!",
	SLICE_WATCHING = "%s: watching spells %s.",
	SLICE_NOT_READY = "the bar isn't set up yet: the addon builds it out of combat.",
	SLICE_REFUSED = "the game didn't take the bar, so it won't fill.",

	-- Combo points
	COMBO_NAME = "Combo points",

	-- Death Mark
	DEATH_MARK_NAME = "Death Mark",
	DEATH_MARK_UNKNOWN = "you don't know %s: the countdown shows once you learn it (Subtlety's last talent).",
	DEATH_MARK_NOT_READY = "the countdown for %s isn't set up yet: the addon builds it out of combat.",
	DEATH_MARK_WATCHING = "%s: watching your mark on your target.",

	-- Procs
	PROCS_NAME = "Procs",
	PROCS_WATCHING = "%s: watching spells %s.",
	PROCS_NOT_READY = "%s isn't set up yet: the addon builds it out of combat.",
	PROCS_REFUSED = "the game didn't take the animations for %s, so they won't show.",

	PROCS_NO_TALENT = "%s: your build doesn't have it (%s not learnt).",

	-- Your effects on your target, and Kick
	TIMERS_NAME = "Effects on your target",
	INTERRUPT_NAME = "Kick now",
	TARGET_COMBAT_NAME = "Enemy in combat",

	-- Riposte
	REACTIVE_NAME = "Riposte",
	REACTIVE_NOT_KNOWN = "you don't know %s (a Combat talent).",
	REACTIVE_REPORT = "%s: can be used now: %s; cooling down: %s.",
	REACTIVE_POWER = "after a parry, short of energy",
	YES = "yes",
	NO = "no",

	-- Protection potions
	SHIELD_NAME = "Shields",
	SCHOOLS = { fire = "Fire", frost = "Frost", nature = "Nature", shadow = "Shadow", arcane = "Arcane", holy = "Holy" },

	-- Gathering tracking
	CLICK_CAST = "Click: cast %s",
	GATHER_ON = "gathering tracking reminder on.",
	GATHER_OFF = "gathering tracking reminder off.",
	GATHER_HINT = "Herbalism or Mining without its tracking on, out in the world.",

	-- The pulse
	PULSE_NAME = "Ready again",

	-- Swing timers
	SWING_NAME = "Swing timers",

	-- Range
	RANGE = {
		melee = "Melee",
		close = "Close",
		ranged = "Throw range",
		out = "Out of range",
	},
	RANGE_NO_TARGET = "no target.",
	RANGE_REPORT = "%s at %d-%d yd; %s says %s.",
	RANGE_STEPS = "range checks: ",
	RANGE_LOADING = "(some range items not loaded yet)",
	RANGE_YES = "in reach",
	RANGE_NO = "out of reach",
	UNITS_SET = "range in %s.",
	THREAT = "AGGRO %d%%",
	THREAT_PULLED = "YOU HAVE AGGRO!",
	THREAT_NAME = "Aggro",

	-- Options
	TAB_POISONS = "Reminders",
	SEC_REPAIR = "Gear, bags and group",
	OPT_REPAIR = "Remind me when my gear wears out or my bags fill up (out of combat)",
	OPT_REPAIR_LOW = "Gear under (%)",
	OPT_REPAIR_BAGS = "Free bag slots, this many or fewer",
	OPT_GROUP_BUFFS = "In a group, my buffs someone lacks, with a click to cast it on them",
	REPAIR_HINT = "A merchant who repairs says in the chat how worn your gear is. A rogue has no buffs to give its group: that reminder stays quiet, it's there for the family's other classes.",
	SEC_GATHER = "Gathering tracking",
	OPT_GATHER = "Herbalism or Mining: remind me to turn on %s or %s out in the world",
	OPT_PROC_VENOM = "Poison dripping down both sides of you with %s",
	OPT_PROC_QUICK = "A quick gust at your feet with %s",
	OPT_PROC_POISED = "A small star over your head with %s",
	SEC_TIMERS = "Effects on your target",
	OPT_TIMERS = "Small icons beside your target's nameplate with the seconds your effects have left",
	OPT_TIMERS_TEST = "See them",
	TIMERS_HINT = "Only yours and only of what you know, each with its switch. The game itself writes the seconds (and Deadly Poison's stacks), so they work in combat too. They keep their order: one that isn't on leaves its spot empty. Without nameplates they go where you put them with Move displays.",
	SEC_TARGET_COMBAT = "Enemy in combat",
	OPT_TARGET_COMBAT = "Small crossed swords by your target while it's in combat",
	OPT_TARGET_COMBAT_PLAYERS = "Only enemy players (for PvP)",
	OPT_TARGET_COMBAT_TEST = "See them",
	TARGET_COMBAT_HINT = "Out of combat, Vanish and Stealth can still take you to a Sap. At the top right of the nameplate, or where you put them with Move displays.",
	SEC_INTERRUPT = "Interrupt",
	OPT_INTERRUPT = "%s's icon by your target while it casts, it's ready and in reach",
	OPT_INTERRUPT_TEST = "See it",
	INTERRUPT_HINT = "Forever may hide what your target casts, but not that it's casting. Whether that cast can be interrupted may be hidden too: then it shows anyway. %s must be off cooldown, with energy enough, and the target in melee reach.",
	SEC_REACTIVE = "Riposte",
	OPT_REACTIVE = "Its icon big in the middle when you can use %s, after you parry",
	OPT_REACTIVE_STAY = "Keep it up while you can use it",
	OPT_REACTIVE_TEST = "See it",
	REACTIVE_HINT = "Riposte leaves no buff, so the addon asks the game whether you can cast it, which Forever doesn't hide in combat. Grey while you lack the energy. Drag it with Move displays.",
	SEC_SHIELD = "Shields",
	OPT_SHIELD = "A bar with what's left of a shield on you: a protection potion, a priest's Power Word: Shield",
	OPT_SHIELD_TEXT = "How much it still absorbs",
	OPT_SHIELD_TIME = "The time it has left",
	OPT_SHIELD_COLOR = "Colour: %s",
	SHIELD_HINT = "Fire, Frost, Nature, Shadow, Arcane and Holy protection potions absorb that school's damage for 2 minutes. Forever hides how much in combat, but the game fills the bar itself. A priest's Power Word: Shield shows too, once the game lets the addon read your buffs (out of combat). The game only gives the total of every shield on you. Drag it with Move displays.",
	TAB_COMBAT = "Combat",
	TAB_PROCS = "Procs",
	TAB_SWING = "Swing timers",
	TAB_RANGE = "Range",
	SEC_POISONS = "Poisons on your weapons",
	OPT_POISONS_ON = "Remind me when a weapon has no poison, or it's running out",
	OPT_POISON_MAIN = "Main hand",
	OPT_POISON_OFF = "Off hand",
	OPT_POISON_MINUTES = "Warn this many minutes before it wears off",
	OPT_POISON_CHARGES = "Or with this few charges left (0: never)",
	OPT_POISON_COMBAT = "Also in combat",
	OPT_POISON_CLICK = "Click a reminder to put the poison on (out of combat)",
	POISONS_HINT = "Each weapon gets the poison you choose, or the last one you put on it, or else Instant on the main hand and Deadly on the off hand. A click uses the best rank you carry. If the weapon already has a poison, the game asks before replacing it.",
	SEC_STOCK = "In your bags",
	OPT_STOCK = "Remind me when I'm running out of the poisons I use (out of combat)",
	OPT_STOCK_LOW = "Fewer than",
	SEC_REAGENTS = "Reagents",
	OPT_REAGENTS = "Remind me when Flash Powder or Blinding Powder run low, unless %s spares me them",
	REAGENTS_HINT = "Flash Powder for Vanish (under 5) and Blinding Powder for Blind (under 3), only for the spells you know and out of combat. The legacy talent Reagent Economy does away with the ones vendors sell, so Flash Powder; Blinding Powder you make. A merchant that sells one you're low on says so in the chat.",
	SEC_RESPEC = "Class trainer",
	OPT_RESPEC = "When the talent reset price drops, under your trainer's window",
	RESPEC_HINT = "Blizzard doesn't publish it: players report a step up with each reset (1, 5, 10, then 5 g more up to 50 g) and a step down for each week since the last one. The price the trainer asks is the real one.",
	OPT_SLICE = "A bar with the time %s has left",
	OPT_SLICE_MISSING = "A red warning when it drops in a fight, with an enemy targeted",
	OPT_SLICE_COMBO = "The warning only with combo points to spend on it",
	OPT_SLICE_TEST = "See the bar",
	SLICE_HINT = "In combat Forever hides your buffs from addons, so the game itself draws the bar; changes made in a fight wait until it's over. The warning lies under the bar and shows when the bar goes. Drag them with Move displays.",
	SEC_COMBO = "Combo points",
	OPT_COMBO = "Your combo points, big, near your character",
	OPT_COMBO_SIZE = "Size of each point",
	OPT_COMBO_GAP = "Space between them",
	OPT_COMBO_GLOW = "A glow with five: time to finish",
	OPT_COMBO_FULL = "Their colour with five",
	OPT_COMBO_TEST = "See them fill",
	OPT_DEATH_MARK = "The seconds until your %s goes off, big",
	OPT_DEATH_MARK_TEST = "See the countdown",
	DEATH_MARK_HINT = "%s marks your target, stores part of the damage you deal and lets it go after 6 seconds. Only your own mark counts. The game itself shows it, so it works in combat too.",
	OPT_PROC_GHOSTLY = "Ghostly mist up both sides of you with %s",
	OPT_PROC_REMORSELESS = "A red target at your feet with %s",
	OPT_PROC_COLOR = "Colour",
	OPT_PROC_TEST = "See how it looks",
	OPT_PROCS_SIZE = "Size (%)",
	OPT_PROCS_X = "Left or right",
	OPT_PROCS_Y = "Down or up",
	OPT_PROCS_GAP = "Space between the two sides of the mist",
	OPT_PROCS_ALPHA = "Strength as it procs (%)",
	OPT_PROCS_CALM = "Strength afterwards, while it lasts (%)",
	OPT_PROCS_TIMER = "The seconds they have left",
	OPT_PROCS_TIMER_SIZE = "Size of the number",
	PROCS_HINT = "Ghostly Strike: Ambush or Garrote without Stealth for 7 seconds. Remorseless Attacks: after a kill, 40% more critical strike chance on your next Sinister Strike, Backstab, Ambush, Mutilate or Ghostly Strike, for 20 seconds. Venom: after Shank, your poisons 30% stronger for 6 seconds. Quick Getaway: 35% faster for 3 seconds after Sap. Poised: at full energy out of combat, your next ability costs 10 less. Each shows only if you have its talent. A burst as each comes, then a calmer version while it lasts. The game itself shows them, so they work in combat too; changes made in a fight wait until it's over. You can also drag them with Move displays.",
	SEC_PULSE = "Ready again",
	OPT_PULSE = "The icon big in the middle each time one of these big cooldowns is ready again (only the ones you know)",
	OPT_PULSE_ALPHA = "Strength (%)",
	OPT_PULSE_COLOR = "Colour of the shine behind it",
	OPT_PULSE_TEST = "See it",
	PULSE_HINT = "It pops up and fades in under a second. In combat Forever hides how long a cooldown has left, but not whether it's running, so it shows in fights too. Drag it with Move displays.",
	SEC_SWING = "A bar for each weapon",
	OPT_SWING_ON = "Swing timer bars",
	OPT_SWING_MAIN = "Main hand",
	OPT_SWING_OFF = "Off hand",
	OPT_SWING_RANGED = "Thrown or ranged",
	OPT_SWING_BLIZZARD = "Hide Blizzard's swing timers",
	OPT_SWING_BY_RANGE = "Only the bars for where you are: the melee ones in melee range, the ranged one further away",
	OPT_SWING_ICON = "The weapon's icon on the left",
	OPT_SWING_COLOR = "Colour: %s",
	OPT_SWING_TEST = "See them swing",
	SWING_HINT = "Each bar starts dim, lights up as the swing comes and flashes when it goes. It shows while you attack with that weapon and goes a moment after you stop. Forever tells the game each swing, in combat too. Drag them with Move displays.",
	SEC_DISTANCE = "When and what",
	OPT_RANGE_ON = "Show how far away your target is",
	OPT_ONLY_COMBAT = "Only in combat",
	OPT_MELEE_LABEL = "Write \"%s\" instead of the number in melee",
	OPT_UNIT_LABEL = "Show yd or m after the number",
	SEC_LOOK = "Look",
	OPT_DISPLAY = "Show",
	DISPLAY = { number = "One number (22 yd)", bracket = "Between two checks (20-25 yd)" },
	OPT_UNITS = "Units",
	UNITS = { yards = "Yards", meters = "Metres" },
	OPT_FONT = "Font",
	FONTS = { fredoka = "Fredoka", changa = "Changa", game = "The game's" },
	OPT_STYLE = "Style",
	STYLE = { text = "Number", icon = "Colour square", both = "Both" },
	OPT_POSITION = "Where",
	POSITION = { plate = "On the target's nameplate", free = "Where I put it" },
	OPT_PLATE_SIDE = "Side of the nameplate",
	PLATE_SIDE = { top = "Above", bottom = "Below", left = "Left", right = "Right" },
	OPT_PLATE_GAP = "Distance from the nameplate",
	PREVIEW_HINT = "Click a sample to change its colour",
	SEC_THREAT = "Aggro in groups",
	OPT_THREAT = "Warn me before I pull aggro off the tank",
	OPT_THREAT_PCT = "From (% of the tank's threat)",
	THREAT_HINT = "Solo you always have the aggro, so this only shows in a group.",
	OPT_SIZE = "Size",
	OPT_WIDTH = "Width",
	OPT_HEIGHT = "Height",
	OPT_BAR_TIME = "The seconds left",
	OPT_BAR_ICON = "The icon on the left",
	OPT_COLOR = "Colour",
	OPT_GLOW_COLOR = "Colour of the glow",
	OPT_TIMER_SIZE = "Size of the number",
	TRY = "Try it",
	UNLOCK = "Unlock to move",
	LOCK = "Lock",
	OPT_MINIMAP_BUTTON = "Minimap button",

	-- Talent reset price, under the class trainer's window
	RESPEC_TITLE = "Talent reset",
	RESPEC_CLASS = "Class talents",
	RESPEC_LEGACY = "Legacy talents",
	RESPEC_LAST = "Last one %s ago, for %s",
	RESPEC_NOW = "Now: %s",
	RESPEC_NOW_ABOUT = "Now: about %s",
	RESPEC_DROPS = "Drops to %s %s (in %s)",
	RESPEC_LOWEST = "It's at its lowest",
	RESPEC_ASKED = "The trainer asked %s, %s ago",
	RESPEC_UNKNOWN = "%s doesn't know when you last reset yet: it writes it down the next time you pay for one.",
	RESPEC_TODAY = "today at %s",
	RESPEC_TOMORROW = "tomorrow at %s",
	RESPEC_ON = "on %s at %s",
	RESPEC_WEEKDAYS = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" },
	RESPEC_MINUTES = "%d min",
	RESPEC_HOURS = "%d h",
	RESPEC_DAYS = "%d days",

	-- Minimap button
	TIP_LEFT = "Left-click: options",
	TIP_RIGHT_UNLOCK = "Right-click: unlock the displays to move them",
	TIP_RIGHT_LOCK = "Right-click: lock the displays",
	TIP_DRAG = "Drag: move this button",
	TIP_POISON = "%s: %d",

	HELP = {
		"|cfffff468RogueGod|r commands:",
		"  /roguegod  - options (or click the minimap button)",
		"  /roguegod unlock | lock  - move the displays",
		"  /roguegod poisons  - what the addon sees of your poisons",
		"  /roguegod slice  - try the Slice and Dice bar",
		"  /roguegod combo  - try the combo points",
		"  /roguegod procs  - try the proc effects (each needs its talent)",
		"  /roguegod riposte  - try Riposte's icon, and what the game says of it",
		"  /roguegod timers  - try the icons of your effects on your target",
		"  /roguegod interrupt  - try Kick's warning",
		"  /roguegod combat  - try the enemy-in-combat swords",
		"  /roguegod gather  - the gathering tracking reminder on or off",
		"  /roguegod deathmark  - try the Death Mark countdown",
		"  /roguegod swing  - try the swing timers (swinglog: each swing in the chat)",
		"  /roguegod kick  - try the pulse for Kick ready",
		"  /roguegod range  - what each range check says about your target",
		"  /roguegod meters | yards  - the range in metres or yards",
		"  /roguegod respec  - when the talent reset price drops",
		"  /roguegod button  - show or hide the minimap button",
	},
}

if GetLocale() == "esES" or GetLocale() == "esMX" then
	L.SUBTITLE = "Mejoras para pícaros"
	L.NONE = "ninguno"
	L.NOT_IN_COMBAT = "no se puede en combate."
	L.OTHER_CLASS = "solo para un pícaro: en este personaje no se muestra."
	L.UNLOCKED = "avisos desbloqueados: arrástralos donde quieras y luego bloquéalos (clic derecho en el botón del minimapa)."
	L.LOCKED = "avisos bloqueados."
	L.REMINDERS = "Avisos"

	L.HAND_MAIN = "Mano derecha"
	L.HAND_OFF = "Mano izquierda"
	L.HAND_MAIN_SHORT = "MD"
	L.HAND_OFF_SHORT = "MI"
	L.POISON_NAMES = {
		instant = "Veneno instantáneo", deadly = "Veneno mortal", crippling = "Veneno entorpecedor",
		mindnumbing = "Veneno de aturdimiento mental", wound = "Veneno hiriente",
	}
	L.POISON_AUTO = "El último que le pusiste"
	L.POISON_NONE = "Sin veneno"
	L.POISON_NO_WEAPON = "sin arma"
	L.POISON_LEFT = "Envenenada: le quedan %s, %d cargas"
	L.POISON_NONE_BAGS = "No llevas %s ni ningún otro veneno que puedas usar."
	L.CLICK_POISON = "Clic: ponerle %s (llevas %d)"
	L.POISON_STOCK = "Venenos en tus bolsas"
	L.POISON_STOCK_HINT = "El aviso sale con menos de %d de los que usas."
	L.POISON_BAGS = "venenos en tus bolsas: %s."
	L.POISON_HIDDEN = "(ahora el juego esconde los venenos de tus armas: esto es lo último que dijo)"

	L.SLICE_NAME = "Hacer picadillo"
	L.SLICE_MISSING = "¡Sin %s!"
	L.SLICE_WATCHING = "%s: vigilando los hechizos %s."
	L.SLICE_NOT_READY = "la barra aún no está montada: el addon la monta fuera de combate."
	L.SLICE_REFUSED = "el juego no aceptó la barra, así que no se llenará."

	L.COMBO_NAME = "Puntos de combo"

	L.DEATH_MARK_NAME = "Death Mark"
	L.DEATH_MARK_UNKNOWN = "no conoces %s: la cuenta atrás sale cuando lo aprendas (el último talento de Sutileza)."
	L.DEATH_MARK_NOT_READY = "la cuenta atrás de %s aún no está montada: el addon la monta fuera de combate."
	L.DEATH_MARK_WATCHING = "%s: vigilando tu marca sobre tu objetivo."

	L.PROCS_NAME = "Procs"
	L.PROCS_WATCHING = "%s: vigilando los hechizos %s."
	L.PROCS_NOT_READY = "%s aún no está montado: el addon lo monta fuera de combate."
	L.PROCS_REFUSED = "el juego no aceptó las animaciones de %s, así que no saldrán."

	L.PROCS_NO_TALENT = "%s: tu build no lo tiene (no has aprendido %s)."

	L.TIMERS_NAME = "Efectos en tu objetivo"
	L.INTERRUPT_NAME = "Patada ya"
	L.TARGET_COMBAT_NAME = "Enemigo en combate"

	L.REACTIVE_NAME = "Riposte"
	L.REACTIVE_NOT_KNOWN = "no conoces %s (un talento de Combate)."
	L.REACTIVE_REPORT = "%s: se puede usar ahora: %s; en reutilización: %s."
	L.REACTIVE_POWER = "tras parar, falta energía"
	L.YES = "sí"
	L.NO = "no"

	L.SHIELD_NAME = "Escudos"
	L.SCHOOLS = { fire = "Fuego", frost = "Escarcha", nature = "Naturaleza", shadow = "Sombras", arcane = "Arcano", holy = "Sagrado" }

	L.CLICK_CAST = "Clic: lanzar %s"
	L.GATHER_ON = "aviso de rastreo de recolección activado."
	L.GATHER_OFF = "aviso de rastreo de recolección desactivado."
	L.GATHER_HINT = "Herboristería o Minería sin su rastreo puesto, fuera de mazmorras."

	L.PULSE_NAME = "Listo otra vez"

	L.SWING_NAME = "Barras de golpe"

	L.RANGE = {
		melee = "Cuerpo a cuerpo",
		close = "Cerca",
		ranged = "A tiro",
		out = "Fuera de alcance",
	}
	L.RANGE_NO_TARGET = "no tienes objetivo."
	L.RANGE_REPORT = "%s a %d-%d yd; %s dice %s."
	L.RANGE_STEPS = "comprobaciones: "
	L.RANGE_LOADING = "(faltan por cargar algunos objetos de distancia)"
	L.RANGE_YES = "que llega"
	L.RANGE_NO = "que no llega"
	L.UNITS_SET = "distancia en %s."
	L.THREAT = "AGRO %d%%"
	L.THREAT_PULLED = "¡TIENES EL AGRO!"
	L.THREAT_NAME = "Agro"

	L.TAB_POISONS = "Avisos"
	L.SEC_REPAIR = "Equipo, bolsas y grupo"
	L.OPT_REPAIR = "Avisarme cuando se me gaste el equipo o se me llenen las bolsas (fuera de combate)"
	L.OPT_REPAIR_LOW = "Equipo por debajo del (%)"
	L.OPT_REPAIR_BAGS = "Huecos libres en las bolsas, estos o menos"
	L.OPT_GROUP_BUFFS = "En grupo, mis bufos que le faltan a alguien, con un clic para lanzárselo"
	L.REPAIR_HINT = "Un vendedor que repara dice en el chat cómo está tu equipo. El pícaro no tiene bufos para su grupo: ese aviso no saldrá, está para las otras clases de la familia."
	L.SEC_GATHER = "Rastreo de recolección"
	L.OPT_GATHER = "Herboristería o Minería: recordarme poner %s o %s fuera de mazmorras"
	L.OPT_PROC_VENOM = "Veneno goteando a ambos lados con %s"
	L.OPT_PROC_QUICK = "Una ráfaga rápida a tus pies con %s"
	L.OPT_PROC_POISED = "Una estrella pequeña sobre tu cabeza con %s"
	L.SEC_TIMERS = "Efectos en tu objetivo"
	L.OPT_TIMERS = "Iconos pequeños junto a la placa de tu objetivo con los segundos que les quedan a tus efectos"
	L.OPT_TIMERS_TEST = "Verlos"
	L.TIMERS_HINT = "Solo los tuyos y solo de lo que conoces, cada uno con su interruptor. Los segundos (y las cargas del Veneno mortal) los escribe el propio juego, así que también salen en combate. Mantienen su orden: el que no está deja su hueco. Sin placas van donde los pongas con Mover avisos."
	L.SEC_TARGET_COMBAT = "Enemigo en combate"
	L.OPT_TARGET_COMBAT = "Unas espadas cruzadas pequeñas junto a tu objetivo mientras está en combate"
	L.OPT_TARGET_COMBAT_PLAYERS = "Solo jugadores enemigos (para PvP)"
	L.OPT_TARGET_COMBAT_TEST = "Verlas"
	L.TARGET_COMBAT_HINT = "Fuera de combate, Desvanecerse y Sigilo aún pueden llevarte a un Porrazo. Arriba a la derecha de la placa, o donde las pongas con Mover avisos."
	L.SEC_INTERRUPT = "Interrupción"
	L.OPT_INTERRUPT = "El icono de %s junto a tu objetivo cuando lanza algo, está lista y al alcance"
	L.OPT_INTERRUPT_TEST = "Verlo"
	L.INTERRUPT_HINT = "Forever puede esconder lo que lanza tu objetivo, pero no que está lanzando. Si ese hechizo se puede interrumpir también puede estar escondido: entonces sale igual. %s tiene que estar fuera de reutilización, con energía y con el objetivo cuerpo a cuerpo."
	L.SEC_REACTIVE = "Riposte"
	L.OPT_REACTIVE = "Su icono en grande en el centro cuando puedes usar %s, tras parar un golpe"
	L.OPT_REACTIVE_STAY = "Que se quede mientras la puedas usar"
	L.OPT_REACTIVE_TEST = "Verlo"
	L.REACTIVE_HINT = "Riposte no deja bufo, así que el addon le pregunta al juego si la puedes lanzar, y eso Forever no lo esconde en combate. En gris mientras te falta energía. Arrástralo con Mover avisos."
	L.SEC_SHIELD = "Escudos"
	L.OPT_SHIELD = "Una barra con lo que le queda al escudo que llevas: una poción de protección o el Palabra de poder: escudo de un sacerdote"
	L.OPT_SHIELD_TEXT = "Cuánto absorbe todavía"
	L.OPT_SHIELD_TIME = "El tiempo que le queda"
	L.OPT_SHIELD_COLOR = "Color: %s"
	L.SHIELD_HINT = "Las pociones de protección contra fuego, escarcha, naturaleza, sombras, arcano y sagrado absorben el daño de esa escuela durante 2 minutos. En combate Forever esconde cuánto, pero el propio juego rellena la barra. El Palabra de poder: escudo de un sacerdote también sale, en cuanto el juego deja leer tus bufos (fuera de combate). El juego solo da el total de todos los escudos que llevas. Arrástrala con Mover avisos."
	L.TAB_COMBAT = "Combate"
	L.TAB_PROCS = "Procs"
	L.TAB_SWING = "Golpes"
	L.TAB_RANGE = "Distancia"
	L.SEC_POISONS = "Venenos en tus armas"
	L.OPT_POISONS_ON = "Avisarme cuando un arma no tenga veneno o se le esté acabando"
	L.OPT_POISON_MAIN = "Mano derecha"
	L.OPT_POISON_OFF = "Mano izquierda"
	L.OPT_POISON_MINUTES = "Avisar estos minutos antes de que se acabe"
	L.OPT_POISON_CHARGES = "O con estas cargas o menos (0: nunca)"
	L.OPT_POISON_COMBAT = "También en combate"
	L.OPT_POISON_CLICK = "Hacer clic en un aviso para poner el veneno (fuera de combate)"
	L.POISONS_HINT = "Cada arma lleva el veneno que elijas, o el último que le pusiste, o si no instantáneo en la mano derecha y mortal en la izquierda. El clic usa el mejor rango que lleves. Si el arma ya tiene veneno, el juego pregunta antes de cambiarlo."
	L.SEC_STOCK = "En tus bolsas"
	L.OPT_STOCK = "Avisarme cuando se me acaben los venenos que uso (fuera de combate)"
	L.OPT_STOCK_LOW = "Menos de"
	L.SEC_REAGENTS = "Reactivos"
	L.OPT_REAGENTS = "Avisarme cuando me quede poco Polvo destellante o Polvo cegador, salvo los que me ahorre %s"
	L.REAGENTS_HINT = "El Polvo destellante para Desvanecerse (menos de 5) y el Polvo cegador para Ceguera (menos de 3), solo de los hechizos que conoces y fuera de combate. El talento de legado Reagent Economy quita los que venden los vendedores, o sea el Polvo destellante; el cegador lo fabricas tú. Al hablar con un vendedor que tiene uno que te falta, lo dice en el chat."
	L.SEC_RESPEC = "Instructor de clase"
	L.OPT_RESPEC = "Cuándo baja el precio de reiniciar talentos, bajo la ventana del instructor"
	L.RESPEC_HINT = "Blizzard no lo publica: los jugadores cuentan que sube un escalón con cada reinicio (1, 5, 10 y luego 5 g más hasta 50 g) y baja uno por cada semana desde el último. El precio que pide el instructor es el real."
	L.OPT_SLICE = "Una barra con lo que le queda a %s"
	L.OPT_SLICE_MISSING = "Un aviso rojo cuando se acaba en combate, con un enemigo seleccionado"
	L.OPT_SLICE_COMBO = "El aviso solo con puntos de combo para gastar en él"
	L.OPT_SLICE_TEST = "Ver la barra"
	L.SLICE_HINT = "En combate Forever esconde tus bufos a los addons, así que la barra la dibuja el propio juego; lo que cambies en una pelea se aplica al acabar. El aviso está debajo de la barra y asoma cuando la barra se va. Arrástralos con Mover avisos."
	L.SEC_COMBO = "Puntos de combo"
	L.OPT_COMBO = "Tus puntos de combo, grandes, junto a tu personaje"
	L.OPT_COMBO_SIZE = "Tamaño de cada punto"
	L.OPT_COMBO_GAP = "Separación entre ellos"
	L.OPT_COMBO_GLOW = "Un brillo con cinco: toca rematar"
	L.OPT_COMBO_FULL = "Su color con cinco"
	L.OPT_COMBO_TEST = "Verlos llenarse"
	L.OPT_DEATH_MARK = "Los segundos hasta que estalle tu %s, en grande"
	L.OPT_DEATH_MARK_TEST = "Ver la cuenta atrás"
	L.DEATH_MARK_HINT = "%s marca a tu objetivo, guarda parte del daño que le haces y lo suelta a los 6 segundos. Solo cuenta tu propia marca. La muestra el propio juego, así que también sale en combate."
	L.OPT_PROC_GHOSTLY = "Niebla fantasmal a ambos lados con %s"
	L.OPT_PROC_REMORSELESS = "Una mira roja a tus pies con %s"
	L.OPT_PROC_COLOR = "Color"
	L.OPT_PROC_TEST = "Ver cómo queda"
	L.OPT_PROCS_SIZE = "Tamaño (%)"
	L.OPT_PROCS_X = "Izquierda o derecha"
	L.OPT_PROCS_Y = "Abajo o arriba"
	L.OPT_PROCS_GAP = "Separación entre los dos lados de la niebla"
	L.OPT_PROCS_ALPHA = "Intensidad al salir (%)"
	L.OPT_PROCS_CALM = "Intensidad después, mientras dura (%)"
	L.OPT_PROCS_TIMER = "Los segundos que les quedan"
	L.OPT_PROCS_TIMER_SIZE = "Tamaño del número"
	L.PROCS_HINT = "Ghostly Strike: Emboscada o Garrote sin sigilo durante 7 segundos. Remorseless Attacks: tras matar, un 40 % más de crítico en tu siguiente Golpe siniestro, Puñalada, Emboscada, Mutilar o Ghostly Strike, durante 20 segundos. Venom: tras Shank, tus venenos un 30 % más fuertes durante 6 segundos. Quick Getaway: un 35 % más rápido 3 segundos tras Porrazo. Poised: con la energía llena fuera de combate, tu siguiente habilidad cuesta 10 menos. Cada uno sale solo si tienes su talento. Un estallido al salir cada uno y después una versión más tranquila mientras dura. Los muestra el propio juego, así que también salen en combate; lo que cambies en una pelea se aplica al acabar. También puedes arrastrarlos con Mover avisos."
	L.SEC_PULSE = "Listo otra vez"
	L.OPT_PULSE = "El icono en grande en el centro cada vez que uno de estos cooldowns gordos vuelve a estar listo (solo los que conoces)"
	L.OPT_PULSE_ALPHA = "Intensidad (%)"
	L.OPT_PULSE_COLOR = "Color del destello de detrás"
	L.OPT_PULSE_TEST = "Verlo"
	L.PULSE_HINT = "Aparece de golpe y se desvanece en menos de un segundo. En combate Forever esconde cuánto le falta a un hechizo, pero no si está en reutilización, así que también sale en las peleas. Arrástralo con Mover avisos."
	L.SEC_SWING = "Una barra por arma"
	L.OPT_SWING_ON = "Barras de golpe"
	L.OPT_SWING_MAIN = "Mano derecha"
	L.OPT_SWING_OFF = "Mano izquierda"
	L.OPT_SWING_RANGED = "Arrojadiza o a distancia"
	L.OPT_SWING_BLIZZARD = "Ocultar las barras de golpe de Blizzard"
	L.OPT_SWING_BY_RANGE = "Solo las barras de donde estás: las de cuerpo a cuerpo a melee, la de distancia más lejos"
	L.OPT_SWING_ICON = "El icono del arma a la izquierda"
	L.OPT_SWING_COLOR = "Color: %s"
	L.OPT_SWING_TEST = "Verlas golpear"
	L.SWING_HINT = "Cada barra empieza apagada, se enciende según llega el golpe y da un destello al salir. Sale mientras atacas con esa arma y se va un momento después de parar. Forever le dice al juego cada golpe, también en combate. Arrástralas con Mover avisos."
	L.SEC_DISTANCE = "Cuándo y qué"
	L.OPT_RANGE_ON = "Mostrar a qué distancia está tu objetivo"
	L.OPT_ONLY_COMBAT = "Solo en combate"
	L.OPT_MELEE_LABEL = "«%s» en lugar del número a melee"
	L.OPT_UNIT_LABEL = "Poner yd o m detrás del número"
	L.SEC_LOOK = "Cómo se ve"
	L.OPT_DISPLAY = "Mostrar"
	L.DISPLAY = { number = "Un número (22 yd)", bracket = "Entre dos comprobaciones (20-25 yd)" }
	L.OPT_UNITS = "Unidades"
	L.UNITS = { yards = "Yardas", meters = "Metros" }
	L.OPT_FONT = "Letra"
	L.FONTS = { fredoka = "Fredoka", changa = "Changa", game = "La del juego" }
	L.OPT_STYLE = "Estilo"
	L.STYLE = { text = "Número", icon = "Cuadrado de color", both = "Los dos" }
	L.OPT_POSITION = "Dónde"
	L.POSITION = { plate = "En la placa del objetivo", free = "Donde yo la ponga" }
	L.OPT_PLATE_SIDE = "Lado de la placa"
	L.PLATE_SIDE = { top = "Encima", bottom = "Debajo", left = "Izquierda", right = "Derecha" }
	L.OPT_PLATE_GAP = "Separación de la placa"
	L.PREVIEW_HINT = "Haz clic en una muestra para cambiar su color"
	L.SEC_THREAT = "Agro en grupo"
	L.OPT_THREAT = "Avisarme antes de quitarle el agro al tanque"
	L.OPT_THREAT_PCT = "Desde (% de la amenaza del tanque)"
	L.THREAT_HINT = "Solo siempre tienes tú el agro, así que esto solo sale en grupo."
	L.OPT_SIZE = "Tamaño"
	L.OPT_WIDTH = "Ancho"
	L.OPT_HEIGHT = "Alto"
	L.OPT_BAR_TIME = "Los segundos que quedan"
	L.OPT_BAR_ICON = "El icono a la izquierda"
	L.OPT_COLOR = "Color"
	L.OPT_GLOW_COLOR = "Color del brillo"
	L.OPT_TIMER_SIZE = "Tamaño del número"
	L.TRY = "Probar"
	L.UNLOCK = "Desbloquear para mover"
	L.LOCK = "Bloquear"
	L.OPT_MINIMAP_BUTTON = "Botón del minimapa"

	L.RESPEC_TITLE = "Reinicio de talentos"
	L.RESPEC_CLASS = "Talentos de clase"
	L.RESPEC_LEGACY = "Talentos de legado"
	L.RESPEC_LAST = "El último, hace %s, por %s"
	L.RESPEC_NOW = "Ahora: %s"
	L.RESPEC_NOW_ABOUT = "Ahora: unos %s"
	L.RESPEC_DROPS = "Baja a %s %s (en %s)"
	L.RESPEC_LOWEST = "Ya está en lo más bajo"
	L.RESPEC_ASKED = "El instructor te pidió %s hace %s"
	L.RESPEC_UNKNOWN = "%s aún no sabe cuándo reiniciaste por última vez: lo apunta la próxima vez que pagues uno."
	L.RESPEC_TODAY = "hoy a las %s"
	L.RESPEC_TOMORROW = "mañana a las %s"
	L.RESPEC_ON = "el %s a las %s"
	L.RESPEC_WEEKDAYS = { "domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado" }
	L.RESPEC_MINUTES = "%d min"
	L.RESPEC_HOURS = "%d h"
	L.RESPEC_DAYS = "%d días"

	L.TIP_LEFT = "Clic izquierdo: opciones"
	L.TIP_RIGHT_UNLOCK = "Clic derecho: desbloquear los avisos para moverlos"
	L.TIP_RIGHT_LOCK = "Clic derecho: bloquear los avisos"
	L.TIP_DRAG = "Arrastrar: mover este botón"

	L.HELP = {
		"Comandos de |cfffff468RogueGod|r:",
		"  /picaro  - opciones (o clic en el botón del minimapa)",
		"  /picaro desbloquear | bloquear  - mover los avisos",
		"  /picaro venenos  - lo que el addon ve de tus venenos",
		"  /picaro picadillo  - probar la barra de Hacer picadillo",
		"  /picaro combo  - probar los puntos de combo",
		"  /picaro procs  - probar los efectos de los procs (cada uno necesita su talento)",
		"  /picaro riposte  - probar el icono de Riposte y lo que dice el juego de ella",
		"  /picaro temporizadores  - probar los iconos de tus efectos en el objetivo",
		"  /picaro interrumpir  - probar el aviso de Patada",
		"  /picaro combate  - probar las espadas de enemigo en combate",
		"  /picaro recoleccion  - activar o quitar el aviso de rastreo de recolección",
		"  /picaro marca  - probar la cuenta atrás de Death Mark",
		"  /picaro golpes  - probar las barras de golpe (swinglog: cada golpe en el chat)",
		"  /picaro patada  - probar el aviso de Patada lista",
		"  /picaro rango  - qué dice cada comprobación de distancia de tu objetivo",
		"  /picaro metros | yardas  - la distancia en metros o en yardas",
		"  /picaro talentos  - cuándo baja el precio de reiniciar talentos",
		"  /picaro boton  - mostrar u ocultar el botón del minimapa",
	}
end

ns.L = L
