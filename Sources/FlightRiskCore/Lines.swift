/// What a host says on screen while somebody dawdles. Nobody reads these out, so they can use a name.
enum Lines {
    static let idle: [Narrator: String] = [
        .gerald: """
            Any time this week, {player}.
            {player}, are you throwing or posing?
            I'm not getting any younger, {player}.
            Still aiming? It won't help.
            """,
        .robot: """
            {player} has stopped responding.
            Awaiting input. Awaiting. Human, hurry.
            {player}, did you crash?
            Screensaver imminent, {player}.
            """,
        .pirate: """
            The tide be going out, {player}.
            {player}, have you gone to sleep in the crow's nest?
            Fire, you dawdler, before I die of old age.
            Me beard's grown a foot, {player}.
            """,
        .ghost: """
            {player}, you've been still longer than I have.
            Are you dead? Do tell me, I could use the company.
            Throw, poppet, the candles are burning down.
            {player}, the cobwebs are forming.
            """,
        .spy: """
            {player}, darling, the sixties only lasted ten years.
            Are you defusing it or throwing it, {player}?
            The bongo player is getting tired, {player}.
            Is this a stakeout, {player}?
            """,
        .brit: """
            {player}, is it your go? Is it mine? Have I ruined it?
            A silence. Fill it. Say something about parking, {player}.
            Take your time, {player}. I've only got the one life.
            {player}, your tea's gone cold. So has the mood.
            """,
        .braai: """
            {player} said "just now". So, Thursday then.
            The meat's getting cold, {player}.
            {player}, I've lit fires faster with wet wood.
            Hello? {player}? Did your prepaid run out?
            """,
        .bimmer: """
            {player}, the robot's green. GO.
            {player}, I'm burning petrol here, bru.
            Hello? {player}? Did you stall?
            I've done a full service faster than this, {player}.
            """,
    ]

    static let gentleIdle = """
        Whenever you're ready, {player}.
        {player}, the board's still here.
        Take your time, {player}. Not that much.
        """
}
