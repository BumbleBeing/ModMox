"""The thirty Dilemmas that build.py lays out in docs/dilemma_ideas.pdf.

One still only an idea is written out here with dilemma(). One that has since been authored in
content/dilemmas/ is only named here, with in_game(): build.py reads it from its file in Content,
so its page always says what the game says. When an idea is added with /add-dilemma, put
in_game() in its place, with the title and picture the idea had.

Speech is written between « and »: the page shows it in double quotes, and the /add-dilemma line
types it in single quotes, as the skill asks."""


def out(told, button, brings=(), pic=None, odds=None):
    return dict(odds=odds, told=told, button=button, brings=list(brings), pic=pic)


def fall(odds, told, button, brings=(), pic=None):
    return out(told, button, brings, pic, odds)


def choice(text, *outs):
    return dict(text=text, outs=list(outs))


def dilemma(title, picture, words, *choices, tiers=None, rare=False, stand_ins=None, near=None):
    """An idea. stand_ins: each stand-in its words hold, with its Tier 1 gold. near: the title of a
    Dilemma in the game with much the same premise, and what they share."""
    return dict(title=title, picture=picture, words=words, choices=list(choices), tiers=tiers, rare=rare,
        stand_ins=stand_ins or {}, near=near)


def in_game(file, title, picture):
    """One authored in content/dilemmas/<file>.tres, with the title and picture its idea had."""
    return dict(file=file, idea_title=title, idea_picture=picture)


LESS_LIFE = "5 less life next encounter"
MORE_LIFE = "5 more life next encounter"
FEWER = "one fewer card in my opening hand next encounter"
MULLIGAN = "an extra free mulligan next encounter"

