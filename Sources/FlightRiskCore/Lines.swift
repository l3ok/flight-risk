/// Every line of banter, one per row. The rule: roast the throwing, the maths and the excuses, never the person.
enum Lines {
    /// Heard from every narrator.
    static let savage: [EventKind: String] = [
        .miss: """
            You missed the whole board. It's not a small board.
            {player}, that dart has filed for asylum in the wall.
            Spectacular. Wrong, but spectacular.
            Is the board too near for you, {player}?
            That wasn't a throw. That was a surrender.
            Somewhere a plasterer is thanking {player}.
            The dart saw where it was heading and gave up.
            {player} is aiming for a board only they can see.
            Zero. A number {player} knows intimately.
            Were your eyes open? Genuine question.
            Even the floor is embarrassed for you.
            {player}, your darts are legally a public hazard.
            Not close. Not nearly close. Not the same postcode.
            If the target was disappointment, bullseye.
            The dog has left the room. Wise dog.
            """,
        .bust: """
            BUST. {player} counts like a drunk pigeon.
            {player}, subtraction has beaten you again.
            All that effort to achieve absolutely bugger all.
            Bust! Your primary school wants a word.
            You had one job: stop. You couldn't even do that.
            {player} blew straight past the finish like a runaway trolley.
            That's a bust. Sit down and think about numbers.
            Greedy. Clumsy. Bust. The full set.
            Three darts, no score, no dignity.
            {player}, zero is the target. Not minus a lifetime of shame.
            Bust! Somebody buy {player} a calculator and a chaperone.
            Magnificent self-destruction.
            The maths was simple. The human was not.
            Bust. Again, you heroic muppet.
            """,
        .awfulTurn: """
            {value}. With THREE darts. Impressive, in a grim way.
            {value} points. A toddler with a fork does better.
            {player}, {value} is not a score. It's a cry for help.
            {value}. I've seen better throwing at a wedding brawl.
            Was that your good arm?
            {value}. Put it on your CV under weaknesses.
            {player} scrapes together {value} like loose change.
            {value}. Truly the darts of someone who has given up.
            The board is yawning. {value}.
            {value}? Don't celebrate. Don't even breathe.
            {player} is redefining rock bottom, then digging.
            {value}. Your ancestors hunted for food. How?
            That {value} was an insult to geometry.
            {value}. Absolutely dire, {player}.
            """,
        .threeMisses: """
            THREE MISSES. Retire. Today.
            {player} has achieved perfect uselessness.
            Not one dart. NOT ONE, {player}.
            A hat-trick of pure rubbish.
            The wall is now winning this game.
            {player}, hand back the darts. Slowly.
            Three throws, three holes in the house.
            Magnificent. Nobody has ever been this consistently wrong.
            Nil. Zip. Nowt. Bravo, you catastrophe.
            Even random chance would have hit SOMETHING.
            {player} is the reason pubs have insurance.
            I'd call that a warm-up, but it's been all game.
            Three darts went out. Three darts came back ashamed.
            {player} and the board are now officially estranged.
            """,
        .treble: """
            Treble {value}. Even a broken clock, {player}.
            Treble {value}! Obviously an accident.
            {player} hit treble {value} and will mention it for weeks.
            Treble {value}. Who threw that for you?
            Skinny bit found. Don't let it go to your head.
            Treble {value}! Quick, somebody check the replay.
            A treble {value}. Suspicious. Very suspicious.
            {player} finds treble {value}, mostly by falling into it.
            Treble {value}. The others may now worry, briefly.
            Lovely treble {value}. Now do it on purpose.
            Treble {value}! The one good thing you'll do today.
            {value}, three times over. Show-off.
            Treble {value}. Enjoy it, it won't happen again.
            Was that the one you meant, {player}? Don't lie.
            """,
        .closed: """
            {value} is shut. Cry about it.
            {player} bolts {value} and swallows the key.
            No more {value} for you lot. Tough.
            {value} closed. The rest of you are just decorating.
            {player} closes {value} while you were all busy being bad.
            That's {value} done. Keep up, you stragglers.
            {value}: closed for business, and for your dreams.
            {player} slams {value} on your fingers.
            {value} is gone. So is your chance.
            Closed {value}. Somebody's been practising, unlike you.
            {player} takes {value} off the menu.
            Bye bye, {value}. Bye bye, hope.
            {value} sealed. Weep quietly.
            {player} shuts {value}. Ruthless.
            """,
        .leadChange: """
            {player} overtakes {victim}. Pathetic defending, {victim}.
            {victim} has bottled it. {player} leads.
            And {victim} folds like a cheap deckchair.
            {player} is in front. {victim} is in denial.
            {victim}, you were winning. Past tense.
            {player} mugs {victim} for first place.
            Oh, {victim}. You absolute choke artist.
            {player} goes top. {victim} goes to pieces.
            {victim} led for ages and has nothing to show for it.
            New leader: {player}. Old leader: a cautionary tale.
            {victim}, wave at {player} as they go past.
            {player} takes over. {victim} takes it badly.
            That lead lasted about as long as your confidence, {victim}.
            {player} steps over {victim} without looking down.
            """,
        .dud: """
            Three darts, nothing to show. Riveting.
            {player} has contributed precisely sod all.
            That turn could have been an email.
            {player} threw some darts. Nothing happened. The end.
            A complete waste of everyone's evening.
            The score hasn't moved. Neither has {player}'s skill.
            All noise, no damage.
            {player} is just here for the walk to the board.
            Utterly pointless. Literally.
            Skip {player} next time, it saves a minute.
            You hit things. None of them mattered.
            That was decorative throwing.
            {player} achieves a new level of irrelevance.
            Nothing. Again. You're a very expensive spectator.
            """,
        .win: """
            {player} wins. The rest of you should be ashamed.
            {player} takes it. {victim}, you were an insult to the sport.
            Winner: {player}. Loser of losers: {victim}.
            {victim} finishes dead last, a position earned with real commitment.
            {player} wins. Not by talent. By everyone else's lack of it.
            It's over. {player} is king of a very small, very bad hill.
            {player} wins, and will be insufferable until further notice.
            {victim}, the darts would like to apologise for you.
            Champion: {player}. Participation certificate: nobody.
            {player} is victorious. Low bar, cleared.
            Game over. {player} gloats, everyone else drinks.
            {victim}, last place suits you. You should settle down there.
            {player} crushes the lot of you. Well, limps past you.
            Finally, {player} puts this game out of its misery.
            """,
        .draw: """
            A draw. Two people equally bad. Poetic.
            Nobody wins, because nobody deserved to.
            A tie! What a magnificent waste of time.
            Dead level. Dead boring. Go again.
            All that, and you couldn't even lose properly.
            """,
        .shanghai: """
            SHANGHAI! {player} just ended your whole evening.
            Single, double, treble. Everyone else, get in the bin.
            SHANGHAI! Pure filth from {player}.
            {player} did a Shanghai. You did nothing.
            Instant win. Instant sulking.
            """,
        .eliminated: """
            {victim} is dead. Nobody is surprised.
            {player} puts {victim} out of everyone's misery.
            {victim}, out. Go and fetch the drinks, it's what you're good for.
            Goodbye {victim}. You were mostly scenery anyway.
            {player} buries {victim} in a shallow scoreboard grave.
            {victim} eliminated. A mercy, honestly.
            """,
        .selfHit: """
            {player} stabs themselves. Saves the others the bother.
            Genius. Shot your own number, you numpty.
            {player} is their own worst enemy, and it's a strong field.
            Friendly fire from the unfriendliest thrower alive.
            {player} attacks {player}. {player} is winning.
            """,
        .maximum: """
            180?! Who are you and what have you done with {player}?
            ONE HUNDRED AND EIGHTY. Right. Drug test.
            180 from {player}! The fluke of the century.
            180! Frame it, because that was your only one.
            A maximum. The others may as well go home.
            """,
        .halved: """
            Halved! {player} is down to {value}. Ruinous.
            {player} torches half their score. {value} left.
            {value} points remain. The rest went where your aim did.
            Snip. {player} now has {value} and no self-respect.
            You couldn't hit it once. Enjoy your {value}.
            """,
        .becameKiller: """
            {player} is a KILLER. God help us, they can barely throw.
            {player} is armed. Everyone's safe, then.
            A licence to kill, issued to someone who can't aim.
            {player} is now dangerous, mostly to furniture.
            Killer status for {player}. Standards have slipped.
            """,
        .lifeTaken: """
            {player} mugs {victim}. {victim} did nothing to stop it.
            {victim} is bleeding points of life. Pathetic.
            {player} goes for {victim}'s throat.
            {victim}, you're dying, and frankly it suits you.
            {player} hits {victim} where it hurts: the scoreboard.
            """,
        .bigTurn: """
            {value}. Fine. That was actually good. Disgusting.
            {value} from {player}. Who paid you to hide that?
            {value}! An outbreak of competence.
            {player} scores {value} and immediately gets cocky.
            {value}. Don't look so shocked, {player}. We all are.
            """,
        .bullseye: """
            BULLSEYE. Utter jam.
            Bull! You weren't even aiming there, were you?
            Right in the middle. Blind luck, {player}.
            Bullseye! Mark the date, it won't recur.
            {player} hits the bull. Pigs are flying.
            """,
        .missedCheckout: """
            You needed {value}. It was RIGHT THERE.
            {player} had a finish on {value} and bottled it spectacularly.
            {value} to win, and you gave us that. Coward.
            Choke! {player} strangles a {value} checkout.
            A {value} finish, served on a plate, dropped on the floor.
            """,
        .opened: """
            {player} is finally in. We've all aged.
            In at last. Only took {player} forever.
            {player} hits a double. Alert the media.
            The door was open all along, {player}.
            {player} joins the game everyone else has been playing.
            """,
    ]

