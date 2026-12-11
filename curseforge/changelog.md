# 1.4.6

- **Fixed**: Alaindia, the reagent vendor in Darnassus, was marked on the map in the Temple of the Moon; she stands by the bank.

# 1.4.5

- **One gathering reminder, not two**: with FarmGod installed and its tracking reminder on, this addon leaves that reminder to FarmGod, so Find Herbs or Find Minerals is never asked for twice. Without FarmGod, or with its reminder off, it shows here as before.

# 1.4.4

- **Cooldown pulses in a fight**: when the game said nothing about the global cooldown, or said it wasn't running, abilities used one after another could still make Kick or the big cooldowns pulse without being used. Now Sinister Strike, which has no cooldown of its own, settles it: while it's cooling down too, it's the global cooldown (or a stun, or a shot), and that time doesn't count. An ability still cooling down while Sinister Strike is ready is on its own cooldown, and pulses when it's back.

# 1.4.3

- **Pulses after shooting**: while you shoot with a repeating ranged attack (Shoot or Throw), every shot makes the game show your abilities cooling down for a moment, and when you stopped, Kick and the big cooldowns could pulse as if they had come back. While you shoot, and for a moment after the last shot, that no longer counts.

# 1.4.2

- **Cooldown pulses**: in a fight, instant abilities one after another keep the global cooldown running, and the game hides whose cooldown it is; spells that weren't cooling down (Vanish, Evasion, Blind...) could then pulse as if they had come back. Now the global cooldown's own state is checked, and its time no longer counts. An ability you used still pulses when its own cooldown is over.
- **Pulses after a silence or a stun**: while you're silenced, stunned or locked out of a school, the game shows every ability cooling down, and when that ended Kick and the big cooldowns could pulse as if they had come back. That time no longer counts. An ability that was already cooling down before still pulses when it's back.
- **Missing buffs row**: no more Lua error ("Auras cannot be accessed when secret while tainted") in a fight. When the game hides buffs, the addon checks before reading them, and it skips party members who are in combat.

# 1.4.1

- **Poison reminders** no longer show on weapons that already have their poison: the game hands the weapon's enchants over in a list the addon read the wrong way, so every weapon looked unpoisoned. Imbues that run out count too; permanent enchants don't. Until the game has said, there's no reminder rather than a wrong one. `/roguegod poisons` also shows what the game hands over.

# 1.4.0

- **Missing buffs row** in dungeons and raids: a small row with the buffs your group can give you and you don't have (Arcane Intellect with a mage in the group, Fortitude with a priest, Mark of the Wild with a druid, a blessing per paladin). Click one to ask for it in the group chat ("Missing Arcane Intellect"); the paladin's lets you pick the blessing to ask for, and remembers it. Your own class's buffs are left out, and nothing in combat. Drag it with Move displays; an option turns it off, another shows it outside dungeons too.

# 1.3.0

- **Reagent vendors on the world map**: the vendors who sell the reagents of the spells you know (Flash Powder), only your faction's, each pin with the reagent's icon. Hover one for what it has of yours and how many you carry; click it for a waypoint (TomTom's if you have it). None with Reagent Economy. An option in the reagents section turns it off. Data from QuestieDB. If you update with the game open, restart it: the addon brings a new Libs folder.

# 1.2.0

- **Enemy in combat**: small crossed swords at the top right of your target's nameplate while it's in combat. Out of combat, Vanish and Stealth can still take you to a Sap. By default only for enemy players, for PvP; an option shows them for every enemy, and you can move them. An idea from kandar, of the guild. `/roguegod combat` shows them.

# 1.1.0

- **Repair at a merchant** (an option, off by default): talking to a merchant who repairs fixes everything you wear and carry with your money, and says in the chat what it cost; without enough money it says so. Only this class's addon does it, so with every ...God addon on you pay once.
- **Buy your reagents at a merchant** (an option, off by default): a merchant who sells one you spend tops you up to a handful (10 runes, 20 powders, candles or feathers, 5 seeds...), only for the spells you know and not with Reagent Economy; it buys only what your money pays for and says in the chat what it bought and spent. Works with the low reagent reminder off too.
- **Cooldown pulses**: casting several spells in a row (your buffs from the reminders, say) no longer makes spells that weren't cooling down pulse as if they had come back: a global cooldown's time no longer counts.

# 1.0.2

- Kick's warning no longer shows for casts it can't cut (an Undead Ravager's Throw Bone, for one). In a fight the game keeps whether a cast can be cut from addons, so the game itself now shows or hides the icon. It's also smaller by default (30).

# 1.0.1

- With a character of another class, RogueGod shows nothing on screen but its minimap button. Moving the displays showed the boxes to drag, and the Slice and Dice and Death Mark samples could show, for any class.
- Nor does it say anything in the chat on its own with another class: at a vendor (reagents, repairs) or a talent reset each addon of the family repeated the line. Moving the displays says it's only for a rogue. What you ask with `/roguegod` still answers.

# 1.0.0

- First release, the rogue's addon of the HunterGod and MageGod family. English and Spanish.
- **Poisons**: a reminder for each weapon without poison or running out, one click out of combat to put it on, and a reminder when your poisons run low.
- **Slice and Dice**: a bar drawn by the game itself, so it works in combat, and a red warning when it drops in a fight.
- **Combo points**: five big squares near your character, glowing at five.
- **Procs**, only for the talents you have: Ghostly Strike, Remorseless Attacks, Venom, Quick Getaway and Poised, each with its own small effect. **Riposte**'s icon after you parry.
- **Your effects on your target** beside its nameplate with the seconds left (Rupture, Garrote, Expose Armor, Kidney Shot, Deadly Poison's stacks and more), **Kick now** while your target casts, and the **Death Mark** countdown.
- **Big cooldowns back**: Vanish, Evasion, Sprint, Blind, Cold Blood, Adrenaline Rush, Blade Flurry, Preparation, Premeditation and Kick pop up big in the middle.
- **Swing timers** for both hands and your thrown weapon, a **shield bar** for protection potions and Power Word: Shield, the **range** to your target and an **aggro** warning in groups.
- Reminders for **reagents** (Flash Powder, Blinding Powder), **gathering tracking**, **worn gear** and **full bags**, and when the **talent reset price** drops at your trainer.
