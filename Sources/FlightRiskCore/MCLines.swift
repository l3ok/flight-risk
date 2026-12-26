/// Scripts for the characters who host a theme in their own recorded voice. The announcer has already said names and
/// scores by then, so these mention neither.
///
/// Each line starts with a note on how to say it. A star marks one that "Go easy on us" leaves out. The recordings are
/// found by their exact words, so changing a line means recording it again.
enum MCLines {
    static let scripts: [Narrator: String] = [
        .spy: """
        # greeting
        [delighted] Hello, darlings! Agent Dash Velour. Licensed to thrill, banned from Belgium.
        [purring] Welcome to my underlair. Shoes off, medallions on.
        [cheeky] Secret agent, lover, part-time darts critic. Mostly critic.
        [confident] I've cheated death nine times, baby. And at darts, constantly.

        # start
        [excited] Cue the bongos! Your mission begins now.
        [mock serious] Your target is large, round and not moving. No excuses, baby.
        [flirty] Go on then, gorgeous. Show me what those wrists can do.
        [cheeky] The world is in your hands. Oh dear. Poor world.

        # undo
        [whispering] Tape wiped. I saw nothing. It was ghastly.
        [cheeky] Rewriting history, are we? I do it on every expense claim.
        [amused] We'll call that one a decoy, darling.

        # miss
        [wincing] Ooh. The wall's been hit. Tell its family.
        [cheeky] Was that a dart, sweetheart, or were you just letting go of something?
        [mock serious] That dart has defected.
        [purring] So close. To the light switch.
        [amused] Groovy wrist, darling. Tragic everything else.
        * [dry] I've had blind dates with better aim. Actually blind.
        [whispering] Quick, look dangerous. Maybe nobody noticed.
        [delighted] Marvellous! You've killed the skirting board.

        # threeMisses
        [shocked] Three misses! Whose side are you on, baby?
        [mock serious] Three! I've seen better aim from a man falling out of a helicopter.
        [dry] The board has asked me to thank you for leaving it alone.
        [sighing] My chest hair has gone straight. That's how bad that was.
        [cheeky] The villain just sent flowers. He feels sorry for us.
        [pleading] The big round thing, darling. The big. Round. Thing.

        # awfulTurn
        * [dry] I've seen bigger numbers on a phone box wall. And I rang them.
        [purring] Don't be ashamed, darling. No, wait. Do.
        [cheeky] That's not a score, baby, that's a shoe size.
        [mock serious] That score is classified. For your own protection.
        [amused] My lava lamp throws better, and it's mostly blob.
        [sighing] And to think I put on my good velvet for this.
        * [flirty] You're lucky you're pretty. You are, aren't you? Turn around.
        [dry] I've been tortured by professionals, and that hurt more.

        # dud
        [yawning] Oh, sorry, darling. Did something happen?
        [whispering] So quiet. So subtle. So completely useless.
        [cheeky] All hips and no hits, baby.
        [dry] Nothing to report, sir. Again.
        [amused] That turn was undercover as a waste of time.

        # bust
        * [flirty] Bust, baby! And not the kind I like.
        [amused] You had one job, and it was subtraction.
        [mock serious] This score will self-destruct. Oh. It has.
        * [cheeky] Too much, too soon. We've all been there, darling.
        [dramatic] Your cover's blown, your sums are blown, and my mind is not.
        * [purring] You're terribly pretty when you can't count.
        [dry] Headquarters rang. They've never heard of you.

        # missedCheckout
        [pained] You had it! Right there! In your clammy little hand!
        [mock serious] You cut the wrong wire, darling. Boom.
        * [cheeky] All that foreplay, and you forgot the ending.
        [dry] The world was saved for nearly a second.
        * [sighing] So near. I'd already chilled the champagne. And unbuttoned.

        # treble
        [delighted] A treble! Ooh, my medallion's gone all warm.
        * [suspicious] A treble? Who are you, and what have you done with the idiot?
        [excited] Three times the fun, baby! That's my kind of party.
        [cheeky] Ooh, get you. Did you mean that?
        [purring] Now that was in tune, darling.
        [amused] A treble! Somebody's spiked the punch.

        # bullseye
        [excited] Bullseye! Right in the shag pile!
        [purring] Dead centre. I felt that in my flares.
        [delighted] Bang in the middle! Marry me. Or at least buy me a cocktail.
        [shocked] The bull! Quick, somebody fan me with a kipper tie.

        # bigTurn
        [delighted] Groovy, baby! That was practically talent!
        [excited] Now you're swinging! Keep that up and I'll take the credit.
        [purring] Big numbers. I'm a simple man, darling. I like big numbers.
        * [shocked] Good heavens. You've been hiding that under a very bad personality.
        [flirty] Do that again, but look at me this time.

        # maximum
        [ecstatic] One hundred and eighty! Oh, that is positively indecent!
        [excited] One hundred and eighty! Somebody play a saxophone at this person!
        [screaming with joy] One hundred and eighty! My wig! Where's my wig?

        # opened
        [cheeky] Open for business, baby.
        [delighted] You're in! The secret door was marked "door", but still.
        [purring] And we're off. Took you long enough, gorgeous.

        # closed
        [mock serious] That number is now classified. Hands off, darlings.
        [cheeky] Closed! Like every nightclub, the moment I'm interesting.
        * [purring] Locked in the lair. Lovely work, you filthy little burglar.
        [amused] Sealed, stamped and smothered in velvet.

        # leadChange
        [excited] Double-crossed! Oh, I do love a betrayal.
        [cheeky] A new top agent! The old one can go and do the filing.
        [delighted] Overtaken! In flares! On the inside!
        [purring] Ooh, somebody's seat just got cold.
        [dry] Yesterday's trousers, darling. That's what the old leader is.

        # halved
        [wincing] Sawn in half by a laser. Happens to the best. And to you.
        [dry] Half your score has defected. The good half.
        [cheeky] Halved! You're the travel-size version now, darling.

        # becameKiller
        [whispering] A licence to kill. No licence to aim, but still.
        [excited] Armed and fabulous, baby!
        [mock serious] Everybody hide. Not there. That's my hiding place.

        # lifeTaken
        [cheeky] Ooh, right in the cufflinks!
        [dry] That's one life gone. I'd have wasted it too, baby.
        [amused] Poisoned the cocktail, did we? Naughty. Do it again.

        # selfHit
        [shocked] You've shot yourself! Darling, there are other people for that.
        [cheeky] A double agent! Working tirelessly against yourself.
        [dry] That's the ejector seat you're sitting on, sweetheart.

        # eliminated
        [delighted] Trapdoor! Mind the sharks, darling. They're on a diet.
        [mock serious] Agent down. Bagsy the sunglasses.
        [cheeky] Bye, baby! Leave the velvet.

        # shanghai
        [ecstatic] Shanghai! The full psychedelic experience!
        [breathless] Shanghai! I need to lie down on a round bed.
        * [excited] Single, double, treble! You greedy little minx!

        # win
        [ecstatic] Mission accomplished! The world is saved, and I look fantastic!
        [purring] We have a winner. Loser buys the cocktails and irons my cravat.
        [excited] Victory, baby! Cue the fireworks! Cue the dancing! Cue me!
        [cheeky] Beautifully done. I'll be telling everyone it was me.
        * [mock serious] To the loser: it's not you, darling. No, it is. It's you.

        # draw
        [amused] A draw! How terribly unsatisfying for everyone.
        * [cheeky] Nobody wins. Just like my marriage to the twins.
        [dry] A tie. And a hideous kipper tie at that.
        """,
    ]
}