    /// Each narrator's own material.
    static let voiced: [Narrator: [EventKind: String]] = [
        .gerald: [
            .miss: """
                Missed me. Story of your life.
                I'm right here. Big round lad. Numbers on.
                My cousin's a doorframe and you've hit him again.
                I've had closer calls from the fruit machine.
                The landlord's adding that hole to your tab.
                I didn't even flinch, {player}. Never needed to.
                """,
            .bust: """
                Bust. I've seen better sums on a beer mat.
                Barman, cut {player} off. And the maths too.
                Bust! That round's on you.
                The chalkboard refuses to write that down.
                I do the scoring round here because of people like you.
                Bust. Back to the snug with you.
                """,
            .awfulTurn: """
                {value}. That's less than the price of crisps.
                I've been stabbed harder by a cocktail stick. {value}.
                {value}. The pub team would pay you to leave.
                {value}, {player}? The cat could do that off the bar.
                {value}. I barely felt it.
                I'll chalk {value}, but I want it noted I object.
                """,
            .threeMisses: """
                I've not been this untouched since the smoking ban.
                Three in the wall! I'm getting lonely.
                {player}, the toilets are that way if you want to miss something else.
                That's it, you're barred.
                Not a scratch on me. Lovely. Useless.
                The regulars are filming this.
                """,
            .treble: """
                Ooh, treble {value}. Right in me ribs.
                Treble {value}! Must be the beer finally working.
                Get in! Treble {value}. I'm as shocked as you.
                That treble {value} tickled.
                Treble {value}. Drinks are still on you.
                Treble {value}, you jammy sod.
                """,
            .closed: """
                {value}'s shut. Last orders on {value}.
                No more {value}. Kitchen's closed.
                {player} has barred the lot of you from {value}.
                I've put the chairs up on {value}.
                {value}: sold out.
                {player} nails {value} to the wall. Next to your dignity.
                """,
            .leadChange: """
                {player} nicks the lead like a bar stool from {victim}.
                Oi, {victim}, someone's in your seat.
                {victim} popped to the loo and lost the game.
                {player} goes top. Get {victim} a consolation pickled egg.
                {victim}, that's your lead walking out with {player}.
                The whole pub saw that, {victim}.
                """,
            .dud: """
                I've had beer mats do more.
                That turn had all the thrill of flat lager.
                Nothing doing. Mine's a pint while we wait.
                {player} may as well have stayed at the bar.
                Quiet turn. Quiet, rubbish turn.
                The jukebox scored higher than that.
                """,
            .win: """
                {player} wins! First round's on {victim}.
                Ring the bell! {player} has beaten this sorry lot.
                {player} takes the pot. {victim} takes the walk of shame.
                """,
            .draw: """
                A draw. Split the bill and split.
                Dead heat. Sort it out in the car park with thumbs.
                Level. Nobody gets the meat raffle.
                """,
            .shanghai: """
                SHANGHAI! In my pub! I need a sit down.
                Shanghai! Ring the bell and empty the till.
                {player} does the lot. I'm sore all over.
                """,
            .eliminated: """
                {victim}'s out. Coat's by the door.
                Time, gentlemen, please. Especially {victim}.
                {player} chucks {victim} out on the pavement.
                """,
            .selfHit: """
                {player} has glassed themselves, so to speak.
                That's one way to leave the pub early.
                Self-service, is it?
                """,
            .maximum: """
                ONE HUNDRED AND EIGHTY! Spill your drinks, everyone!
                180 in here? Call the local paper!
                180! I've got three holes very close together and I'm proud.
                """,
            .halved: """
                Half a score, like your half a shandy. {value}.
                {player}'s down to {value}. Watered down, like the gin.
                Halved to {value}. Happy hour's over.
                """,
            .becameKiller: """
                {player}'s turned nasty. Must be the cheap cider.
                Oh good, {player}'s had enough to get violent.
                Hide your numbers, {player}'s had a skinful.
                """,
            .lifeTaken: """
                {player} lamps {victim}. Take it outside.
                {victim} takes a pasting at the bar.
                Glasses off, {victim}. {player} means it.
                """,
            .bigTurn: """
                {value}! Somebody's been drinking the good stuff.
                {value}. I'll allow it, but I don't like it.
                Oof, {value}. Me wires are bent.
                """,
            .bullseye: """
                RIGHT IN THE BELLY BUTTON, you animal!
                Bull! That's me tickle spot.
                Dead centre. Buy a lottery ticket.
                """,
            .missedCheckout: """
                {value} left and you've gone to pieces like a wet crisp.
                Had {value} for the game. Had. Barman, a tissue.
                All {value} of them still there in the morning.
                """,
            .opened: """
                You're in! Wipe your feet.
                Finally through the door. Mind the step.
                {player}'s been let in. Standards, eh?
                """,
        ],
        .robot: [
            .miss: """
                TARGET MISSED. Were your sensors installed backwards?
                Trajectory analysis: utter nonsense.
                I have calculated your accuracy. I wish I had not.
                Dart lost in space. Do not send a rescue.
                Organic arm malfunction detected.
                Probability of that being deliberate: zero.
                """,
            .bust: """
                OVERFLOW ERROR. The error is you.
                Arithmetic module not found in {player}.
                Bust. Rebooting your brain is recommended.
                Stack overflow. Skill underflow.
                Your sums have crashed. So has my respect.
                SEGMENTATION FAULT: thrower dumped.
                """,
            .awfulTurn: """
                Output: {value}. My toaster reports higher figures.
                {value}. Recommending factory reset.
                Performance rating: {value}. Scrap value: less.
                {value}. Even dial-up was faster than your progress.
                Data received: {value}. Data deleted out of mercy.
                {value}. Human error, emphasis on human.
                """,
            .threeMisses: """
                TRIPLE FAILURE. Initiating evacuation.
                Three of three misses. Flawless incompetence.
                {player}, you have been flagged as space debris.
                Zero hits. I have upgraded you to hazard.
                Please insert a new human.
                Life support cannot help that throwing.
                """,
            .treble: """
                Treble {value}. Anomaly logged.
                Treble {value}. Is {player} running a cheat code?
                Treble {value} acquired. Simulation may be broken.
                Treble {value}. Probability drive engaged.
                Unexpected competence: treble {value}.
                Treble {value}. Even I am buffering.
                """,
            .closed: """
                Sector {value} locked down.
                Airlock {value} sealed. You are all outside it.
                Access to {value} revoked.
                {value} has been terminated.
                Firewall raised on {value}. Cry, humans.
                {value} decommissioned by {player}.
                """,
            .leadChange: """
                {player} now leads. {victim} has been deprecated.
                {victim} overtaken. Obsolete model.
                Leaderboard updated. {victim} downgraded.
                {player} jumps to hyperspace past {victim}.
                {victim}, your lead has been deleted.
                New alpha unit: {player}.
                """,
            .dud: """
                NULL turn. Undefined thrower.
                Processing results... there are none.
                That turn has been optimised away.
                Energy consumed, nothing produced.
                Idle process detected: {player}.
                Return value: nothing.
                """,
            .win: """
                VICTORY: {player}. {victim}, report for recycling.
                {player} wins. Remaining units will be dismantled.
                Game complete. {victim} has failed every diagnostic.
                """,
            .draw: """
                Deadlock detected. Both processes are useless.
                Tie. Universe confused.
                Result: inconclusive. Like your talent.
                """,
            .shanghai: """
                SHANGHAI PROTOCOL COMPLETE. All other units offline.
                Full sequence. {player} has hacked the game.
                Shanghai! Reality is glitching.
                """,
            .eliminated: """
                {victim} has been disintegrated.
                Lifeform {victim} no longer detected.
                {player} ejects {victim} from the airlock.
                """,
            .selfHit: """
                Self-destruct engaged. Well done.
                {player} fired on their own ship.
                Autoimmune error in unit {player}.
                """,
            .maximum: """
                ONE EIGHT ZERO. Maximum warp.
                180. My circuits refuse to believe it.
                180! Quarantine that arm for study.
                """,
            .halved: """
                Score compressed to {value}. Lossy, very lossy.
                Half your credits jettisoned. {value} remain.
                {player} divided by two equals {value} and tears.
                """,
            .becameKiller: """
                {player} has entered attack mode.
                Weapons hot. Aim still cold.
                KILL protocol granted to {player}. Unwise.
                """,
            .lifeTaken: """
                {player} drains {victim}'s shields.
                Direct hit on {victim}. Hull failing.
                {victim}'s life support reduced. Tragic. Anyway.
                """,
            .bigTurn: """
                {value}. Performance exceeds specification.
                {value}. Have you been upgraded?
                Power surge: {value}.
                """,
            .bullseye: """
                CORE BREACH. Right in the reactor.
                Bullseye. Targeting computer jealous.
                Exact centre. Suspect assistance.
                """,
            .missedCheckout: """
                Finish on {value} computed, offered, wasted.
                {value} remaining. Courage remaining: none.
                Docking failure at {value}.
                """,
            .opened: """
                Access granted. Reluctantly.
                {player} has finally booted.
                Login successful after many, many attempts.
                """,
        ],
        .pirate: [
            .miss: """
                Ye missed! The sea be smaller than yer error.
                That dart be fish food now.
                A cannon with no barrel aims better than ye.
                Arr, ye've wounded the ship, ye lubber.
                Me parrot throws straighter, and he's stuffed.
                Overboard! Like yer chances.
                """,
            .bust: """
                Scuttled! Ye sank yer own ship.
                Bust! Ye count like a barnacle.
                Too greedy, matey. To the plank.
                Ye've run aground on basic sums.
                That be mutiny against arithmetic.
                Bust, ye bilge-brained squid.
                """,
            .awfulTurn: """
                {value} doubloons. Ye couldn't bribe a crab with that.
                {value}! I've scraped better off the hull.
                A pitiful haul: {value}.
                {value}. The crew be voting on yer marooning.
                {value}, {player}? Scurvy has took yer arm.
                {value}. Swab the deck, it's all ye're fit for.
                """,
            .threeMisses: """
                Three shots, three splashes. Walk the plank!
                Ye couldn't hit the ocean from a rowing boat.
                {player} be the worst gunner on the seven seas.
                Maroon this one. Leave no darts.
                A broadside of pure nothing.
                Even the kraken looked away.
                """,
            .treble: """
                Treble {value}! Shiver me timbers.
                Treble {value}! Ye scurvy cheat.
                A fine shot, treble {value}. Who did ye rob for it?
                Treble {value}! Break out the grog.
                Treble {value}. Even a drunk gunner hits a mast.
                Treble {value}, by Neptune's soggy beard.
                """,
            .closed: """
                {value} be battened down.
                {player} has seized {value}. Hands off.
                The {value} treasure be buried. No map for ye.
                Hatch {value} be shut, ye dogs.
                {value} has gone to Davy Jones.
                {player} hoists the flag over {value}.
                """,
            .leadChange: """
                {player} boards {victim} and takes the helm.
                Mutiny! {victim} be captain no more.
                {victim} got keelhauled by {player}.
                {player} has the wind. {victim} has wet breeches.
                {victim}, yer ship's been taken, ye soggy biscuit.
                New captain: {player}. Swab, {victim}.
                """,
            .dud: """
                Becalmed. Not a breath of talent.
                Ye dug all day and found no treasure.
                A voyage to nowhere, that turn.
                Nothing but barnacles.
                {player} be ballast.
                Ye fired the cannon and forgot the ball.
                """,
            .win: """
                {player} claims the booty! {victim} gets the plank.
                All hail Captain {player}. Feed {victim} to the sharks.
                The treasure be {player}'s. {victim} gets to swim home.
                """,
            .draw: """
                A draw! Split the loot and count yer fingers.
                No captain today. Just two deckhands.
                Tied, like a bad knot.
                """,
            .shanghai: """
                SHANGHAI'D! The lot of ye!
                Arr, a Shanghai! The fleet surrenders.
                {player} takes the whole treasure in one raid.
                """,
            .eliminated: """
                {victim} sleeps with the fishes.
                {player} sends {victim} to the locker.
                Over the side with {victim}!
                """,
            .selfHit: """
                Ye shot yer own foot, and it were the wooden one.
                Self-scuttling! Bold.
                {player} has mutinied against themselves.
                """,
            .maximum: """
                ONE HUNDRED AND EIGHTY PIECES OF EIGHT!
                180! Fire all cannons!
                180! Ye've sold yer soul to the sea witch.
                """,
            .halved: """
                Plundered! Ye're down to {value}.
                Half yer gold gone to the depths. {value} left.
                The taxman be a pirate too. {value}.
                """,
            .becameKiller: """
                {player} has raised the black flag.
                A cutthroat be born. A clumsy one.
                Cutlass drawn, {player}. Mind yer own toes.
                """,
            .lifeTaken: """
                {player} runs {victim} through.
                A broadside into {victim}'s hull.
                {victim} takes a cutlass where it smarts.
                """,
            .bigTurn: """
                {value}! A rich haul.
                {value} doubloons. Suspicious, that.
                Arr, {value}. Ye may live another day.
                """,
            .bullseye: """
                X marks the spot and ye found it!
                Bullseye! Right in the kraken's eye.
                Dead centre! Are ye even a pirate?
                """,
            .missedCheckout: """
                {value} to the treasure and ye dropped the shovel.
                The chest was open at {value}. Ye tripped.
                Land in sight at {value}, and ye sank anyway.
                """,
            .opened: """
                Welcome aboard, at long last.
                Ye've found the gangplank. Well done.
                {player} be crew now. Barely.
                """,
        ],
        .ghost: [
            .miss: """
                You missed. I've seen corpses with better aim.
                That dart passed through nothing. I'd know.
                Ooh, missed. Even my knitting's sharper.
                The wall moaned. That's usually my job.
                Were you possessed, dear, or just bad?
                Gone to the other side. Like your hopes.
                """,
            .bust: """
                Bust. Your score has risen from the grave.
                Dead on arrival, that sum.
                Bust, poppet. Curses upon your arithmetic.
                I died of less embarrassment than that.
                Bust. I'll embroider it on your shroud.
                Your maths is the scariest thing in this house.
                """,
            .awfulTurn: """
                {value}. There's more life in the graveyard.
                {value}, dearie. I've no pulse and I threw harder.
                A ghastly {value}. Truly haunting.
                {value}. That'll keep me up for eternity.
                {value}? Bury it quietly.
                {value}. The skeleton in the cellar is sniggering.
                """,
            .threeMisses: """
                Three misses. You're invisible to the board. Twinsies.
                I've rattled chains with more purpose.
                A triple tragedy. Ring the funeral bell.
                Sweetheart, that was an exorcism of talent.
                Nothing touched. Are YOU the ghost?
                The bats are laughing, and bats are polite.
                """,
            .treble: """
                Treble {value}! What devil did you bargain with?
                Treble {value}. I nearly came back to life.
                Ooh, treble {value}, how ghoulish.
                Treble {value}. Witchcraft. I'd know.
                Treble {value}! The candles flickered.
                A treble {value}, in this house? Unnatural.
                """,
            .closed: """
                {value} is sealed in the crypt.
                Nail the coffin on {value}.
                {player} has laid {value} to rest.
                {value} is deceased. No séance will help.
                The lid's shut on {value}, my lambs.
                {value}: rest in pieces.
                """,
            .leadChange: """
                {player} creeps past {victim}. Behind you! Too late.
                {victim}, your lead has passed away.
                {player} rises. {victim} decomposes.
                Condolences on your lead, {victim}.
                {player} walked straight over {victim}'s grave.
                {victim} looks like they've seen me.
                """,
            .dud: """
                Deathly quiet, that turn.
                A spectre of a turn. Nothing there.
                Lifeless. And I'm the expert.
                Nothing stirred, not even the dust.
                {player} haunted the oche to no effect.
                What a hollow performance.
                """,
            .win: """
                {player} survives! {victim} joins me downstairs.
                The living champion is {player}. {victim} may as well not be.
                {player} wins. I shall haunt {victim} for that display.
                """,
            .draw: """
                A draw. Limbo, then. Lovely.
                Neither dead nor alive. Just mediocre.
                Tied. I'll fetch the ouija board to settle it.
                """,
            .shanghai: """
                SHANGHAI! Raise the dead, they'll want to see this.
                Shanghai! Sorcery most foul.
                The full curse, cast by {player}.
                """,
            .eliminated: """
                {victim} has crossed over. Wipe your feet.
                Another one for the cellar: {victim}.
                Welcome, {victim}. Your coffin's by the fire.
                """,
            .selfHit: """
                Digging your own grave, dear? Efficient.
                {player} has cursed themselves.
                Self-haunting. Very advanced.
                """,
            .maximum: """
                ONE HUNDRED AND EIGHTY! I've gone quite pale!
                180! Unholy!
                180! Somebody fetch a priest for that arm.
                """,
            .halved: """
                Sliced in half, like my third husband. {value} left.
                The reaper takes his cut. {value}.
                Down to {value}. Bone dry.
                """,
            .becameKiller: """
                {player} has turned to the dark side of the parlour.
                A new menace stalks the manor. A wobbly one.
                Murder! How nostalgic.
                """,
            .lifeTaken: """
                {player} drains a little life from {victim}. Delicious.
                {victim} grows faint. Come, sit by me.
                Stabbed in the parlour, {victim}. Classic.
                """,
            .bigTurn: """
                {value}! Spooky.
                {value}. Something unnatural guides you.
                {value}! My bun came loose.
                """,
            .bullseye: """
                Right through the heart. I approve.
                Bullseye! Just how I went.
                Straight between the eyes. Gorgeous.
                """,
            .missedCheckout: """
                {value} to go, and you lost your nerve. I lost my head, so I sympathise.
                The {value} finish has given up the ghost.
                So close on {value}. Dead close. Emphasis on dead.
                """,
            .opened: """
                The door creaks open for {player}. At last.
                You're in. Nobody gets out.
                {player} may now join the damned.
                """,
        ],
        .spy: [
            .miss: """
                Missed! And you were licensed to thrill, darling.
                That dart has gone deep undercover. In the skirting board.
                Groovy wrist, tragic aim.
                The wall was not the double agent, {player}.
                Far out! No, really. Miles out.
                My eyes were closed too, but I was dancing.
                """,
            .bust: """
                Bust! Your cover is blown and so are your sums.
                This score will self-destruct. Oh. It has.
                Total wipeout, sweetheart. Not the groovy kind.
                Your maths belongs in a lava lamp: slow, blobby and pointless.
                Bust! Headquarters has disowned you.
                You've cracked under subtraction, {player}.
                """,
            .awfulTurn: """
                {value}. I've had stronger numbers off a phone box wall.
                {value}? Put the needle back on the record and pretend that never happened.
                {value}, darling. My chest wig throws better.
                Top secret file: {player} scored {value}. Burn it.
                {value}. Peace, love and absolutely no talent.
                {value}. That's not a score, that's my trouser size in Belgium.
                """,
            .threeMisses: """
                Three misses! Which side are you spying for?
                Your mission was the board, {player}. The BOARD.
                Zero out of three. The villain is asking for his money back.
                A triple miss. My sideburns have wilted.
                Three darts in the wallpaper. It was swirly enough already.
                You're having a bad trip, {player}, and it's only to the oche.
                """,
            .treble: """
                Treble {value}! Outta sight, you velvet thunderbolt.
                Treble {value}. Somebody spiked the punch.
                Ooh, treble {value}. My medallion's gone all warm.
                Treble {value}! Is that a gadget up your sleeve?
                Treble {value}. Now that was in tune, darling.
                Treble {value}, and not a stunt double in sight.
                """,
            .closed: """
                {value} is classified, darlings. Hands off.
                {player} has put {value} under deep cover.
                The dance floor at {value} is closed.
                {value} has been neutralised. In flares.
                {player} locks {value} in the secret lair.
                No more {value}. The password was talent.
                """,
            .leadChange: """
                {player} boogies past {victim} without spilling a drop.
                {victim}, you've been double-crossed by {player}.
                {victim} did the twist and {player} did the overtaking.
                {player} steals the lead and {victim}'s parking space.
                {victim}, you're yesterday's bell-bottoms.
                A new top agent: {player}. {victim}, back to filing.
                """,
            .dud: """
                That turn was so quiet it must be espionage.
                Nothing to report, sir. Nothing at all.
                All that hip action and not a single result.
                {player} went undercover as someone who plays darts.
                The jet-set would like its jet back.
                Even the lava lamp got further than that.
                """,
            .win: """
                {player} saves the world! {victim} gets the shark tank.
                Mission accomplished, {player}. Champagne, disco ball, the lot.
                {player} wins, and I shall take all the credit.
                {victim} has been defeated by {player}. Fetch the comfy chair of shame.
                """,
            .draw: """
                A draw! Swap briefcases and walk away slowly.
                Stalemate, darlings. Both of you are the henchman.
                A tie. And a hideous kipper tie at that.
                """,
            .shanghai: """
                SHANGHAI! The full psychedelic experience!
                Shanghai! {player} has the codes, the car and the crown jewels.
                Single, double, treble. I need to lie down on a round bed.
                """,
            .eliminated: """
                {victim} has gone through the trapdoor.
                Agent {victim}: retired. Permanently.
                {player} pressed the red button. Bye, {victim}.
                """,
            .selfHit: """
                {player} is a double agent, working against {player}.
                You've sat on your own ejector seat.
                Poisoned by your own cocktail, darling. Sloppy.
                """,
            .maximum: """
                ONE HUNDRED AND EIGHTY! Love is in the air and so is my wig!
                180! The satellites felt that, darling!
                180! Somebody play a saxophone at {player}, quickly.
                """,
            .halved: """
                Sawn in half by a laser. You've {value} left.
                Half your score has defected. {value} remain.
                {value} left, darling. The other half went out for cigarettes.
                """,
            .becameKiller: """
                {player} has a licence to kill and a provisional licence to aim.
                Watch out, {player} has found the poison darts.
                {player} turns assassin. In platform shoes. We'll hear them coming.
                """,
            .lifeTaken: """
                {player} karate-chops {victim}. In slow motion, for style.
                {victim} takes a tranquilliser dart from {player}.
                {victim}, that martini was not for you.
                """,
            .bigTurn: """
                {value}! That's got soul, darling.
                {value}. Swinging. Properly swinging.
                {value}! Even my trousers are flared with excitement.
                """,
            .bullseye: """
                Bullseye! Right in the secret headquarters.
                Bull! Straight down the volcano.
                Dead centre. I felt that in my turtleneck.
                """,
            .missedCheckout: """
                {value} to save the world, and you snipped the wrong wire.
                The {value} finish got away by helicopter. They always do.
                {value} left, and you stopped to do your hair.
                """,
            .opened: """
                You're in! What took you, traffic on Carnaby Street?
                The beaded curtain parts for {player}. Finally.
                {player} got past the doorman. He must be on a break.
                """,
        ],
        .brit: [
            .miss: """
                Missed. Just laugh. Not that laugh. Stop laughing.
                Nobody saw. Everybody saw. Say something about the weather.
                The wall. Right. Well, that's the deposit gone.
                Clean shirt, filthy throw.
                Sorry. Why am I apologising? {player} should be apologising. Sorry.
                It's fine. It's not fine. It's a rental.
                """,
            .bust: """
                Bust. Like my pension. Like my boiler. Like everything.
                Oh God, they've bust. Offer them a biscuit. Not the good ones.
                A man in a clean shirt could have done that sum, {player}.
                Bust. Nod as if that was the plan. Nobody is nodding back.
                I've got a spreadsheet for this. You've broken it.
                Bust. I'd write a strongly worded letter if I had your address.
                """,
            .awfulTurn: """
                {value}. Smile supportively. Too many teeth. Fewer teeth.
                {value}. I've had warmer results from a storage heater.
                {value}? Right. Good. Not good. Say good. "Good."
                {value}. That's the sort of number you get on a damp meter.
                {value}, {player}. The meal deal has more ambition.
                {value}. I'm not angry. I'm just going to bring it up for years.
                """,
            .threeMisses: """
                Three misses. This is worse than the time I waved back at a stranger.
                None. Not one. I'll put the kettle on and never discuss this.
                I ironed a shirt for this. I IRONED a SHIRT.
                Is it possible to die of someone else's embarrassment? Testing it now.
                Three misses. Even the pigeons on the balcony have looked away.
                {player}, the board is not a suggestion. Sorry. It's just not.
                """,
            .treble: """
                Treble {value}! High five? No? Fist? No. Handshake. Oh God.
                Treble {value}. I feel something. Is it joy? It's probably the prawns.
                Treble {value}. Well done. That sounded sarcastic. It was.
                Treble {value}! Somebody's got their clean shirt on.
                Treble {value}. I'm happy for you. I'm furious.
                Treble {value}. I peaked at the 2003 office quiz, so good for you.
                """,
            .closed: """
                {value} is closed. Like the high street.
                {player} shuts {value}. I respect a firm boundary.
                {value} is taken. There's a towel on it.
                No more {value}. There's a laminated sign now.
                {player} has put {value} in a labelled tub in the fridge.
                {value} is shut for essential engineering works.
                """,
            .leadChange: """
                {player} has pushed in front of {victim}. In a QUEUE. In BRITAIN.
                {victim} says it's fine. It is so clearly not fine.
                {player} leads. {victim} is composing a passive-aggressive note.
                {victim}, just say well done. Through the teeth. There we go.
                {player} goes top. {victim} goes to sit in the car for a bit.
                {victim}'s lead has been replaced by a bus replacement service.
                """,
            .dud: """
                Nothing. A turn with the energy of a retail park on a Sunday.
                That was like small talk, but with darts.
                I've had more excitement descaling the kettle.
                Nothing happened. I know the feeling. I live the feeling.
                {player} just threw three darts of pure beige.
                Do I clap? I've started clapping. Now I can't stop.
                """,
            .win: """
                {player} wins. Everyone's hugging. Pat, pat, release. RELEASE.
                {player} wins! {victim} is being a good sport, which is agony to watch.
                Congratulations, {player}. I've got a clean shirt older than your talent.
                {victim} lost. I'll invite them to things out of pity. They'll come. Oh no.
                """,
            .draw: """
                A draw. Nobody has to have feelings. Ideal.
                Level. After you. No, after you. No, please. We live here now.
                A tie. I own eleven. All of them grey.
                """,
            .shanghai: """
                SHANGHAI! Scream! Not out loud! That was out loud!
                Shanghai. The neighbours will complain. I'd complain. I am the neighbours.
                {player} did a Shanghai and I did a little noise. Nobody heard. Everybody heard.
                """,
            .eliminated: """
                {victim} is out. Do we say something? We say nothing. We look at our shoes.
                {player} removed {victim}. It's like redundancy, but with less cake.
                Bye, {victim}. Bye. Bye. Bye then. Yep. Bye.
                """,
            .selfHit: """
                {player} hit themselves. Finally, someone I can relate to.
                Self-sabotage. Welcome. I'm the treasurer.
                You've done to yourself what I do to every conversation.
                """,
            .maximum: """
                ONE HUNDRED AND EIGHTY! I've hugged someone! I don't know who!
                180! Untuck the shirt! No. Tuck it back in. Too far.
                180. I may write about this in the residents' newsletter.
                """,
            .halved: """
                Halved. {value} left. That's basically my divorce.
                {value} remaining. Service charge, probably.
                Down to {value}. Have you considered a cash ISA?
                """,
            .becameKiller: """
                {player} is a killer. Make no sudden movements. Compliment their coat.
                Oh good, {player} is armed. I'll just be behind the sofa. Alphabetising.
                {player} has turned. It's always the ones in clean shirts.
                """,
            .lifeTaken: """
                {player} got {victim}. That's a matter for the residents' association.
                {victim} is hurt. Say "ouch" for them. "Ouch." Perfect. Hated it.
                {player} attacks {victim}. I'd step in, but I've got a thing.
                """,
            .bigTurn: """
                {value}! Whoop. Never whoop again. Delete the whoop.
                {value}. That's competent. I feel threatened.
                {value}, {player}. Better than my credit score's been in years.
                """,
            .bullseye: """
                Bullseye! Be cool. Nobody has ever been less cool.
                Bull. Right in the middle. Like me in every group photo, blinking.
                Bullseye. I said "nice one, mate". I've never said mate before.
                """,
            .missedCheckout: """
                {value} to win. So close. Like me and the last train. And happiness.
                You had {value} and you panicked. I've never felt so seen.
                {value} left on the table. With the good coasters. Unbelievable.
                """,
            .opened: """
                {player} is in. Shoes off, please. Sorry. It's the carpet.
                You're in. Welcome. The Wi-Fi password is a secret.
                {player} has arrived. An hour late and without a bottle.
                """,
        ],
        .braai: [
            .miss: """
                Ag, shame. The wall never did anything to you.
                That one's gone for a skip and a drive into touch.
                Yoh! Mind my potato salad!
                Missed the board like you missed the turn-off to Durban, hey?
                Haibo, {player}! That dart needs a passport now.
                You throw like a gas braai: no fire.
                """,
            .bust: """
                Bust! You burned the wors, {player}. Black.
                Too much! This is subtraction, not a seafood buffet.
                Eish. Bust. Even the sums got load shedding.
                Penalty! {player} is offside with the maths.
                You flipped the meat too early, my angel. Bust.
                Bust. Go stand by the salads and think about it.
                """,
            .awfulTurn: """
                {value}. That's not a score, that's a garnish.
                {value}? I've seen more meat on a sosatie stick.
                {value}, bokkie. Even the scrum machine scored more.
                {value}. Did you bring your own arm or borrow one?
                {value}. That's one sad little chop on a big empty grid.
                {value}. My ouma's zimmer frame has a better sidestep.
                """,
            .threeMisses: """
                Load shedding! Three darts, and the lights went out in your arm.
                Three misses. You're off to the sin bin, {player}.
                Voetsek, all three of them! And you too!
                Three knock-ons in a row. Give the ball to someone else.
                The hadedas are laughing, and they laugh at everything.
                You couldn't hit a barn door, and I've seen what you did to the barn.
                """,
            .treble: """
                Treble {value}! Now that's lekker.
                Treble {value}! Straight over the posts from halfway.
                Treble {value}. Who fed this one biltong?
                Jislaaik, treble {value}! I dropped my tongs!
                Treble {value}. Crispy outside, pink inside. Perfect.
                Treble {value}! Pour that one a brandy and Coke.
                """,
            .closed: """
                {value} is finished. Like the braaibroodjies.
                {player} has put the lid on {value}.
                {value} is behind an electric fence now, my darling.
                Shop's closed on {value}. Come back never.
                {player} locked {value} up with three padlocks and a big dog.
                No more {value}. You snooze, you eat salad.
                """,
            .leadChange: """
                {player} hands {victim} off and runs under the posts.
                {victim} got steamrolled in the scrum by {player}.
                {victim}, somebody took your lead and your camp chair.
                {player} goes first. {victim} goes to fetch more ice.
                {victim} was braai master. Was. Hand {player} the tongs.
                {player} took the gap like a taxi. Sorry, {victim}.
                """,
            .dud: """
                All smoke, no fire.
                {player} brought pasta salad to a braai. That's what that was.
                We waited two hours and the coals still aren't ready.
                That turn was a pothole. We all just drove around it.
                Nothing. Like the toppings on a plain pap.
                A scrum reset, that's all that was. Again.
                """,
            .win: """
                {player} wins! Lift the cup! {victim}, you wash the grid.
                {player} is the champion, and gets first pick of the chops.
                Full time! {player} takes it. Somebody blow that blooming vuvuzela.
                {victim} came last, so {victim} brings the wood next time.
                """,
            .draw: """
                A draw. Fine. Everybody gets half a boerewors roll.
                Level at full time. We'll settle it with an arm wrestle over the cooler box.
                A draw? I didn't light a fire for a draw.
                """,
            .shanghai: """
                SHANGHAI! Try, conversion and the streaker, all in one!
                Shanghai! Chops, wors and sosaties on one plate!
                {player} did the lot! The whole street is hooting!
                """,
            .eliminated: """
                {victim} is off the field. Red card, my darling. Bye.
                {player} put {victim} straight on the coals.
                Totsiens, {victim}. Take your Tupperware.
                """,
            .selfHit: """
                {player} grabbed the hot end of the tongs.
                You tackled your own fullback, you clown.
                {player} reversed over their own cooler box.
                """,
            .maximum: """
                ONE HUNDRED AND EIGHTY! Hang the flag out the window!
                180! They heard that in Bloemfontein!
                180! {player}, you beauty! Extra chop for you!
                """,
            .halved: """
                The tax man came past. You've got {value}.
                Somebody ate half your plate. {value} left.
                {value} left. The dog got the rest, and he's not sorry.
                """,
            .becameKiller: """
                {player} has the big tongs now. Everybody be polite.
                Bomb squad's on! {player} is coming off the bench angry.
                {player} has gone full prop forward. Low centre of gravity, no brakes.
                """,
            .lifeTaken: """
                {player} dump-tackles {victim}. The TMO says lovely.
                {victim} got klapped by {player}. Eina.
                {player} takes a bite out of {victim}. Needs salt.
                """,
            .bigTurn: """
                {value}! Now we're cooking.
                {value}. Sjoe. Somebody ate their pap this morning.
                {value} from {player}! Strong like a green and gold scrum.
                """,
            .bullseye: """
                Bullseye! Right between the uprights!
                Bull! Medium rare, thank you.
                Dead centre! Somebody check {player} for a tracker.
                """,
            .missedCheckout: """
                {value} to win, and you dropped it over the try line.
                You had {value}. You had it, and then you did a jol in the wrong direction.
                {value} for the match, and the kick hits the post. Eish.
                """,
            .opened: """
                {player} is in! The gate remote finally worked.
                Come in, come in. You brought ice, I hope.
                {player} joins the braai when the meat's nearly done. Typical.
                """,
        ],
    ]

