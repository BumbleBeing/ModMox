"""The guide's phrase book: every entry is checked by the card tool before the guide is built."""

HEADERS = {
    "creature": "name: Example\nmana_cost: {1}{R}\ntypes: Creature — Goblin\npower: 2\ntoughness: 2\nrarity: common\n",
    "xcreature": "name: Example\nmana_cost: {X}{R}\ntypes: Creature — Goblin\npower: 2\ntoughness: 2\nrarity: common\n",
    "instant": "name: Example\nmana_cost: {1}{R}\ntypes: Instant\nrarity: common\n",
    "xinstant": "name: Example\nmana_cost: {X}{R}\ntypes: Instant\nrarity: common\n",
    "sorcery": "name: Example\nmana_cost: {1}{R}\ntypes: Sorcery\nrarity: common\n",
    "enchantment": "name: Example\nmana_cost: {1}{R}\ntypes: Enchantment\nrarity: common\n",
    "artifact": "name: Example\nmana_cost: {2}\ntypes: Artifact\nrarity: common\n",
    "land": "name: Example\ntypes: Land\nrarity: common\n",
    "aura": "name: Example\nmana_cost: {1}{W}\ntypes: Enchantment — Aura\nrarity: common\n",
    "equipment": "name: Example\nmana_cost: {2}\ntypes: Artifact — Equipment\nrarity: common\n",
}

ANY_TARGET = """  target:
    filter: AnyOf
      filter: IsPlayer
        whose: any
      filter: HasCardType
        card_type: creature
    among: players_and_permanents
"""