DILEMMAS = [
    in_game("the_toll_bridge", "The Toll Bridge", "Uthden Troll"),
    in_game("the_wishing_well", "The Wishing Well", "Witching Well"),
    in_game("the_deserter", "The Deserter", "Dauntless Veteran"),
    dilemma(
        "The Reliquary", "Dusk Rose Reliquary",
        "In a roadside shrine, behind gilded glass, a black heart rests on red velvet. It beats about once a minute. The plaque asks for an offering. It does not say of what.",
        choice("Offer blood",
            out("It hurts less than it should. When your sight clears, the heart is beating in time with your own, and something heavy and patient is lying in your open hand.", "Bind the wound", ["lose a Heart", "gain Titanic"])),
        choice("Offer gold",
            out("The coins are gone from the sill before you have turned around. You feel no different, until you notice that you are not tired.", "Continue", ["lose 40 gold", MORE_LIFE])),
        choice("Offer nothing",
            out("The heart beats once as you leave. It may be a coincidence.", "Continue")),
        tiers="2-5",
    ),
    dilemma(
        "Honest Opinions Wanted", "Poisoner's Apprentice",
        "A hooded figure beckons you to a stall of bubbling bottles. «Free samples,» it says. «I need honest opinions. The last three tasters were not forthcoming.»",
        choice("Drink a sample",
            fall("40%", "It tastes of pears and thunder. You feel magnificent. The figure writes this down.", "Stride on", [MORE_LIFE]),
            fall("35%", "It tastes of feet. Your stomach lodges a complaint, and means to pursue it. The figure writes this down.", "Stagger on", [LESS_LIFE]),
            fall("25%", "It tastes of nothing at all. Then your heart starts beating the way it used to, years ago. The figure underlines something twice.", "Continue", ["gain a Heart"])),
        choice("Buy a bottle to go",
            out("You leave coins on the counter and choose the bottle that is bubbling least.", "Continue", ["lose 15 gold", "gain Big Gulp"])),
        choice("Decline politely",
            out("«Nobody wants to advance the craft,» says the figure, and corks the bottle.", "Continue")),
    ),
    dilemma(
        "While the Dragon Is Busy", "Rapacious Dragon",
        "A dragon sprawls on its hoard at the mouth of the pass, busy roasting something on the far side. Its back is to you. Coins have slid all the way down to the road.",
        choice("Take a handful",
            fall("75%", "Coins, quietly, into your pockets. The great head does not turn.", "Creep away", ["gain 50 gold"]),
            fall("25%", "One coin rings against another. The great head turns. You outrun most of the fire.", "Run", ["lose a Heart"])),
        choice("Take all you can carry",
            fall("40%", "You stagger out of the pass clinking at every step, and somehow it never looks around.", "Clink away", ["gain 150 gold"]),
            fall("60%", "You are an arm's length from the best of it when the dragon stops to breathe in. You outrun most of the fire.", "Run", ["lose a Heart"])),
        choice("Slip past",
            out("You take nothing but the long way around its tail.", "Continue")),
        tiers="2-5",
    ),
    dilemma(
        "The Player King", "Wary Thespian",
        "An actor has claimed the crossroads as his stage. One hand goes to his brow as you come near. «A tithe for your king,» he declaims, and thrusts out a hat. «We remember our friends. We remember everyone else, too.»",
        choice("Toss him a coin",
            out("He catches it without looking, bows to an audience that is not there, and blesses you at some length.", "Bow and go", ["lose 10 gold", MULLIGAN])),
        choice("Give like a loyal subject",
            out("He stares into the hat for a long moment. Then he lays a hand on your head, and for the length of a breath there is nothing false in it.", "Rise", ["lose 60 gold", "gain a Heart"])),
        choice("Laugh and walk on",
            out("«Noted,» says the king. By nightfall, something in your pack has gone sour.", "Continue", ["Feeble on a random card"])),
    ),
    dilemma(
        "The Ferryman", "Nephalia Smuggler",
        "The ferryman holds his boat against the bank with one boot and holds out an open hand. He does not want gold. «A memory,» he says. «One you can spare.»",
        choice("Pay with a memory",
            out("He takes it between two fingers, like a coin. The crossing is so smooth that you sleep, and wake on the far bank rested.", "Step ashore", ["lose a card of my choice", MORE_LIFE, MULLIGAN])),
        choice("Swim",
            out("The river is colder than it looked and wider than it looked. You crawl out the far side with everything you own, soaked through.", "Wring out your cloak", [LESS_LIFE])),
        near=("The Toll Bridge", "a river to cross, at a price or the hard way"),
    ),
    dilemma(
        "The Prodigy", "Gearsmith Prodigy",
        "A girl of about fourteen stands in the door of a workshop far too grand for her, arms folded. «Master is away,» she says. «I can do the work. Half price. I have almost never ruined anything.»",
        choice("Let her try",
            fall("60%", "Sparks, swearing, a smell of hot brass. What she hands back is better than what you gave her. She looks more surprised than you are.", "Pay her", ["lose 20 gold", "Built on a random card"]),
            fall("40%", "Sparks, swearing, a smell of hot brass, and then a sound like a bell being dropped. «It still mostly works,» she says.", "Pay her anyway", ["lose 20 gold", "Feeble on a random card"])),
        choice("Borrow her tools",
            out("You know just enough to be dangerous. The work is sound. Your hands will take a few days to forgive you.", "Continue", ["Strong on a random card", LESS_LIFE])),
        choice("Wish her luck",
            out("«Suit yourself,» she says, and goes back to holding the tongs the wrong way around.", "Continue")),
    ),
    in_game("lantern_light_looters", "Lantern Light", "Crumbling Necropolis"),
    in_game("the_follower", "The Follower", "Charmed Stray"),
    dilemma(
        "The Dead Knight", "Murderous Rider",
        "A knight sits his horse in the middle of the marsh road, perfectly still. There are arrows in him, and they have been there a long time. On one gauntlet, a signet ring catches the light.",
        choice("Take the ring",
            out("The fingers open for you, one at a time. The ring is heavy and cold, and it will sell. Something else came away with it, though, and it has to settle somewhere.", "Continue", ["gain 70 gold", "Feeble on a card of my choice"])),
        choice("Lay him to rest",
            out("It takes until dark. When the last stone is on the cairn, a hand rests on your shoulder for a moment, lightly, like thanks.", "Continue", ["Protective on a random card", LESS_LIFE])),
        choice("Go around",
            out("The horse's head turns to follow you. The knight's does not.", "Continue")),
        near=("Lantern-Light Looters", "taking from the dead, or laying them back to rest"),
    ),
    dilemma(
        "Sold as Seen", "Sly Requisitioner",
        "A crowd has gathered under a balcony. The auctioneer, brass servants scuttling at her heels, holds up a locked iron box and shakes it. Something inside shifts. «Contents unknown! Sold as seen! Who will start me off?»",
        choice("Bid low",
            fall("50%", "Nobody else wants a box that shifts. The hammer comes down, the lock comes off, and you have done well.", "Collect your box", ["lose 30 gold", "gain a random Item"]),
            fall("50%", "A man in furs outbids you without looking up from his book. You never do find out what was in it.", "Leave")),
        choice("Bid until it is yours",
            out("It takes more than you meant to spend. The man in furs gives you a small nod, as one fool to another.", "Collect your box", ["lose 80 gold", "gain a random Item"])),
        choice("Keep your hands down",
            out("The box goes to a man in furs. He does not open it where anyone can see.", "Leave")),
    ),
    dilemma(
        "A Hole in the Road", "Portable Hole",
        "There is a hole in the road. Not a pit: a hole, perfectly round and perfectly black, with a neatly stitched hem. Something inside it is humming.",
        choice("Reach in",
            fall("40%", "Your hand closes on something flat and familiar that you have never seen before.", "Take it", ["gain a random card"]),
            fall("30%", "Coins. A great many, loose, as if the hole had been saving up.", "Take them", ["gain 50 gold"]),
            fall("30%", "Something inside shakes your hand, firmly, and keeps what you were holding in the other one.", "Count your fingers", ["lose a random card"])),
        choice("Drop something in",
            out("It falls for a long time. Then, with a polite cough, the hole hands back something else.", "Take it", ["lose a card of my choice", "gain a random card"])),
        choice("Roll it up and take it",
            out("It folds like cloth and weighs nothing. The humming stops, a little sulkily.", "Continue", ["gain Portable Hole"])),
    ),
    dilemma(
        "The Lesson", "Celebrity Fencer",
        "A fencer in a white fur collar is taking on all comers in the square, to steady applause. She tosses you a practice blade without looking. «You stand like someone who has never been hit properly,» she says. «Shall we fix that?»",
        choice("Take the lesson",
            out("She hits you properly eleven times. The twelfth time you see it coming, and she smiles at last. «There. Keep that.»", "Limp on", ["gain Finessing", LESS_LIFE, FEWER])),
        choice("Pay to watch",
            out("You sit on the fountain's edge while she takes the challengers apart one by one. By the end you could almost do it yourself. For a day or so, perhaps you can.", "Continue", ["lose 30 gold", "an emblem with «Creatures you control have first strike.» next encounter"])),
        choice("Toss the blade back",
            out("«Pity,» she says, already turning to the next in line.", "Continue")),
    ),
    dilemma(
        "Road Levy", "Thraben Inspector",
        "«Road levy,» says the inspector, not looking up from her papers. «{levy} gold, or goods of equal worth. I am told some travelers prefer to run. We do not recommend it.» Six guards lean on six spears.",
        choice("Pay in coin",
            out("She writes you a receipt in a beautiful hand. It is good for nothing, anywhere.", "Continue", ["lose 40 gold"])),
        choice("Offer her a drink instead",
            out("She uncorks it, sniffs, and makes a note. «Goods of equal worth,» she agrees, and it disappears into her coat.", "Continue", ["lose Big Gulp"])),
        choice("Run",
            out("The first spear misses. The second takes a strap off your pack, and you do not go back for what falls out.", "Keep running", ["lose a random card"])),
        stand_ins={"levy": 40},
        near=("The Toll Bridge", "a toll of gold asked on the road, with ways to dodge it"),
    ),
    dilemma(
        "The Empty Cushion", "Mystic Monastery",
        "High in the monastery, monks sit in rows, each facing a blank wall. One cushion at the end of the last row is empty. Nobody looks at you. Nobody tells you to go.",
        choice("Sit, and let something go",
            out("Somewhere in the long afternoon you put a thing down and do not pick it up again. You had carried it so long that you had stopped feeling the weight.", "Rise", ["lose a card of my choice", "gain a Heart"])),
        choice("Sit, and hold on",
            out("You count your breaths until you lose count, and begin again. When the bell rings, you know exactly what you have and where it is.", "Rise", [MULLIGAN])),
    ),
    in_game("an_unwelcome_guest", "An Uninvited Guest", "Irreverent Gremlin"),
    dilemma(
        "The Collector", "Riddlesmith",
        "A collector in a helmet of stacked lenses falls into step beside you. «I could not help noticing what you carry,» he says. «{offer} gold for any one piece. Or, if you are the sentimental kind, I have duplicates to trade.»",
        choice("Sell him a card",
            out("He turns it under one lens, then another, sighs happily, and pays without haggling. You wonder what he knows that you do not.", "Continue", ["lose a card of my choice", "gain 55 gold"])),
        choice("Trade with him",
            out("He fans out a case of duplicates, face down, and lets you draw one. «That one has had an interesting life,» he says.", "Continue", ["lose a card of my choice", "gain a random card"])),
        choice("Nothing is for sale",
            out("«It always is, eventually,» he says, and hands you his calling card.", "Continue")),
        stand_ins={"offer": 55},
    ),
    dilemma(
        "Standard Terms", "Blood Scrivener",
        "A pale scribe stands by the road, writing on a scroll that reaches the ground and keeps going. «Standard terms,» he says, without looking up. «Gold now. A trifle later. Sign anywhere. You will not miss it.»",
        choice("Sign",
            out("The gold is real. You count it twice. Somewhere in your pack, something you own has quietly become his.", "Continue", ["gain 90 gold", "Feeble on a random card"])),
        choice("Read the fine print",
            fall("45%", "Clause ninety-one contradicts clause twelve. You point this out. The scribe goes paler still, pays you to say no more about it, and rolls up his scroll.", "Take the gold", ["gain 90 gold"]),
            fall("55%", "By clause forty you have agreed to several things simply by reading them. The scribe thanks you for your attention.", "Stop reading", ["Feeble on a random card"])),
        choice("Tear it up",
            out("It takes a while. He lets you finish. «We keep copies,» he says.", "Continue")),
    ),
    in_game("a_fateful_dance", "One Dance", "Faerie Guidemother"),
    dilemma(
        "The Poppy Field", "Food Coma",
        "The road runs through poppies taller than your head. In the nearest flower, a bee the size of a dog is asleep, dusted gold. The air is warm and thick and very sweet. Your eyelids are heavy.",
        choice("Lie down for a moment",
            out("A moment turns out to be most of a day. You have never slept so well, or woken so slowly.", "Yawn, and walk on", ["10 more life next encounter", FEWER])),
        choice("Scrape honey from the bee",
            fall("65%", "It grumbles in its sleep and rolls over. You fill a jar with something that glows faintly through the glass, and sell what will not fit.", "Tiptoe away", ["gain Big Gulp", "gain 30 gold"]),
            fall("35%", "It was not as asleep as it looked. Neither were the other two.", "Run", ["lose a Heart"])),
        choice("Hold your breath and run",
            out("You come out the far side gasping, wide awake, and oddly sad.", "Continue")),
    ),
    dilemma(
        "Fresh Secrets", "Most Decrepit Old Bird",
        "The oldest bird you have ever seen spreads its ragged wings on a rock above the road. «Secrets,» it croaks. «Fresh secrets. Nobody wants them. Everybody needs them.»",
        choice("Listen",
            out("It tells you something true about what is waiting up the road. You will be ready for it. You will also be awake all night.", "Thank the bird", [MULLIGAN, LESS_LIFE])),
        choice("Trade a secret of your own",
            out("You whisper. The bird goes very still, then laughs for a long time. What it tells you in return is worth more than what you gave it. You think. You hope.", "Continue", ["lose a card of my choice", "an emblem with «At the beginning of your upkeep, scry 1.» next encounter"])),
        choice("Wave it off",
            out("It flaps away, slowly, croaking something about you to nobody in particular.", "Continue")),
    ),
    dilemma(
        "The Owlbear's Paw", "Owlbear",
        "An owlbear lies across the trail with one forepaw held off the ground. There is a broken arrow in it. It watches you come with small, furious eyes, and does not get up.",
        choice("Pull the arrow",
            fall("65%", "It screams, and then it does not eat you. When you walk on, something very large is walking behind you, and it has decided that you belong to it.", "Lead on", ["gain Owlbear"]),
            fall("35%", "It screams, and then it thanks you the only way it knows how. You get away with most of yourself.", "Run", [LESS_LIFE, FEWER])),
        choice("Finish it and take the pelt",
            out("It is quick. The pelt is heavy, and it sells, and you do not feel much like counting the money.", "Continue", ["gain 40 gold"])),
        choice("Back away slowly",
            out("The furious eyes follow you all the way to the bend.", "Continue")),
        near=("The Follower", "an animal that takes to the Hero and joins them as a card"),
    ),
    dilemma(
        "The Storm on the Ridge", "Lightning Bolt",
        "The storm catches you on the bare ridge, with nowhere to hide. Lightning walks toward you across the hills, one stride at a time.",
        choice("Run for the trees",
            fall("50%", "You reach the tree line with your hair standing on end and nothing worse.", "Catch your breath"),
            fall("30%", "The bolt lands close enough to taste. When you can see again, something in your pack is humming, and it is warm to the touch.", "Catch your breath", ["Violent on a random card"]),
            fall("20%", "The bolt finds you. It is very quick. The rest of the day is not.", "Get up", [LESS_LIFE])),
    ),
    in_game("the_howling_mine", "The Howling Mine", "Howling Mine"),
    dilemma(
        "Making It Interesting", "Edgewall Innkeeper",
        "The innkeeper slides a coin across the bar and keeps one finger on it. «Word is you have a fight coming,» he says. «I run a little book. Nobody will bet against you unless I make it interesting. So. What will you give up?»",
        choice("Start a card short",
            out("He writes it in his book: one card light. The coins are warm from his pocket.", "Take the coins", ["gain 40 gold", FEWER])),
        choice("Start a card short, and hungry",
            out("He looks up from his book for the first time. «I will be betting against you myself,» he says, and pays very well.", "Take the purse", ["gain 110 gold", LESS_LIFE, FEWER])),
        choice("Keep your odds",
            out("«Then nobody makes any money,» he says, and takes the coin back.", "Leave")),
    ),
    dilemma(
        "The Dryad's Seed", "Leafcrown Dryad",
        "A dryad leans down out of the boughs and holds out a seed the size of a fist. «It will grow in anything,» she says. «It does not ask what it grows in.»",
        choice("Plant it in your pack",
            out("By morning it has taken root in something you carry. It did not ask which.", "Continue", ["Overgrown on a random card"])),
        choice("Ask for one you can plant yourself",
            out("She sighs, as at a child who wants the crust cut off, and gives you a smaller one.", "Continue", ["gain Bulky"])),
        choice("Decline",
            out("«It would have been lovely,» she says, and the leaves close over her.", "Continue")),
    ),
    in_game("one_wish", "One Wish", "Zahid, Djinn of the Lamp"),
    dilemma(
        "The Lion's Tomb", "Pride Sovereign",
        "A lion the color of old gold stands on the steps of a tomb, and roars as you come near. It is not stone. Behind it, through the open door, armor gleams on a slab.",
        choice("Walk past it and take the armor",
            out("The lion lets you in. The armor fits as if it had been waiting. On your way out, the lion looks at you once, and something of yours is marked.", "Continue", ["gain Lionsguard Cuirass", "Feeble on a card of my choice"])),
        choice("Lay an offering on the steps",
            out("The lion sniffs the gold, then you. It lies down across the door and lets you sit a while in the sun beside it. You have not felt so safe in years.", "Rise", ["lose 50 gold", "gain a Heart", MORE_LIFE])),
        choice("Back away",
            out("It watches you go, and goes on watching the road long after.", "Continue")),
        rare=True,
    ),
]