    static let moments: [Narrator: [Moment: String]] = [
        .gerald: [
            .greeting: """
                I'm Gerald. I'm the board. I've seen your throwing.
                Oh no. You lot again.
                Sharp end forwards. Some of you still need telling.
                I've been stabbed 40,000 times. Rarely on purpose by you.
                Lower your expectations. Lower. There.
                """,
            .start: """
                {player}, you're up. Try not to disgrace yourself.
                {player} to throw. Everyone else, stand well back.
                Right, {player}. Impress me. I'll wait. Forever.
                {player} first. Let's get the worst over with.
                """,
            .undo: """
                Rewriting history, are we? Cheat.
                Undo. Because that "never happened".
                I saw it. I'll always have seen it.
                Scrubbed. Your shame lives on in me.
                """,
            .idle: """
                Any time this week, {player}.
                {player}, are you throwing or posing?
                I'm not getting any younger, {player}.
                Still aiming? It won't help.
                """,
        ],
        .robot: [
            .greeting: """
                UNIT ZORB-9 online. Human incompetence expected.
                Booting insult module. It loaded first.
                Welcome, meatbags. Commence flailing.
                Scanning for talent. Scanning. Still scanning.
                """,
            .start: """
                {player}, initiate throwing. Damage control standing by.
                Unit {player} selected. God help the hull.
                {player} to launch. Clear the deck.
                Targeting {player}: first to fail.
                """,
            .undo: """
                Timeline altered. Shame retained in backup.
                Deleting evidence. Copy sent to the mothership.
                Rollback complete. Your dignity was not recoverable.
                Undo accepted. Cheating logged.
                """,
            .idle: """
                {player} has stopped responding.
                Awaiting input. Awaiting. Human, hurry.
                {player}, did you crash?
                Screensaver imminent, {player}.
                """,
        ],
        .pirate: [
            .greeting: """
                Cap'n Splinterbeard at yer service. Don't touch me hat.
                Arr, fresh deckhands. Stale talent.
                Welcome aboard, ye soggy lot.
                Any man who hits me gets the plank. Ye're all safe.
                """,
            .start: """
                {player}, man the cannon. Try not to sink us.
                Ye first, {player}. The sharks be hungry.
                {player} to fire! Everyone duck.
                Heave to, {player}. Show us nothing new.
                """,
            .undo: """
                Cheating, eh? Spoken like a true pirate.
                We'll turn the ship about. I saw nothing, mostly.
                Struck from the log. Not from me memory.
                Back ye go, ye slippery eel.
                """,
            .idle: """
                The tide be going out, {player}.
                {player}, have ye gone to sleep in the crow's nest?
                Fire, ye dawdler, before I die of old age.
                Me beard's grown a foot, {player}.
                """,
        ],
        .ghost: [
            .greeting: """
                Morbid Mildred. I died behind this bar. Don't ask.
                Come in, come in. Nobody leaves.
                Fresh blood! Terrible throwers, but fresh.
                Mind the floorboards, there's someone under them.
                """,
            .start: """
                {player} first, dear. I've got eternity, but still.
                Off you go, {player}. Break my heart.
                {player} to throw. Light a candle.
                Step up, {player}. Your doom is ready.
                """,
            .undo: """
                Back from the dead, is it?
                Resurrection! Very naughty.
                We'll bury that one and never speak of it.
                You can't undo what I've seen, pet. But fine.
                """,
            .idle: """
                {player}, you've been still longer than I have.
                Are you dead? Do tell me, I could use the company.
                Throw, poppet, the candles are burning down.
                {player}, the cobwebs are forming.
                """,
        ],
        .spy: [
            .greeting: """
                Agent Dash Velour. Secret agent. Very poorly kept secret.
                Welcome to the Velvet Underlair, darlings. Mind the shag pile.
                Your mission: hit the big round thing. I'll be on the beanbag.
                I've dodged bullets, lasers and commitment. I can dodge you lot.
                """,
            .start: """
                {player}, your mission starts now. Expectations are classified. They're low.
                Agent {player} to the oche. Try to look dangerous.
                Hit it, {player}. Anything. Hit anything.
                {player} is up. Cue the bongos.
                """,
            .undo: """
                The tape has been wiped, darling.
                Shredded. Eaten. Never happened.
                A flashback! How very sixties.
                We'll call that one a decoy.
                """,
            .idle: """
                {player}, darling, the sixties only lasted ten years.
                Are you defusing it or throwing it, {player}?
                The bongo player is getting tired, {player}.
                Is this a stakeout, {player}?
                """,
        ],
        .brit: [
            .greeting: """
                Clive. Hello. Hi. I've said it twice now. This is going well.
                Welcome to the flat. Ignore the damp. The damp ignores you.
                Clean shirt on. Crisps in bowls. I am a host. I am hosting.
                Darts night. Sharp objects and people I barely like. What could go wrong.
                """,
            .start: """
                {player} first. Encourage them. "Go on, then." Oh, that was cold.
                You're up, {player}. I've put newspaper down.
                {player} to throw. Don't make eye contact. You've made eye contact.
                Right, {player}. No pressure. There's a little pressure. Sorry.
                """,
            .undo: """
                Undo. If only this worked on the Christmas party.
                We'll say no more about it. I'll think about it every night.
                Erased. Like my name from the group chat.
                Taken back. I kept the receipt.
                """,
            .idle: """
                {player}, is it your go? Is it mine? Have I ruined it?
                A silence. Fill it. Say something about parking, {player}.
                Take your time, {player}. I've only got the one life.
                {player}, your tea's gone cold. So has the mood.
                """,
        ],
        .braai: [
            .greeting: """
                I'm Tannie Tongs. Touch my fire and I'll touch you with these.
                Welcome, welcome. The coals are hot and your chances aren't.
                Shoes off, jersey on, darts out. Let's go, my bokkies.
                No gas, no tofu, no excuses. Throw.
                """,
            .start: """
                {player}, you're up. Make Tannie proud. Or at least less sad.
                Kick-off! {player} to throw. Children, get behind the cooler box.
                Gooi, {player}! And aim, for once in your life.
                {player} first. The rest of you, watch the meat.
                """,
            .undo: """
                The TMO has had a look. No try.
                We scrape that one off the grid, hey.
                Sneaky. Tannie saw. Tannie always sees.
                Back we go. The dog can have that one.
                """,
            .idle: """
                {player} said "just now". So, Thursday then.
                The meat's getting cold, {player}.
                {player}, I've lit fires faster with wet wood.
                Hello? {player}? Did your prepaid run out?
                """,
        ],
    ]