# (group, phrase, header, text of the ability blocks, optional note)
ENTRIES = [
    # ---- Targets ------------------------------------------------------------------------
    ("Targets", "any target", "instant", "ability: Spell\n" + ANY_TARGET + """  effect: DealDamage
    amount: 2
    recipients: Target
""", "A player or a creature: there are no planeswalkers here."),
    ("Targets", "target creature you control", "instant", """ability: Spell
  target:
    filter: AllOf
      filter: HasCardType
        card_type: creature
      filter: ControlledBy
        whose: you
    among: players_and_permanents
  effect: PutCounters
    kind: plus_one_plus_one
    amount: 1
    recipients: Target
""", ""),
    ("Targets", "target creature an opponent controls", "instant", """ability: Spell
  target:
    filter: AllOf
      filter: HasCardType
        card_type: creature
      filter: ControlledBy
        whose: opponent
    among: players_and_permanents
  effect: Tap
    selection: Target
""", ""),
    ("Targets", "target opponent", "sorcery", """ability: Spell
  target:
    filter: IsPlayer
      whose: opponent
    among: players_and_permanents
  effect: Discard
    amount: 2
    players: Target
""", ""),
    ("Targets", "target artifact or enchantment", "instant", """ability: Spell
  target:
    filter: AnyOf
      filter: HasCardType
        card_type: artifact
      filter: HasCardType
        card_type: enchantment
    among: players_and_permanents
  effect: Destroy
    selection: Target
""", ""),
    ("Targets", "up to two target creatures", "instant", """ability: Spell
  target:
    filter: HasCardType
      card_type: creature
    among: players_and_permanents
    most: 2
    up_to: yes
  effect: Tap
    selection: Target
""", "One requirement, so one Target finds both."),
    ("Targets", "target creature card from your graveyard", "sorcery", """ability: Spell
  target:
    filter: AllOf
      filter: HasCardType
        card_type: creature
      filter: OwnedBy
        whose: you
    among: graveyard_cards
  effect: ReturnToHand
    selection: Target
""", "A card in a graveyard is owned, never controlled."),
    ("Targets", "target spell", "instant", """ability: Spell
  target:
    among: spells
  effect: Counter
    selection: Target
""", "No filter: any spell will do."),
    ("Targets", "two different targets", "instant", """ability: Spell
  target:
    filter: HasCardType
      card_type: creature
    among: players_and_permanents
  target:
    filter: IsPlayer
      whose: any
    among: players_and_permanents
  effect: DealDamage
    amount: 2
    recipients: Target
  effect: GainLife
    amount: 2
    players: Target
      target_index: 1
""", "Targets are numbered from 0 in the order written."),
    # ---- Who and what, without a target ---------------------------------------------------
    ("Who and what, with no target", "each creature", "sorcery", """ability: Spell
  effect: Destroy
    selection: Each
      filter: HasCardType
        card_type: creature
""", ""),
    ("Who and what, with no target", "each opponent", "sorcery", """ability: Spell
  effect: LoseLife
    amount: 2
    players: EachOpponent
""", ""),
    ("Who and what, with no target", "you", "instant", """ability: Spell
  effect: GainLife
    amount: 3
    players: You
  effect: DrawCards
    amount: 1
    players: You
""", ""),
    ("Who and what, with no target", "creatures you control (until end of turn)", "instant", """ability: Spell
  effect: CreateContinuous
    continuous: ModifyPowerToughness
      power: 2
      toughness: 0
      affected: Each
        filter: AllOf
          filter: HasCardType
            card_type: creature
          filter: ControlledBy
            whose: you
    duration: until_end_of_turn
""", "Fixed as it resolves: a creature that arrives later gets nothing."),
    ("Who and what, with no target", "its controller", "creature", """ability: Triggered
  trigger: ZoneChange
    origin: any
    destination: battlefield
    filter: HasCardType
      card_type: land
    whose: any
  effect: DealDamage
    amount: 2
    recipients: ControllerOf
      selection: TriggeringObject
""", ""),
    # ---- Triggers -----------------------------------------------------------------------
    ("Triggers", "When this creature enters", "creature", """ability: Triggered
  trigger: ZoneChange
    origin: any
    destination: battlefield
    filter: IsSource
    whose: any
  effect: GainLife
    amount: 2
    players: You
""", ""),
    ("Triggers", "When this creature dies", "creature", """ability: Triggered
  trigger: ZoneChange
    origin: battlefield
    destination: graveyard
    filter: IsSource
    whose: any
  effect: DrawCards
    amount: 1
    players: You
""", ""),
    ("Triggers", "Whenever another creature you control enters", "creature", """ability: Triggered
  trigger: ZoneChange
    origin: any
    destination: battlefield
    filter: AllOf
      filter: HasCardType
        card_type: creature
      filter: Not
        filter: IsSource
    whose: you
  effect: PutCounters
    kind: plus_one_plus_one
    amount: 1
    recipients: Source
""", ""),
    ("Triggers", "Whenever a creature an opponent controls dies", "enchantment", """ability: Triggered
  trigger: ZoneChange
    origin: battlefield
    destination: graveyard
    filter: HasCardType
      card_type: creature
    whose: opponent
  effect: GainLife
    amount: 1
    players: You
""", ""),
    ("Triggers", "At the beginning of your upkeep", "enchantment", """ability: Triggered
  trigger: StepBegan
    step: upkeep
    whose: you
  effect: Scry
    amount: 1
""", ""),
    ("Triggers", "At the beginning of each end step", "enchantment", """ability: Triggered
  trigger: StepBegan
    step: end
    whose: any
  effect: DealDamage
    amount: 1
    recipients: TriggeringPlayer
""", "That player is the one whose step began."),
    ("Triggers", "Whenever you cast a noncreature spell", "creature", """ability: Triggered
  trigger: SpellCast
    filter: Not
      filter: HasCardType
        card_type: creature
    whose: you
    during_whose_turn: any
  effect: CreateContinuous
    continuous: ModifyPowerToughness
      power: 1
      toughness: 1
      affected: Source
    duration: until_end_of_turn
""", ""),
    ("Triggers", "Whenever this creature attacks", "creature", """ability: Triggered
  trigger: AttackersDeclared
    filter: IsSource
    whose: you
  effect: LoseLife
    amount: 1
    players: EachOpponent
""", ""),
    ("Triggers", "Whenever this creature deals combat damage to a player", "creature", """ability: Triggered
  trigger: DealsCombatDamage
    filter: IsSource
  effect: DrawCards
    amount: 1
    players: You
""", ""),
    ("Triggers", "Whenever you gain life", "creature", """ability: Triggered
  trigger: LifeGained
    whose: you
  effect: PutCounters
    kind: plus_one_plus_one
    amount: 1
    recipients: Source
""", ""),
    # ---- Costs --------------------------------------------------------------------------
    ("Costs and activated abilities", "{T}: Add {G}.", "creature", """ability: Activated
  cost: Tap
  effect: AddMana
    mana_type: green
    amount: 1
""", ""),
    ("Costs and activated abilities", "{T}: Add one mana of any color.", "artifact", """ability: Activated
  cost: Tap
  effect: AddMana
    mana_type: colorless
    amount: 1
    any_color: yes
""", "mana_type is a choice, so it is written even though any_color overrides it."),
    ("Costs and activated abilities", "{T}: Add {U} or {R}.", "land", """ability: Activated
  cost: Tap
  effect: AddMana
    mana_type: colorless
    amount: 1
    color_choices: blue, red
""", ""),
    ("Costs and activated abilities", "{2}, {T}, Sacrifice this artifact: …", "artifact", """ability: Activated
  mana_cost: {2}
  cost: Tap
  cost: SacrificeThis
  effect: DrawCards
    amount: 1
    players: You
""", ""),
    ("Costs and activated abilities", "Sacrifice a creature: …", "enchantment", """ability: Activated
  cost: SacrificePermanents
    filter: HasCardType
      card_type: creature
  effect: Scry
    amount: 1
""", "\"You control\" is part of the cost: leave it out of the filter."),
    ("Costs and activated abilities", "Pay 2 life: …", "enchantment", """ability: Activated
  cost: PayLife
    amount: 2
  effect: DrawCards
    amount: 1
    players: You
""", ""),
    ("Costs and activated abilities", "{1}, Discard a card: …", "creature", """ability: Activated
  mana_cost: {1}
  cost: DiscardCards
  effect: DrawCards
    amount: 1
    players: You
""", ""),
    ("Costs and activated abilities", "Activate only as a sorcery and only once each turn.", "creature", """ability: Activated
  mana_cost: {R}
  effect: CreateContinuous
    continuous: ModifyPowerToughness
      power: 1
      toughness: 0
      affected: Source
    duration: until_end_of_turn
  once_each_turn: yes
  sorcery_speed: yes
""", ""),
    # ---- Effects ------------------------------------------------------------------------
    ("Effects", "Target creature gets +3/+3 until end of turn.", "instant", """ability: Spell
  target:
    filter: HasCardType
      card_type: creature
    among: players_and_permanents
  effect: CreateContinuous
    continuous: ModifyPowerToughness
      power: 3
      toughness: 3
      affected: Target
    duration: until_end_of_turn
""", ""),
    ("Effects", "Target creature gains flying until end of turn.", "instant", """ability: Spell
  target:
    filter: HasCardType
      card_type: creature
    among: players_and_permanents
  effect: CreateContinuous
    continuous: GainAbilities
      ability: Flying
      affected: Target
    duration: until_end_of_turn
""", ""),
    ("Effects", "Create two 1/1 red Goblin creature tokens.", "sorcery", """ability: Spell
  effect: CreateToken
    token: res://content/tokens/goblin_1_1_red.card
    amount: 2
""", "amount is left out for one token."),
    ("Effects", "Return target creature to its owner's hand.", "instant", """ability: Spell
  target:
    filter: HasCardType
      card_type: creature
    among: players_and_permanents
  effect: ReturnToHand
    selection: Target
""", ""),
    ("Effects", "You may draw a card.", "creature", """ability: Triggered
  trigger: ZoneChange
    origin: any
    destination: battlefield
    filter: IsSource
    whose: any
  effect: May
    effect: DrawCards
      amount: 1
      players: You
""", ""),
    ("Effects", "You may pay {1}. If you do, …", "creature", """ability: Triggered
  trigger: AttackersDeclared
    filter: IsSource
    whose: you
  effect: MayPay
    mana_cost: {1}
    effect: CreateToken
      token: res://content/tokens/treasure.card
""", ""),
    ("Effects", "If you control an artifact, …", "instant", """ability: Spell
  effect: DrawCards
    amount: 1
    players: You
  effect: If
    condition: ValueAtLeast
      value: Count
        selection: Each
          filter: AllOf
            filter: HasCardType
              card_type: artifact
            filter: ControlledBy
              whose: you
      amount: 1
    effect: GainLife
      amount: 3
      players: You
""", ""),
    ("Effects", "Search your library for a basic land card …", "sorcery", """ability: Spell
  effect: SearchLibrary
    filter: AllOf
      filter: HasSupertype
        supertype: basic
      filter: HasCardType
        card_type: land
    amount: 1
    destination: hand
    instead_destination: battlefield
""", "instead_destination is a choice, so it is written though nothing here uses it."),
    ("Effects", "damage equal to the number of creatures you control", "instant", "ability: Spell\n" + ANY_TARGET + """  effect: DealDamage
    amount: Count
      selection: Each
        filter: AllOf
          filter: HasCardType
            card_type: creature
          filter: ControlledBy
            whose: you
    recipients: Target
""", ""),
    ("Effects", "Choose one —", "instant", """ability: Spell
  mode:
    target:
      filter: HasCardType
        card_type: artifact
      among: players_and_permanents
    effect: Destroy
      selection: Target
  mode:
    effect: DrawCards
      amount: 2
      players: You
""", "Each mode has its own targets, numbered from 0."),
    # ---- Static abilities and keywords ----------------------------------------------------
    ("Static abilities and keywords", "Flying, first strike", "creature", """ability: Flying

ability: FirstStrike
""", "One ability to a block, each with a blank line before it."),
    ("Static abilities and keywords", "Creatures you control get +1/+1.", "enchantment", """ability: ContinuousStatic
  effect: ModifyPowerToughness
    power: 1
    toughness: 1
    affected: Each
      filter: AllOf
        filter: HasCardType
          card_type: creature
        filter: ControlledBy
          whose: you
""", "Matched again all the time, unlike an \"until end of turn\" effect."),
    ("Static abilities and keywords", "Other creatures you control have haste.", "creature", """ability: ContinuousStatic
  effect: GainAbilities
    ability: Haste
    affected: Each
      filter: AllOf
        filter: HasCardType
          card_type: creature
        filter: ControlledBy
          whose: you
        filter: Not
          filter: IsSource
""", ""),
    ("Static abilities and keywords", "As long as you control an artifact, this creature gets +2/+0.", "creature", """ability: ContinuousStatic
  effect: ModifyPowerToughness
    power: 2
    toughness: 0
    affected: Source
  condition: ValueAtLeast
    value: Count
      selection: Each
        filter: AllOf
          filter: HasCardType
            card_type: artifact
          filter: ControlledBy
            whose: you
    amount: 1
""", ""),
    ("Static abilities and keywords", "Enchant creature. Enchanted creature gets +2/+2 and has flying.", "aura", """ability: Enchant
  filter: HasCardType
    card_type: creature

ability: ContinuousStatic
  effect: ModifyPowerToughness
    power: 2
    toughness: 2
    affected: AttachedTo
  effect: GainAbilities
    ability: Flying
    affected: AttachedTo
""", ""),
    ("Static abilities and keywords", "Equipped creature gets +1/+1. Equip {1}", "equipment", """ability: ContinuousStatic
  effect: ModifyPowerToughness
    power: 1
    toughness: 1
    affected: AttachedTo

ability: Equip
  mana_cost: {1}
""", "Equip builds its own target and effect from its cost."),
    ("Static abilities and keywords", "Protection from red", "creature", """ability: Protection
  from: HasColor
    color: red
""", ""),
    ("Static abilities and keywords", "This creature enters with two +1/+1 counters on it.", "creature", """ability: EntersWithCounters
  kind: plus_one_plus_one
  amount: 2
""", ""),
    ("Static abilities and keywords", "This creature enters with X +1/+1 counters on it.", "xcreature", """ability: EntersWithCounters
  kind: plus_one_plus_one
  amount: ChosenX
""", "The card's mana cost has {X} in it."),
    ("Static abilities and keywords", "Keywords with a cost", "creature", """ability: Ward
  mana_cost: {2}

ability: Cycling
  mana_cost: {2}

ability: Unearth
  mana_cost: {R}
""", "Flashback and Kicker are written the same way on a spell."),
]
