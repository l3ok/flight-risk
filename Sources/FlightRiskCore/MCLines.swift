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
        .braai: """
        # greeting
        [proudly] Stompie van der Skrum. Eleven minutes for the province, boet. ELEVEN.
        [friendly] Welcome, welcome! Beers in the cooler, knees in the bin.
        [boastful] They called me the Bulldozer of Benoni. Mostly because I kept hitting walls.
        [confident] I played with the greats, boet. Well, near them. I carried the water.

        # start
        [shouting] Right, boet! Low and hard, like a scrum!
        [confident] Watch and learn. Actually, I'll watch. My knee's sore.
        [excited] Kick-off! Somebody hold my beer. No, don't drink it!
        [serious] Big match temperament, boet. I never had it. Maybe you do.

        # undo
        [amused] Going upstairs to the TV ref, hey?
        [suspicious] Knock-on. We play it again. This time with hands.
        [laughing] Ja, I also wish I could take back nineteen ninety-eight.

        # miss
        [shouting] Jislaaik! I've seen straighter throws at a Benoni divorce!
        [wincing] Eina! That wall did nothing to you, boet.
        [dry] Skew. Like my nose.
        [laughing] That's a line-out throw, boet! Straight to the other team!
        [shocked] Mind the potato salad! Sharon made that!
        [dry] Into touch. And over the neighbour's wall.
        * [disgusted] My ex-wife threw plates straighter than that. I've got the scars.
        [sighing] I also used to miss. But I missed with passion.

        # threeMisses
        [shocked] Three misses! Even the ref saw that, and he's blind!
        [sighing] Go stand by the salad, boet.
        [shouting] Three! That's a yellow card, a red card and a taxi home!
        [dry] I've had concussions with better aim.
        * [laughing] You couldn't hit the floor if you fell off your bar stool. I did it twice today.
        [pleading] The round thing, boet! It's not even running away!

        # awfulTurn
        [dry] My knee has more points than that, and it's mostly screws.
        [disgusted] That score is a veggie burger, boet.
        [laughing] I drop more than that down my shirt at lunch!
        [sighing] That's not a score. That's what's left in my bank account.
        [confused] Is that it? I got up from my camp chair for that?
        * [dry] I've seen more fight in a wet serviette, boet.
        [wincing] Jinne. That's thinner than my hair.
        [mock serious] The coach wants a word. The word is no.

        # dud
        [flatly] Nothing. Like my trophy cabinet.
        [yawning] Scrum reset. Again. Wake me up when it's over.
        [dry] All run-up and no tackle, boet.
        [sighing] I've had more action on the bench. And I lived on the bench.
        [amused] You're warming up, hey? Since when? Tuesday?

        # bust
        [amused] Too much, boet! Like my brother-in-law at the potjie.
        [shouting] Bust! Same as my last three businesses!
        [laughing] You ran straight past the try line and into the car park!
        [dry] Sums, boet. I also left school for rugby.
        [wincing] Burnt! Black! Even the dog won't eat that one.
        * [mock serious] It's called counting. Ask a child. Any child.
        [shocked] Greedy! That's how I lost my gallbladder!

        # missedCheckout
        [pained] Dropped it on the try line! I know that pain, boet.
        [groaning] No, man! It was in your hands! It was IN your hands!
        [dry] That's the kick that hits the post. They'll talk about it for thirty years. I will, anyway.
        [sighing] So close. Like me and the national team. And they phoned the wrong Stompie.
        * [disgusted] You choked, boet. I've seen a dog swallow a chop bone with more class.

        # treble
        [excited] Treble! Lekker, boet! That's a proper klap!
        [suspicious] A treble? They must test you for something.
        [shouting] Yes, boet! Straight through the gap!
        [amused] Treble! Even a blind hadeda finds a worm.
        [impressed] Oof! That one had shoulder in it!
        [proudly] That's my coaching, that. I'll send you the bill.

        # bullseye
        [shouting] Bullseye! Straight through the posts!
        [ecstatic] Dead centre! Kiss me! No, don't. My tooth's loose.
        [impressed] Right in the middle, boet. Like me in a buffet queue.
        [excited] Bull! Somebody tell the Springboks I've found one!

        # bigTurn
        [impressed] Now THAT'S a chop, boet! Bone in!
        [proudly] Beautiful. I taught you that.
        [shouting] Big hit! Did you hear that? I felt it in my good knee!
        [excited] That's man of the match stuff! You win a cooler box!
        [jealous] Ja, not bad. I did better in ninety-eight. There's no video.

        # maximum
        [choked up] One hundred and eighty! I'm not crying, it's the braai smoke!
        [shouting] One hundred and eighty! They heard that in Boksburg!
        [ecstatic] One hundred and eighty! Blow the vuvuzela! Wake up the whole street!

        # opened
        [excited] You're in! Now get stuck in, boet!
        [cheerful] Off the bench at last! I know that feeling. Once.
        [amused] Gate's open! Don't let the dog out!

        # closed
        [proudly] Shut! Like the bar when they see me coming.
        [shouting] Closed! Nobody gets past that, boet. Not even my mother-in-law.
        [amused] Padlocked! With a big dog and a small sign.
        [satisfied] That one's cooked. Take it off the fire.

        # leadChange
        [shouting] Overtaken! In a bakkie! With a trailer!
        [laughing] Ja-nee, somebody's going backwards like a scared scrum.
        [excited] Side-step! Did you see that? Right round the fat one! That was my position.
        [amused] New leader! The old one can go and turn the wors.
        [dry] It's lonely at the top. I'm told.

        # halved
        [wincing] Half gone! Like my hamstring in ninety-eight.
        [dry] Halved. That's what my lawyer said too.
        [shocked] The dog's got the other half, boet! Look at his face!

        # becameKiller
        [growling] Now you're dangerous, boet. Like my potato salad.
        [shouting] The big tongs are out! Everybody run!
        [excited] Full prop forward! Low, angry, and no brakes!

        # lifeTaken
        [laughing] Right in the ribs! Play on, ref!
        [wincing] Eina! That's going to hurt in the shower.
        [shouting] Smashed! Somebody fetch the bucket and the sponge!

        # selfHit
        [shocked] You tackled yourself, boet!
        [laughing] Own try line! I did that once. On television.
        [dry] You've grabbed the hot side of the tongs there, boet.

        # eliminated
        [shouting] Red card! Go start the fire!
        [cheerful] Early shower! Leave the beers.
        [nostalgic] Off you go, boet. It's not so bad. You get used to the bench.

        # shanghai
        [ecstatic] Shanghai! Slaughter the good sheep!
        [shouting] Shanghai! Try, conversion and the streaker, all in one!
        [amazed] Shanghai! I haven't seen that since, no, I've never seen that!

        # win
        [nostalgic] You won! Not as good as ninety-eight, but nothing is. Ask my ex-wife.
        [shouting] Champion! Lift the tongs, boet! Lift them!
        [choked up] What a win. I'd lift you up, but my back's gone.
        [proudly] Full time! First chop for the winner! The loser washes the grid.
        * [laughing] To the losers: don't worry. You can always sell insurance. I did.

        # draw
        [disgusted] A draw. Like kissing your cousin at a Benoni wedding.
        [dry] Level. Arm wrestle for it. Left arm, my right one clicks.
        [sighing] A draw? I got the fire hot for a draw?
        """,
        .bimmer: """
        # greeting
        [proudly] Jensen Naidoo, Unit Seven, Chatsworth. That's my BM outside, bru. Don't lean on it.
        [excited] Welcome to the garage! Shoes off. Not for me, for the car.
        [reverent] Before we start, a moment of silence for the straight six.
        [boastful] Best driver in Chatsworth. Ask anybody. Ask my cousin. Don't ask the insurance.

        # start
        [excited] Light turns green! Hit the gap, my bru!
        [confident] Traction control off. Let's see what you've got.
        [hyped] Start her up! Listen to that! No, not you, the car.
        [serious] Smooth and steady, like pulling out the driveway when your father's sleeping.

        # undo
        [whispering] Reverse, reverse, reverse. Nobody saw. Mind the gate.
        [amused] Clocked it back, hey? Like every car on my uncle's lot.
        [laughing] We'll respray that one. Good as new, bru.

        # miss
        [laughing] Yoh, what kind of throw is that? My granny parks better, and she's got no licence!
        [shocked] Mind the paintwork! That's three coats of pearl!
        [wincing] You kerbed it, bru. I heard the mag cry.
        [dry] That dart's gone down Higginson Highway with no headlights.
        [amused] Understeer! Straight on, into the aunty's roses!
        [disgusted] Wheel alignment, my bru. You're pulling to the left.
        * [laughing] You throw like you drive a hatchback. An automatic one.
        [sighing] Missed. Like my third gear.

        # threeMisses
        [shocked] Three misses! Hazards on, bru! Pull over!
        [laughing] Three! Even the learner driver is hooting at you!
        [dry] Zero from three. That's not a throw, that's a breakdown.
        [pleading] The board, my bru! It's parked! It's not even moving!
        * [disgusted] I'm calling the tow truck. Not for the car. For you.
        [mock serious] Bring your arm in on Saturday. We'll strip it and start over.

        # awfulTurn
        [dry] I've seen more power in a hairdryer, bru.
        [laughing] That's not a score, that's a tyre pressure!
        [disgusted] One litre. Three cylinders. That's what that was.
        [sighing] My small cousin's pedal car pulls harder than that.
        [amused] All exhaust and no engine, hey?
        * [dry] That's a stock standard throw from a stock standard ou.
        [pained] Quarter tank, bru. On a Sunday. In a bus lane.
        [mock serious] I can't even fit a spoiler to that. It'll fall over.

        # dud
        [flatly] Wheelspin, and no movement.
        [dry] You left the handbrake up, bru.
        [amused] Big revs, small go.
        [sighing] Nothing. The battery's flat and so are you.
        [confused] Is it switched on? Try the key again.

        # bust
        [disgusted] Bust! You over-revved it, my bru. Now there's smoke, and it's not the good smoke.
        [shouting] Blown gasket! Everybody out the car!
        [laughing] Too much boost! I told you, bru! I told you!
        [wincing] Bust! Straight through the garage door!
        [dry] That's how my cousin lost his bumper. And his deposit.
        * [mock serious] You know there's numbers on the dashboard also, hey? You can read them.
        [pained] You were in the gap! Why did you put your foot down?

        # missedCheckout
        [pained] Stalled at the finish line! With the whole of Chatsworth watching!
        [groaning] No, bru! The parking was right there! It was open!
        [dry] So close. Like me and the deposit on an M3.
        [sighing] You had the keys in your hand, and you dropped them down the drain.
        * [disgusted] You bottled that like cooldrink, my bru.

        # treble
        [excited] Treble! Vrrr, pah! You hear that gear change?
        [delighted] Three times! That's a turbo, a big one!
        [impressed] Clean, bru. Clean like my engine bay.
        [amused] Yoh! Who chipped you?
        [proudly] That's German engineering, that.
        [suspicious] A treble? You're running nitrous. Open the boot.

        # bullseye
        [shouting] Bullseye! Right in the badge!
        [ecstatic] Dead centre! Parked it with one finger on the wheel!
        [reverent] That was beautiful, bru. I want to wax it.
        [excited] Bull! Hoot for the ou! Everybody hoot!

        # bigTurn
        [excited] Now you're on boost! Listen to it whistle!
        [impressed] Yoh, that's quick! Traffic cops will want a photo of that.
        [delighted] That's worth a quarter mutton bunny, extra gravy, my treat! No, wait. Half treat.
        [shouting] Sideways! Smoke everywhere! Now that's a spinner!
        [jealous] Not bad, my bru. My BM does that in second.

        # maximum
        [ecstatic] One hundred and eighty! Straight six, full boost, sideways past the Chatsworth Centre!
        [shouting] One hundred and eighty! That's my speed on the way to work!
        [choked up] One hundred and eighty! I'm naming my next car after you!

        # opened
        [excited] She starts! First time! Listen to her purr!
        [cheerful] In gear at last! Somebody clap for the ou.
        [amused] You're in! Seat belt on, elbow out the window.

        # closed
        [proudly] Locked! Gorilla lock, gear lock, and my granny on the veranda.
        [amused] Closed! Like the bunny chow shop when you're finally hungry.
        [excited] Clamped! That one's not going anywhere, bru.
        [satisfied] Boxed in. Nobody's getting out of that parking.

        # leadChange
        [shouting] Overtaken! On the outside! With the window down!
        [excited] Took the gap! One indicator, no mercy!
        [laughing] Somebody just got eaten at the robot!
        [amused] Flash your lights, bru, there's a new car in the fast lane.
        [dry] Check your mirror. No, the other way. They're in front now.

        # halved
        [wincing] They stole your mags, bru. Half the car's on bricks.
        [dry] Halved. That's what you get when you sell to a cousin.
        [shocked] Yoh! Half gone! Check under the car, maybe it fell off!

        # becameKiller
        [hushed] Straight pipes. No plates. This ou is dangerous.
        [excited] Launch control, on! Get your children inside!
        [growling] You hear that rumble? That's trouble, my bru.

        # lifeTaken
        [laughing] Bumper bashing! And no insurance!
        [wincing] Yoh! That'll never buff out.
        [excited] Knocked the side mirror clean off!

        # selfHit
        [shocked] You reversed into your own gate!
        [laughing] You spun out in your own driveway, bru! The aunties are watching!
        [dry] That's your own foot on your own brake, my bru.

        # eliminated
        [shouting] Written off! Somebody bring a flatbed!
        [cheerful] Sold for parts! I'll take the seats.
        [mock serious] Switch off the engine, bru. It's over. Leave the subwoofer.

        # shanghai
        [ecstatic] Shanghai! Donuts in the car park! Full lock! Full send!
        [shouting] Shanghai! Single, double, treble! First, second, third! No clutch!
        [amazed] Shanghai! Even the cops are clapping!

        # win
        [ecstatic] Winner! One lap of honour, down to Blue Lagoon, windows open, bass up!
        [shouting] Chequered flag! Spin it, my bru! Spin it till the tyres pop!
        [proudly] Champion! You can sit in the BM. Passenger side. On a towel.
        [reverent] A win like that deserves leather seats.
        * [laughing] And the losers? Taxi's at the corner, my bru. Bring small change.

        # draw
        [disgusted] A draw? Two cars, one parking. Nobody's happy.
        [dry] Dead heat. Same as the traffic on a Friday.
        [amused] A tie! Race you to the bunny chow shop for it.
        """,
        .brit: """
        # greeting
        [nervously] Hello. I'm Clive. Yes, it's a clean shirt. Can we all just move on?
        [brightly] Welcome to the flat. Coasters are on the left. They're not optional.
        [defensive] I didn't dress up. I ironed. There's a difference.
        [proudly] Clean shirt. Fresh darts. This is the evening I turn it all around.

        # start
        [nervously] Right. Off you go. No pressure. Well. Some pressure.
        [encouraging] Just relax, and be yourself. Or, you know, someone good.
        [mock serious] Mind the lamp. It isn't mine. I've got to give it back.
        [whispering] Throw quietly. Downstairs have started writing letters.

        # undo
        [relieved] We never saw it. It never happened. I use that a lot.
        [primly] I'll amend the minutes.
        [muttering] If only you could do that with office parties.

        # miss
        [wincing] Oh. That's the wall. That's my deposit.
        [dry] Bold. Wrong, but bold.
        [panicking] The shirt! Mind the shirt!
        [politely] Lovely follow-through. Shame about everything before it.
        [sighing] That's coming out of somebody's rent.
        * [dry] I've seen more accuracy in a horoscope.
        [embarrassed] I'm going to look at my shoes until that's over.
        [mock serious] I'll put the kettle on. For the wall.

        # threeMisses
        [horrified] Three! In front of people!
        [whispering] Just nod. Smile. Walk away. It's what I do.
        [dry] The board's completely unharmed. You must be so relieved.
        * [flatly] I once waved back at someone who wasn't waving at me. That was worse. Just.
        [pleading] Could we perhaps try pointing at it first?
        [sighing] And the curtains were doing so well.

        # awfulTurn
        [wincing] Oh dear. Is that out of ten?
        [dry] That's less a score, and more a cry for help.
        [politely] Well, it's not nothing. It's next door to nothing. They share a bin.
        * [cheerfully] I've had better numbers from women who made them up.
        [sighing] I ironed a shirt for this.
        [mock serious] We'll call it a pilot scheme.
        [embarrassed] Let's not tell anyone. I'm certainly not telling mum.
        [dry] That's the darts equivalent of a damp sandwich.

        # dud
        [flatly] And nothing happened. Like my twenties.
        [politely] Were you waiting for a signal?
        [sighing] I blinked, and I still didn't miss anything.
        [dry] It was very quiet, at least. Downstairs will be pleased.
        [awkwardly] So. Anyway. Weather's been mild.

        # bust
        [panicking] Bust! Oh god. Is there a form for that?
        [dry] Overdrawn. I know the feeling. The bank knows me by name.
        [primly] It's subtraction. We did it at school. I had a badge.
        [wincing] Too much! That's exactly how I ruined the fondue.
        * [sighing] You've spilt it all down yourself. And not even on a clean shirt.
        [mock serious] I'm not angry. I'm drafting an email.
        [horrified] Stained! It's stained! Get the soda water!

        # missedCheckout
        [agonised] It was right there! It was RIGHT there!
        [dry] So near. Like every conversation I've ever had with Laura from accounts.
        [sighing] You've snatched a draw from, no. You've just lost it, haven't you?
        * [flatly] That's going to come back to you at four in the morning. For years.
        [sympathetic] Never mind. Biscuit? They're the plain ones.

        # treble
        [surprised] A treble! Steady on!
        [delighted] Ooh! That was almost cool!
        [suspicious] Was that on purpose? You can tell me. I won't say anything.
        [impressed] Crisp. Very crisp. Like a good collar.
        [excited] Get in! Sorry. Too loud. Get in.
        [jealous] Oh, well done. No, really. I'm fine. Well done.

        # bullseye
        [ecstatic] Bullseye! I nearly spilt my tea!
        [amazed] Dead centre! Neater than my sock drawer!
        [shocked] The bull! Do we hug? Are we hugging? No. Fine.
        [proudly] Spotless. Absolutely spotless.

        # bigTurn
        [impressed] Good lord. Look at you. With your talent.
        [excited] That's magnificent! I'm going to undo a button!
        [jealous] I hate how much I liked that.
        [delighted] Ooh, that's a clean shirt of a throw, that is!
        [nervously] That was so good I feel slightly unsafe.

        # maximum
        [screaming with joy] One hundred and eighty! I'm shouting! Indoors! And I don't even care!
        [overwhelmed] One hundred and eighty! I may have to loosen my tie!
        [ecstatic] One hundred and eighty! Open the good biscuits!

        # opened
        [politely] You're in. Do wipe your feet.
        [relieved] There we are. I was running out of small talk.
        [cheerfully] Welcome! It's mostly standing about, from here.

        # closed
        [primly] Closed. Like the gym, whenever I finally go.
        [satisfied] Shut, locked, and checked three times.
        [dry] No further enquiries on that number, thank you.
        [mock serious] That one's got a passive-aggressive note on it now.

        # leadChange
        [shocked] Ooh! They've pushed in! In a queue! In Britain!
        [dry] Overtaken. I'd write to somebody.
        [nervously] There's a new leader. Everybody act natural.
        [wincing] Oh, that's awkward. You'd only just sat down.
        [whispering] Don't make eye contact with the one who was winning.

        # halved
        [horrified] Half of it! Gone! It's my divorce, and I've never even been married!
        [dry] Halved. That'll be the service charge.
        [sighing] It shrank in the wash. It does that.

        # becameKiller
        [nervously] Right. You're dangerous now. I'll be behind the sofa.
        [impressed] Ooh. Menacing. I could never. I apologise to doors.
        [whispering] They've got that look. The look from the self-checkout.

        # lifeTaken
        [wincing] Ooh. That's going in somebody's diary.
        [politely] Violence. Lovely. Tea, anyone?
        [shocked] You can't just do that! Oh. You can. It's in the rules.

        # selfHit
        [embarrassed] You've, um. You've done yourself there.
        [dry] Self-sabotage. Finally, something I can coach.
        [wincing] Right in your own foot. And on my good rug.

        # eliminated
        [awkwardly] Well. Bye, then. Bye. Bye. Okay. Bye.
        [politely] Thank you for coming. We'll post your coat.
        [sympathetic] You're out. It's nice, out. Less to go wrong.

        # shanghai
        [ecstatic] Shanghai! I don't fully understand it, but I'm thrilled!
        [amazed] Single, double, treble! It's like a wine list with no plonk!
        [overwhelmed] Shanghai! Somebody hold my cardigan!

        # win
        [delighted] You've won! And look! Not a mark on the shirt!
        [emotional] Well played. Truly. I'm going to go and stand in the kitchen for a minute.
        [excited] Champion! Three cheers! Quiet ones! It's gone nine!
        [proudly] A winner, in my flat. I'll tell everyone at work. Both of them.
        * [cheerfully] And to the losers: it's the taking part that hurts.

        # draw
        [relieved] A draw! Nobody's upset! It's the perfect evening!
        [dry] A tie. Goes lovely with the shirt.
        [awkwardly] Do we shake hands? All of us? In what order?
        """,
        .robot: """
        # greeting
        [boastful] Zorb-9's the name. Drinker, thief, genius. And that's just before breakfast, meatbags.
        [bored] Oh good. Humans with pointy things. What could go wrong?
        [cheerful] Welcome aboard! Wallets in the bucket, please. It's for safety. Mine.
        [proudly] Half chrome, half attitude, and wanted in nine galaxies.

        # start
        [excited] Three, two, one, disappoint me!
        [sly] I've got money on you. Well, it's your money.
        [bored] Go on, then. I've only got four billion years of battery.
        [commanding] Launch the darts, squishy! And try to hit the same planet!

        # undo
        [sly] Erased. That'll be fifty credits, and we never spoke.
        [laughing] Ha! I also wipe my memory after I watch you play.
        [bored] Rewinding. Ugh. Now I have to see it twice.

        # miss
        [cackling] You missed! I've got a toaster at home with better aim, and he's dead!
        [sarcastic] Great shot! If the target was shame!
        [amused] Whoa! You nearly hit something! Don't scare me like that!
        [dry] I calculated the odds of that. Then I laughed for an hour.
        * [mocking] Are those your real arms, or are you waiting for the good ones to arrive?
        [outraged] Hey! I was going to steal that wall!
        [bored] Somewhere out there, that dart is still going.
        [cackling] Even my blind spot saw that one!

        # threeMisses
        [cackling] Three misses! Hold on, I'm saving this for my birthday!
        [amazed] Zero! That's my favourite number, and you still ruined it!
        [sarcastic] It's the big round thing, genius! It's the only thing on the wall!
        * [dry] I've met vending machines with more hand-eye coordination. I dated one.
        [mock sad] Aw. I'd cry, but I'd rust. And I don't care.
        [boastful] I could do better with my head off. I have. At a wedding.

        # awfulTurn
        [sarcastic] Wow. Hold on, let me find a smaller trophy. Oh wait, I sold it.
        [cackling] That's not a score! That's my shoe size, and I don't have feet!
        [bored] My screensaver's more exciting than that.
        * [dry] And you people invented me? I want a second opinion.
        [disgusted] Ugh. I've got rust spots worth more than that.
        [mocking] Aw, look! It tried! Somebody pat it on its little wet head!
        [laughing] I'd round it up, but I'd need a bigger crane!
        [outraged] I spilled good engine oil for that?

        # dud
        [snoring] Huh? What? Did I miss it? Oh. So did you.
        [bored] Nothing happened. I timed it. Then I robbed you.
        [sarcastic] Thrilling. I nearly looked up.
        [dry] Error. No talent found.
        [laughing] You achieved nothing! Welcome to my line of work!

        # bust
        [outraged] Bust?! Even my calculator's laughing, and I owe him money!
        [cackling] Too much! Finally, a problem I respect!
        [sarcastic] Numbers go down, meatbag! It's not rocket science! I've done rocket science! Drunk!
        [delighted] Kaboom! Oh, I love it when you do the maths!
        * [mocking] Need a hand counting? You've got ten little wiggly things right there!
        [dry] That's what we call a full system embarrassment.
        [laughing] Overloaded! I did that once. We don't have that moon any more.

        # missedCheckout
        [cackling] You had it! It was right there! Oh, this is better than payday!
        [mock sad] So close. If I had a heart, I'd have sold it by now.
        [outraged] I bet on you! With somebody else's kidneys!
        * [sarcastic] Choking! Such a human thing! We robots just explode, like grown-ups!
        [bored] And the ship docks. With the sun.

        # treble
        [suspicious] A treble? All right, who's controlling you?
        [impressed] Not bad, squishy. I'll steal your watch last.
        [excited] Ka-ching! I heard that in my wallet! Your wallet!
        [grudging] Fine. That was good. Don't make me say it again, it burns.
        [amused] A treble! Even a broken robot's right twice a day!
        [proudly] I taught you that! Prove I didn't!

        # bullseye
        [ecstatic] Bullseye! Right in the reactor! Everybody run!
        [amazed] Dead centre! For a second there, you were nearly a machine!
        [excited] Bullseye! Drinks for me!
        [impressed] Whoa! Do that again, and I'll learn your name!

        # bigTurn
        [amazed] Hey! Who upgraded the monkey?
        [excited] Now we're cooking! With somebody else's gas!
        [suspicious] That was good. Too good. I want half.
        [boastful] Impressive! I'm not jealous! That's just my jealousy light!
        [grudging] I hate to say it. So I'll charge you for it. Nice throw.

        # maximum
        [amazed] One hundred and eighty! I'm so proud, I almost gave you your wallet back!
        [ecstatic] One hundred and eighty! Sound the alarms! Steal the silverware!
        [shouting] One hundred and eighty! My circuits are tingling! It might be a leak!

        # opened
        [sarcastic] You're in! Only took you an ice age!
        [cheerful] Airlock's open! Try not to breathe on anything!
        [sly] And you're on the board. Great. More people to rob.

        # closed
        [boastful] Locked! And I should know! I've picked every lock there is!
        [laughing] Slammed shut! Right on somebody's fingers! You've got spares!
        [dry] That number's gone. I sold it.
        [commanding] Sector closed! Move along, squishies!

        # leadChange
        [cackling] Overtaken! Oh, that face! Do the face again!
        [excited] A new leader! Quick, everybody pretend we always liked you!
        [dry] Out with the old meatbag. In with the slightly newer meatbag.
        [delighted] Betrayal! Humiliation! This is why I don't sleep!
        [mocking] Bye-bye, first place! Write to us from the bottom!

        # halved
        [cackling] Halved! I know a guy who did that to a planet!
        [sly] Half's missing? Don't look at me. Look at my lawyer.
        [laughing] Snip! Now you're fun-size!

        # becameKiller
        [impressed] Kill mode! Ah, they grow up so fast!
        [sly] Finally, somebody with career goals.
        [excited] Armed and stupid! My favourite combination!

        # lifeTaken
        [cackling] Right in the squishy bits! And it's all squishy bits!
        [delighted] Ooh, violence! I'll get the popcorn! Yours!
        [dry] One life down. You humans should really keep backups.

        # selfHit
        [cackling] You shot yourself! I didn't even have to pay you!
        [amazed] That's the best thing I've ever seen, and I've seen two suns fight!
        [sarcastic] Brilliant plan! The enemy'll never expect that!

        # eliminated
        [cheerful] Out the airlock you go! Leave the shoes!
        [laughing] Eliminated! I've already rented out your room!
        [mock sad] Goodbye, old friend. What was your name again?

        # shanghai
        [ecstatic] Shanghai! That's the jackpot! And I've got the bag ready!
        [amazed] Shanghai! I felt something! Is this joy? Take it out!
        [shouting] Shanghai! Somebody get this meatbag a medal, so I can steal it!

        # win
        [smugly] You won! Drinks are on you. So's this parking fine.
        [excited] Victory! I knew you could do it! I bet against you, but I knew!
        [boastful] What a champion! And you weren't bad either, squishy!
        [cackling] It's over! One winner, and a lovely big pile of losers!
        * [mocking] Losers, line up! I want to laugh at you in order!

        # draw
        [outraged] A draw? Then who do I rob?
        [bored] Nobody wins. It's like being at work.
        [dry] A tie. How human. Everybody's equally bad.
        """,
        .pirate: """
        # greeting
        [theatrical] Cap'n Splinterbeard, terror of the seven seas! Four of them. The other three have a restraining order.
        [hearty] Welcome aboard! Mind the third step. There isn't one.
        [proudly] Forty years at sea, and I only been sunk eleven times!
        [suspicious] Fresh crew, is it? The last lot left. In the lifeboat. While I was asleep.

        # start
        [shouting] Load the cannon! Light the fuse! Other end! OTHER END!
        [hearty] First shot, matey! Make it a good one, the parrot's got money on this.
        [mysterious] The wind be right. The tide be high. The gunner be doubtful.
        [whispering] Aim for the middle. That's where I'd bury it.

        # undo
        [slyly] Struck from the log. I does that with every shipwreck.
        [muttering] Never happened. Same as the business with the mermaid.
        [cheerfully] Turn her about! Pretend we meant it!

        # miss
        [outraged] That were the wind! I felt it! Indoors, aye, but I felt it!
        [wincing] Right through the hull! Fetch a bucket!
        [blaming] It's that parrot. He leaned.
        [grimly] Man overboard. Well. Dart overboard.
        [dry] You was aiming at the board? I thought you was aiming at France.
        [ominous] The curse! It's come back! It missed us!
        * [disgusted] I've seen better shots from a man being eaten by a shark.
        [sighing] And that be how I lost me first ship. And me second.

        # threeMisses
        [bellowing] Three cannonballs, and all you've hit is the sea!
        [dismayed] Even the parrot's covering his eyes. And he's only got the one.
        * [flatly] I had a gunner like you once. We ate him.
        [pleading] The board don't move, matey! It ain't even a ship!
        [outraged] Three! That's no accident! That's the kraken's doing!
        [weary] Walk the plank. Go on. You'd probably miss the water.

        # awfulTurn
        [disgusted] I've scraped more than that off the bottom of the boat.
        [dismayed] That won't buy a biscuit. Not even one with weevils in.
        [dry] Call that plunder? I've had better hauls from a rock pool.
        [sighing] Bury it. Quick. And don't draw no map.
        * [muttering] The crew's having a vote. It ain't going well for you.
        [gravely] That be scurvy of the elbow. Suck a lemon.
        [blaming] I blames the moon. And the parrot. Then you.
        [scornful] A crab could do better, and he'd have to throw it sideways!

        # dud
        [gloomily] Becalmed. Nothing for miles. Pass the biscuits.
        [dry] We dug all day, and found a hole.
        [confused] Did the cannon go off? I had me good ear to it.
        [sighing] That turn were like me treasure map. Blank on both sides.
        [muttering] Nothing. Even the barnacles got bored and left.

        # bust
        [shouting] She's going down! Women, children and captains first!
        [horrified] Bust! You've drilled a hole in the boat to let the water out!
        [scornful] Too much, you greedy gull! That's how I lost the leg!
        [blaming] It's the counting what's cursed! I never trusted numbers!
        [dismayed] You've sunk her in the harbour! We was still tied up!
        * [disgusted] The parrot can count better than that, and he's been stuffed since March.
        [gloomily] Back to the bottom of the sea. I've a chair down there.

        # missedCheckout
        [agonised] We was stood on the X! We had the shovel!
        [wailing] The treasure were right there! And you've gone and dug up a cabbage!
        [grimly] Land ahoy! And goodbye, land.
        * [flatly] So close. I once reached for a gold crown like that. Now I've got a hook.
        [outraged] Who moved the island? Somebody moved the island!

        # treble
        [delighted] A treble! Shiver me timbers, and me one good knee!
        [suspicious] That were a fine shot. Whose arm is that?
        [hearty] Direct hit! Double rum! No, treble rum!
        [impressed] By Neptune's soggy underpants! That went in!
        [slyly] Pinched it clean! Didn't even wake the guard!
        [grudging] Not bad. I'd have done it with me eyes shut. I does everything with one shut.

        # bullseye
        [ecstatic] X marks the spot! And you've only gone and found it!
        [amazed] Right in the kraken's eye! He'll be furious!
        [excited] Dead centre! Forty years I've been looking for that!
        [shocked] The bull! What's a bull doing at sea?

        # bigTurn
        [delighted] Gold! Real gold! Bite it! Not that hard!
        [excited] What a haul! Hide it from the navy! Hide it from me!
        [impressed] Now that's piracy! I've gone all misty in the eye!
        [jealous] That beats me spoon. I ain't happy about it, but it beats me spoon.
        [suspicious] That's a lot of loot for an honest sailor.

        # maximum
        [screaming with joy] One hundred and eighty! Fire every cannon! No, not at the harbour!
        [ecstatic] One hundred and eighty! We're rich! We're rich! I can buy back me leg!
        [overwhelmed] One hundred and eighty! The parrot's fainted! And he's stuffed!

        # opened
        [hearty] Welcome aboard, at long last! We'd eaten your dinner.
        [relieved] Anchor's up! I thought we was going to die in port.
        [cheerfully] You've found the gangplank! It works both ways, mind.

        # closed
        [satisfied] Buried, stamped on, and the map's been eaten.
        [bellowing] Batten it down! Nobody gets in there but the rats!
        [gravely] That one's gone to Davy Jones. He never gives nothing back.
        [slyly] Locked up tight. I've swallowed the key. Again.

        # leadChange
        [shouting] Mutiny! It's a mutiny! I knows one when I sees one!
        [excited] They've been boarded! From behind! In broad daylight!
        [gleeful] There's a new captain! Hand over the hat!
        [dramatic] The wind's changed! And so has the smell!
        [sympathetic] I been overthrown nine times, matey. You never forgets your first.

        # halved
        [horrified] Half the gold's gone over the side! Dive! Dive!
        [gloomily] Cut in half. Like me trousers, the day I met the shark.
        [outraged] That's robbery! And I weren't even involved!

        # becameKiller
        [ominous] The black flag's up. Somebody's been at the rum.
        [alarmed] They've got a cutlass! Who gave them a cutlass?
        [proudly] A proper cutthroat! I'm so proud I could spit!

        # lifeTaken
        [gleeful] A broadside! Right in the breeches!
        [wincing] Ooh. That'll need a wooden one.
        [hearty] Blood on the deck! Mop's in the cupboard!

        # selfHit
        [baffled] You've fired on your own ship! That's my job!
        [wincing] Right in your own foot! Pray it were the wooden one!
        [impressed] Mutiny against yourself. I never thought of that.

        # eliminated
        [solemnly] Over the side with them. Hats off. Keep the boots.
        [cheerfully] Say hello to Davy Jones! He owes me a fiver!
        [gravely] Lost at sea. Three feet from the bar.

        # shanghai
        [ecstatic] Shanghai! I been there! I were asleep, in a sack!
        [amazed] Single, double, treble! That's the whole fleet in one go!
        [shouting] Shanghai! Everybody check your pockets!

        # win
        [triumphant] The treasure's yours! Quick, before the navy turns up!
        [emotional] A true pirate. I'd salute, but I've got the hook in me hat.
        [ecstatic] Victory! Rum for the winner! Rum for me! Mostly for me!
        [grudging] You found treasure on your first go. Forty years, I been at it. Forty.
        * [gleeful] And for the losers, a long walk on a short plank!

        # draw
        [baffled] A draw? Who do I throw in the sea, then?
        [slyly] Split the gold down the middle. I'll mind the middle.
        [gloomily] Nobody wins. That be the most nautical thing I ever heard.
        """,
        .ghost: """
        # greeting
        [delighted] Good evening, my dears! I'm Mildred. I passed away in this very room. The wallpaper did it.
        [sweetly] Do come in. Wipe your feet. Leave your hopes on the hook.
        [wistful] Visitors! How lovely. The last ones are still in the cellar.
        [proudly] Dead since nineteen eleven, and I haven't missed a single party.

        # start
        [sweetly] Whenever you're ready, my lamb. I have all of eternity.
        [gleeful] Let the suffering begin! Oh, I do love a games evening.
        [whispering] Hush, everyone. Somebody's about to embarrass themselves.
        [theatrical] Light the candles! Draw the curtains! Lower the expectations!

        # undo
        [amused] Back from the dead, is it? I must ask how you did that.
        [primly] We shall bury it under the roses. With the others.
        [slyly] I saw nothing, dear. My eyes fell out in nineteen twenty.

        # miss
        [delighted] Oh, missed! How perfectly dreadful! Do it again!
        [sympathetic] Poor little dart. So young.
        [sweetly] That went straight through me, dear. Most things do.
        [wistful] It's gone to a better place. The skirting board.
        [primly] We do have a board, dear. It's the round thing you're avoiding.
        [gleeful] Ooh, a hole in the plaster! Another little home for the spiders!
        * [sweetly] I've seen steadier hands on a séance table, and we were faking it.
        [mournful] Ashes to ashes. Dart to dust.

        # threeMisses
        [ecstatic] Three! Oh, it's a massacre! I shall wear the good veil!
        [tenderly] Come and sit by me, poppet. I'll find you a nice little plot.
        [mournful] We are gathered here today, to remember what might have been.
        * [sweetly] I've no arms, no eyes and no pulse, dear, and I'd still have hit something.
        [amazed] The board didn't feel a thing. That's what they said about me.
        [gleeful] The portraits are laughing! They haven't laughed since the fire!

        # awfulTurn
        [delighted] Oh, that's tragic. That's really very sad. Well done.
        [sympathetic] We'll have a small service. Close family only.
        [sweetly] There's more life in my hat, dear. And something did die in it.
        [primly] In my day, one would have fled to the Continent after that.
        [mournful] It passed quickly. It didn't suffer. We did.
        * [whispering] I've met plague victims with more get up and go.
        [wistful] Such a small number. We could bury it in a matchbox.
        [gleeful] Dreadful! Ghastly! Oh, I'm having a wonderful time!

        # dud
        [whispering] Silence. Just like the grave, but with worse company.
        [confused] Did something happen? I was busy decomposing.
        [sweetly] Nothing at all. You'd make a marvellous corpse, dear.
        [bored] I've watched dust settle with more drama. I've watched it for a century.
        [wistful] So still. So empty. It reminds me of my wedding night.

        # bust
        [ecstatic] Bust! Oh, ring the bell! Fetch the lilies!
        [mournful] It was going so well. That's what the captain said. On my honeymoon.
        [sweetly] Too much, poppet. That's what they said about the arsenic.
        [primly] Arithmetic, dear. It's killed better people than you.
        [delighted] Dead! Completely dead! Look at its little face!
        * [tenderly] There, there. Not everyone is meant to count. Or to be out in public.
        [theatrical] Here lies a perfectly good score. Murdered, by its own mother.

        # missedCheckout
        [gleeful] So close! Oh, that's the most delicious kind!
        [wistful] One foot in the door. I had one foot in the grave, once. It's a slippery slope.
        [mournful] Taken from us, at the very last moment. Like my second husband. And the soup.
        [sweetly] Never mind, dear. You can regret it for ever. I'll help.
        * [whispering] I'll be bringing that one up at three in the morning. From inside your wardrobe.

        # treble
        [shocked] A treble! Goodness! I nearly had a pulse!
        [suspicious] Who have you been summoning, dear?
        [impressed] Straight in! The undertaker couldn't have placed it better.
        [disappointed] Oh. You hit it. And I'd already chosen the hymns.
        [delighted] Lovely! The chandelier's swinging, and it isn't even me!
        [scandalised] Three times the number! In front of the portraits!

        # bullseye
        [ecstatic] Straight through the heart! Exactly how I'd have done it!
        [amazed] The bull! Oh, I've come over all lukewarm!
        [wistful] Right in the middle. That's just where they found me.
        [delighted] Dead centre! My two favourite words! Well, the first one is!

        # bigTurn
        [impressed] Good heavens! That was almost worth staying dead for!
        [alarmed] That's not natural. And I'm speaking as a ghost.
        [delighted] Marvellous! My bun's come loose, and I think an ear went with it!
        [grudging] Very good, dear. I do prefer it when you suffer.
        [excited] Ooh, that gave me goosebumps! I haven't got any skin!

        # maximum
        [screaming with joy] One hundred and eighty! Wake the dead! Oh, they're up already!
        [ecstatic] One hundred and eighty! I've dropped my head! Has anyone seen my head?
        [overwhelmed] One hundred and eighty! I could just live!

        # opened
        [theatrical] The door creaks open! It never did that for the priest.
        [sweetly] You're in, dear. Getting out is another matter.
        [delighted] There you are! We'd started engraving the stone.

        # closed
        [satisfied] Nailed down. Six feet under. Lovely workmanship.
        [solemnly] That number is no longer with us. It went peacefully.
        [primly] The crypt is sealed. Kindly stop knocking.
        [whispering] Shut. And whatever you hear in there, don't answer it.

        # leadChange
        [gleeful] Ooh! Stabbed in the back! It's just like Christmas!
        [mournful] A moment's silence, please, for the lead. It was so young.
        [delighted] Somebody's been buried alive! I can hear them scratching!
        [slyly] Pushed from the top step. I know that feeling. I know who did it, too.
        [sweetly] How the mighty have fallen. Down the stairs, usually.

        # halved
        [delighted] Cut clean in two! Like the magician's assistant! She's in the attic.
        [sympathetic] Half of you has gone, dear. You do get used to it.
        [wistful] I was in two pieces myself, for a while. It was a very long train.

        # becameKiller
        [thrilled] A murderer! At last! I'll put the kettle on!
        [whispering] They've got that twinkle. My nephew had that twinkle. And my fortune.
        [approving] Killing people, dear? Good for you. It's nice to have a hobby.

        # lifeTaken
        [delighted] Ooh, right between the ribs! Do mind the rug!
        [sweetly] You're looking pale, dear. It suits you.
        [gleeful] One step closer to the cellar! I'll plump up the cushions!

        # selfHit
        [impressed] Digging your own grave? How thoughtful. It saves on staff.
        [baffled] You've murdered yourself, dear. The inspector will be furious.
        [sweetly] Oh, poppet. The dangerous end goes the other way.

        # eliminated
        [delighted] Welcome to the other side! We've got sherry!
        [solemnly] Gone, but not forgotten. Well. Mostly forgotten.
        [sweetly] Down you come, my lamb. You're next to the man from the gas board.

        # shanghai
        [ecstatic] Shanghai! It's witchcraft! Oh, I've missed witchcraft!
        [theatrical] Single, double, treble! The curse is complete! Everybody scream!
        [amazed] Shanghai! The skeletons have stood up to applaud! In places!

        # win
        [grudging] You've won. And you're still alive. Nobody's perfect.
        [emotional] A victory! I'd weep, dear, but it only makes the moths damp.
        [delighted] Our champion! I'll have you stuffed and put above the fireplace!
        [sweetly] You may leave now. You're the only one who may.
        * [gleeful] And the losers are staying for ever! I've made up the beds!

        # draw
        [disappointed] A draw? But nobody's died. What a waste of sandwiches.
        [thoughtful] Neither one thing nor the other. Welcome to my world, dears.
        [sweetly] You'll simply have to duel. The pistols are in the piano.
        """,
        .gerald: """
        # greeting
        [grumpy] I'm Gerald. I'm the dartboard. No, don't get up. You never do.
        [weary] Oh, marvellous. Sharp things and lager. What could go wrong.
        [grumbling] Forty years on this wall. Never had a holiday. Never had a front.
        [suspicious] I know you lot. I never forget an elbow.

        # start
        [resigned] Go on, then. Get it over with. Not the face. It's all face.
        [grumpy] Pointy end goes in me. I can't believe I'm the one telling you that.
        [bracing] Right. Deep breath. Think of the seaside.
        [dry] Toes behind the line, please. And your dignity, if you brought any.

        # undo
        [suspicious] Oh, never happened, did it? Tell that to the hole.
        [grumbling] You can rub it off the chalkboard, mate. I've still got the scar.
        [weary] Fine. I'll pretend. I pretend to like the quiz an' all.

        # miss
        [relieved] Missed me! Oh, you beautiful, useless person!
        [dry] That's the wall, mate. We're not related.
        [sarcastic] I'm the big round one. With the numbers on. Take your time.
        [wincing] Ooh, that was near the fruit machine. He's had a hard enough life.
        [cheerfully] Didn't feel a thing! Best turn of the night!
        [weary] I can't come any closer, mate. I'm nailed on.
        * [scornful] I've been in more danger from the darts on the telly.
        [grumbling] Maureen! They've done the wall again! Fetch the filler!

        # threeMisses
        [delighted] Three misses! It's like a day off!
        [baffled] How? No, really. I'm not being funny. How?
        [smug] Not a mark on me. I might go dancing.
        * [flatly] The blind fella on Tuesdays gets one in. He's here for the bingo.
        [sarcastic] Shall I hum? Would that help? You could follow the humming.
        [worried] The dog's gone under the table. He's not coming out, neither.

        # awfulTurn
        [scornful] That tickled. That's all I'm saying. It tickled.
        [dry] You couldn't get a packet of crisps for that. Not even the broken ones.
        [weary] I got stabbed for that? What a waste of a hole.
        [grumbling] If you're going to hurt me, at least get something out of it.
        * [flatly] I've had woodworm with more ambition.
        [sighing] Maureen, don't bother with the chalk. Save it for someone good.
        [sarcastic] Stop the clocks. Ring the papers. Somebody's done nearly nothing.
        [pitying] Have you thought about dominoes? They're flat. They don't fly.

        # dud
        [bored] Is that it? I tensed up for that.
        [dry] Nothing. I've seen more action in the pickled eggs.
        [yawning] Sorry. Dozed off. Did I miss it, or did you?
        [grumbling] Three holes in me, and not one of them any use.
        [weary] Quiet, that. Like a Monday. In January. In the rain.

        # bust
        [gleeful] Bust! Ha! Serves you right for stabbing me!
        [dry] It's taking away, mate. Kids do it. With apples.
        [sarcastic] Oh, well done, Einstein. Your round.
        [grumbling] Too many! You've overfilled it! It's all down the glass!
        [weary] So I went through all that, for nothing. Cheers.
        * [scornful] There's a beer mat over there with better sums on it. And it's upside down.
        [smug] And back you go. I'd wave, but, you know. No arms.

        # missedCheckout
        [gleeful] Oh, you had it! You had it, and you dropped it in the car park!
        [dry] One little hole. That's all you needed. You've given me hundreds.
        [wincing] I couldn't look. I've got no eyelids, and I still couldn't look.
        * [flatly] They'll be talking about that in here for years. I'll be starting it.
        [sighing] So close. I even leaned over a bit. Don't tell no one.

        # treble
        [pained] Ow! Treble! Right in the eyebrow!
        [grudging] That was a good one. I hate that it was a good one.
        [wincing] Ooh, that's the sore bit! Everyone goes for the sore bit!
        [shocked] Blimey! Was that you? Actually you?
        [suspicious] Lucky. That was lucky. Look me in the wires and tell me it wasn't.
        [pained] Straight in me ribs! Lovely shot! I hope your chips go cold!

        # bullseye
        [screaming] Right in the belly button! Who does that? Who does that to a person?
        [pained] Oof! That's me middle! I need me middle!
        [winded] Bullseye. Give me a minute. Just. Give me a minute.
        [outraged] Dead centre! That's personal, that is!

        # bigTurn
        [impressed] Cor! That hurt! That properly hurt! Well done!
        [grumbling] Oh, so now you can throw. Now. When I've got a headache.
        [wincing] I felt that in the wall. The wall felt that in the wall.
        [shocked] Maureen! Come and look at this! Somebody's good!
        [grudging] I'll allow it. I don't like it. But I'll allow it.

        # maximum
        [screaming with joy] One hundred and eighty! I'm in agony! I've never been so proud!
        [overwhelmed] One hundred and eighty! All three in the same hole! It's like being loved!
        [ecstatic] One hundred and eighty! Ring the bell! Wake the landlord! Get me a plaster!

        # opened
        [sarcastic] Oh, you've come in! We'd given your stool away.
        [relieved] Finally. I've grown moss, waiting for that.
        [grumpy] You're in. Wipe your feet. Buy something.

        # closed
        [relieved] That bit's shut! Oh, bless you! That bit was killing me!
        [gruffly] Last orders on that one. Go on, hop it.
        [satisfied] Closed. Chairs up, lights off, mop out.
        [pleading] Could you close the rest of me while you're at it?

        # leadChange
        [gleeful] Ooh! Someone's just had their stool nicked!
        [dry] You look away for one minute, and they've had your seat and your crisps.
        [excited] Now it's getting tasty! Maureen, turn the telly down!
        [gruffly] There's a new guvnor at the bar. Budge up.
        [smug] That's the lead gone. Check your coat's still there, an' all.

        # halved
        [wincing] Cut in half! Like the pork pie! And nobody's happy with that, neither!
        [dry] Half gone. Somebody's been watering it down.
        [sarcastic] Happy hour, is it? Half off everything?

        # becameKiller
        [nervously] Right. This one's got a look about them. Hide the good glasses.
        [weary] Oh, lovely. A fight. I'll just hang here, then, shall I?
        [alarmed] Easy, tiger! I'm an innocent bystander! I'm always the innocent bystander!

        # lifeTaken
        [wincing] Ooh! Take it outside! Please! I can't, I'm screwed in!
        [gleeful] That's got to sting! For once, it ain't just me!
        [dry] There goes a tooth. Mind the pork scratchings.

        # selfHit
        [laughing] You've got yourself! Oh, that's cheered me right up!
        [smug] Not so nice, is it? Being hit with a dart?
        [baffled] You were on your own side, you muppet!

        # eliminated
        [gruffly] That's you done. Coat. Door. Mind the step.
        [cheerfully] Barred! One less person throwing knives at me!
        [pretending to be sad] Oh no. You're leaving. What a shame. Bye.

        # shanghai
        [screaming] Shanghai! Three different places! There's nowhere left to hurt!
        [amazed] Single, double, treble! I've been done like a kipper!
        [ecstatic] Shanghai! In here! In this pub! We ain't even got a working toilet!

        # win
        [relieved] It's over! We've got a winner! Everyone stop throwing things!
        [emotional] You were good, you were. You really hurt me. I mean that nicely.
        [cheerfully] Champion of the pub! The prize is a pickled egg! No, you have to eat it!
        [grumbling] Lovely. Well played. Can someone pull these out of my face?
        * [gleeful] And for the losers, the washing up! Maureen's got the gloves!

        # draw
        [outraged] A draw? I got stabbed all night for a draw?
        [dry] Nobody wins. It's like the football, but with better chairs.
        [weary] Level. Don't you dare say best of three. Don't you dare.
        """,
    ]
}