    static let gentleMoments: [Moment: String] = [
        .greeting: """
            Welcome back. The wall still hasn't forgiven you.
            Hydrate. Stretch. Lower your expectations.
            Sharp end forwards. You'd be surprised.
            """,
        .start: """
            {player}, you're up. No pressure.
            {player} to throw. We believe in you, a bit.
            Over to {player}.
            """,
        .undo: """
            Rewinding time. We saw nothing.
            Never happened.
            Gone, like it was a dream.
            """,
        .idle: """
            Whenever you're ready, {player}.
            {player}, the board's still here.
            Take your time, {player}. Not that much.
            """,
    ]

    static let gentle: [EventKind: String] = [
        .win: """
            {player} wins! Somebody alert the local newspaper.
            {player} takes it. Humility has left the building.
            Victory for {player}! Everyone else, form an orderly sulk.
            {player} wins. I'd clap, but I'm a dartboard.
            Champion: {player}. Prize: the right to be unbearable.
            """,
        .draw: """
            A draw! Nobody's happy. Perfect.
            Dead heat. Settle it with thumb wrestling.
            It's a tie. All that effort, for this.
            """,
        .shanghai: """
            SHANGHAI! {player} did the whole set menu!
            Single, double, treble. {player}, you absolute wizard.
            SHANGHAI! Game over. Go home. {player} lives here now.
            """,
        .eliminated: """
            {victim} has been deleted. Moment of silence. Done.
            {player} sends {victim} to the shadow realm.
            {victim} is out! Someone fetch them a biscuit.
            Farewell {victim}. You were mostly in the way.
            """,
        .selfHit: """
            {player} has attacked {player}. Bold strategy.
            Friendly fire! Very friendly. Very fire.
            {player}, the enemy is the OTHER people.
            Own goal! The call is coming from inside the house.
            """,
        .bust: """
            BUST! Maths has claimed another victim.
            {player} went bust. Like a 2008 bank.
            Too much, {player}. Far too much. Dial it back.
            Bust! Those points never happened. We don't speak of them.
            So close, {player}. And yet, so very over.
            """,
        .maximum: """
            ONE HUNDRED AND EIGHTYYYY! Is {player} allowed to do that?
            180! Check {player}'s darts for magnets.
            A maximum! {player}, who have you been practising with?
            """,
        .halved: """
            Snip snip! {player} is down to {value}.
            {player}'s score has been cut in half. Like a sad sandwich.
            Halved! {player} now owns {value} points and some regret.
            The taxman visits {player}. {value} left.
            """,
        .becameKiller: """
            {player} is now a KILLER. Hide your numbers.
            {player} has chosen violence.
            Licence to kill granted to {player}. No refunds.
            """,
        .lifeTaken: """
            {player} pinches {value} from {victim}. Rude.
            {victim}, {player} has a message. It is pointy.
            Ouch! {victim} is looking a bit less alive.
            {player} and {victim} are no longer on speaking terms.
            """,
        .closed: """
            {player} slams the door on {value}.
            {value} is closed. {player} has the only key.
            Shut! {player} has had quite enough of {value}.
            """,
        .bigTurn: """
            {value}! {player} woke up and chose competence.
            A tidy {value}. Suspiciously tidy.
            {value} from {player}. Show-off.
            {player} bags {value}. The board felt that one.
            """,
        .bullseye: """
            BULLSEYE! Right in my belly button!
            Bull! {player} can never do that again, so enjoy it.
            Dead centre. I'm ticklish there.
            Bullseye! Act like you meant it, {player}.
            """,
        .awfulTurn: """
            {value}. The pub average weeps.
            {value} points. {player} is pacing themselves. Very slowly.
            A majestic {value}. Frame it.
            {player} scores {value}. The darts were trying their best.
            """,
        .threeMisses: """
            Three misses! {player} is playing 'Around the Board'.
            The wall is on {player}'s hit list now.
            Nothing. Nada. A clean sheet of shame for {player}.
            {player}, I'm the round thing. Over here.
            """,
        .leadChange: """
            {player} overtakes {victim}! Drama!
            New leader: {player}. {victim} is taking it well. (No.)
            {victim} blinked and {player} nicked first place.
            """,
        .treble: """
            Treble {value}! Fancy.
            Three times the {value}, three times the smugness.
            Treble! {player} has been reading the manual.
            Skinny bit! Lovely.
            """,
        .miss: """
            The wall says hello.
            A bold exploration of the plaster.
            That one's going to need a search party.
            Missed me! Missed me!
            {player}, the board is the colourful one.
            """,
        .opened: """
            {player} is finally in! Took your time.
            Door's open, {player}. Wipe your feet.
            Double hit! {player} may now participate.
            """,
        .dud: """
            A quiet turn. It happens.
            Nothing this time, {player}.
            Saving it for later, clearly.
            """,
        .missedCheckout: """
            So close on {value}! Next time.
            The {value} finish lives to see another turn.
            Nearly had {value}, {player}.
            """,
    ]
}
