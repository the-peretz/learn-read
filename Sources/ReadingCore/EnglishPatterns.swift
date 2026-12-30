import Foundation

/// Only the reviewed answer fills the slot. Distractors are pictures, never
/// substitutions for generating sentences. Agreement stays in the frame.
public struct EnglishPattern: Sendable {
    public let id: String
    public let world: String
    public let structure: String
    public let english: String
    public let hebrew: String
    public let answer: String
    public let choices: [String]

    public var prompt: EnglishPrompt {
        EnglishPrompt(target: .init(id, .sentence), world: world, cue: english,
                      hint: hebrew, answer: answer, choices: choices)
    }

    public var connectors: [String] {
        english.lowercased().split { !$0.isLetter }.map(String.init).filter(EnglishCatalog.connectors.contains)
    }

    public var difficulty: Int { EnglishCatalog.stage(world) }
}

extension EnglishCatalog {
    public static func stage(_ world: String) -> Int {
        (worldIDs.firstIndex(of: world) ?? 0) / 4 + 1
    }

    public static let connectors: Set<String> = [
        "a", "an", "the", "and", "or", "but", "if", "when", "because", "while",
        "with", "without", "for", "from", "to", "at", "of", "by", "in", "on",
        "under", "above", "beside", "behind", "between", "before", "after", "into"
    ]

    static let patternsByWord: [String: [String]] = {
        var index: [String: [String]] = [:]
        for pattern in patterns {
            let tokens = pattern.english.lowercased().split { !$0.isLetter }.map(String.init)
            for token in Set(tokens + [pattern.answer]) where word(token) != nil {
                index[token, default: []].append(pattern.id)
            }
        }
        return index
    }()

    // ID | single-slot frame | Hebrew hint | answer followed by alternatives.
    public static let patterns: [EnglishPattern] = {
        var world = ""
        var result: [EnglishPattern] = []
        for row in frames.split(separator: "\n") {
            if row.first == "#" {
                world = String(row.dropFirst())
                continue
            }
            let fields = row.split(separator: "|").map(String.init)
            precondition(fields.count == 4, "Malformed pattern: \(row)")
            var choices = fields[3].split(separator: " ").map(String.init)
            let answer = choices[0]
            let english = fields[1].replacingOccurrences(of: "_", with: answer)
            choices.swapAt(0, fields[0].utf8.reduce(0) { ($0 + Int($1)) % 3 })
            result.append(EnglishPattern(id: fields[0], world: world, structure: fields[1],
                                         english: english, hebrew: fields[2], answer: answer, choices: choices))
        }
        return result
    }()

    private static let frames = """
#abc
point-to|Point to the _.|הצביעו על הפעמון.|bell key box
this-is|This is an _.|זאת מעטפה.|envelope flag candle
starts-with|The word _ starts with B.|המילה כדור באנגלית מתחילה באות בי.|ball dog cat
look-at|Look at my _!|הביטו בכוכב שלי!|star heart ring
show-me|Show me a _.|הראו לי מנורה.|lamp drum box
find|Can you find the _?|תוכלו למצוא את הכובע?|hat sock umbrella
listen-for|Listen for the word _.|הקשיבו למילה תוף.|drum bell violin
#rainbow
favorite|My favorite color is _.|הצבע האהוב עליי הוא סגול.|purple pink yellow
color-it|Paint the boat _.|צבעו את הסירה בכחול.|blue green red
which-one|Which one is _?|איזה מהם צהוב?|yellow orange purple
choose-not|Choose a _, not a square.|בחרו משולש ולא ריבוע.|triangle square circle
looks-like|It looks like a _.|זה נראה כמו לב.|heart star diamond
want-color|I want the _ one.|אני רוצה את האדום.|red blue yellow
make-it|Let's make it _.|בואו נעשה אותו ירוק.|green pink brown
#numbers
count-to|Count to _.|ספרו עד עשר.|ten five four
quantity|I have _ apples.|יש לי שלושה תפוחים.|three four two
only|There is only _ left.|נשאר רק אחד.|one two five
need-more|We need _ more.|אנחנו צריכים עוד שישה.|six seven three
comes-after|Which number comes after four?|איזה מספר בא אחרי ארבע?|five three seven
take-away|Take _ away.|הורידו שתיים.|two five eight
group-of|Make a group of _.|צרו קבוצה של שמונה.|eight nine six
#animals
see-animal|I see a _.|אני רואה חתול.|cat dog rabbit
has-trunk|Which animal has a trunk?|לאיזו חיה יש חדק?|elephant giraffe lion
hear-animal|I can hear a _ barking.|אני שומע כלב נובח.|dog horse cow
feed|Feed the _ some grass.|תנו לכבשה עשב לאכול.|sheep goat cow
where-hiding|Where is the _ hiding?|איפה הארנב מתחבא?|rabbit mouse hamster
baby-animal|A baby cat is called a _.|באנגלית קוראים לגור חתולים קִיטֶן.|kitten puppy chick
stripes|Find the animal with black and white stripes.|מצאו את החיה עם הפסים השחורים והלבנים.|zebra tiger leopard
#family
belongs|This bag belongs to my _.|התיק הזה שייך לאחותי.|sister brother grandmother
who-coming|Who is coming with us? My _.|מי בא איתנו? אבא שלי.|father mother grandfather
introduce|Meet my _.|הכירו את סבתא שלי.|grandmother grandfather baby
help-person|Please help your _.|עזרו בבקשה לאחיכם.|brother sister baby
possessive|That is my _'s hat.|זה הכובע של אמא שלי.|mother father grandfather
has-got|Our family has a new _.|יש לנו תינוק חדש במשפחה.|baby dog cat
talking-to|I'm talking to my _.|אני מדבר עם סבא שלי.|grandfather grandmother sister
#house
location|The ball is under the _.|הכדור מתחת לכיסא.|chair bed sofa
put-on|Put your book on the _.|הניחו את הספר על השולחן.|table bed sofa
beside|There is a _ beside the bed.|יש מנורה ליד המיטה.|lamp mirror clock
where-is|Where is my _?|איפה מברשת השיניים שלי?|toothbrush towel soap
close-it|Please close the _.|סגרו בבקשה את החלון.|window door drawer
there-are|There are two cats on the _.|יש שני חתולים על הספה.|sofa bed chair
behind|Look behind the _.|הסתכלו מאחורי הדלת.|door sofa mirror
#toys
play-with|May I play with your _?|אפשר לשחק ברובוט שלך?|robot doll kite
whose|Whose _ is this?|של מי העפיפון הזה?|kite balloon truck
lets-build|Let's build a _ together.|בואו נבנה טיל יחד.|rocket train boat
missing|The _ is missing.|הבובה חסרה.|doll robot ball
would-like|I'd like a _ for my birthday.|הייתי רוצה רכבת ליום ההולדת שלי.|train truck rocket
not-mine|That _ isn't mine.|הכדור הזה לא שלי.|ball kite drum
put-in|Put the _ in the box.|שימו את הדוב בקופסה.|bear doll robot
#fashion
wearing|She is wearing a red _.|היא לובשת שמלה אדומה.|dress shirt coat
put-on-clothing|Put on your _.|הרכיבו את משקפי השמש שלכם.|sunglasses hat scarf
take-off|Take off your _.|הסירו את הכובע שלכם.|hat coat scarf
too-big|This _ is too big for me.|החולצה הזאת גדולה עליי.|shirt coat dress
goes-with|What goes with a shoe? A _.|מה הולך עם נעל? גרב.|sock tie hat
forgot|I forgot to bring my _.|שכחתי להביא את הצעיף שלי.|scarf glove boot
rather|I'd rather wear the _.|הייתי מעדיפה ללבוש את המעיל.|coat dress shirt
#food
like-eating|I like eating _.|אני אוהב לאכול תירס.|corn rice bread
do-like|Do you like _?|אתם אוהבים גבינה?|cheese milk butter
would-some|Would you like some _?|תרצו קצת דבש?|honey sugar salt
buy|Let's buy a ripe _.|בואו נקנה בננה בשלה.|banana pear mango
slice|Cut the _ in half.|חתכו את האבטיח לשניים.|watermelon melon pineapple
more-than|I like _ more than rice.|אני אוהב לחם יותר מאורז.|bread rice cheese
made-from|What do bees make?|מה דבורים מכינות?|honey milk butter
#body
touch|Touch your _.|געו באף שלכם.|nose ear mouth
use-to|I use my _ to taste.|אני משתמש בלשון כדי לטעום.|tongue nose ear
hurts|My _ hurts.|כואבת לי הרגל.|leg head arm
raise|Raise your left _.|הרימו את יד שמאל.|hand foot knee
with-what|What do you smell with?|בעזרת מה מריחים?|nose eye ear
keep|Keep your _ open.|השאירו את הפה פתוח.|mouth hand eye
wash-before|Wash your _ before bed.|רחצו את הפנים לפני השינה.|face hair foot
#feelings
feel-today|I feel _ today.|אני מרגיש שמח היום.|happy sad angry
why|Why are you _?|למה אתם עצובים?|sad happy surprised
looks|He looks _.|הוא נראה כועס.|angry scared shy
when|When I'm _, I go to bed.|כשאני עייף אני הולך לישון.|tired hungry angry
because|She is _ because it's her birthday.|היא נרגשת כי היום יום ההולדת שלה.|excited sad bored
dont-be|Don't be _.|אל תפחדו.|scared angry sad
makes-me|This song makes me _.|השיר הזה גורם לי לצחוק.|laugh cry smile
#school
open|Open your _.|פתחו את הספר שלכם.|book backpack notebook
write-with|Write your name with a _.|כתבו את שמכם בעיפרון.|pencil crayon pen
may-borrow|May I borrow your _?|אפשר לשאול את הסרגל שלך?|ruler scissors pen
where-did|Where did you put the _?|איפה שמתם את המספריים?|scissors pencil paper
need-for|What do we need for art class? A _.|מה צריך לשיעור אומנות? צבע שעווה.|crayon pencil ruler
time-to|It's time to _.|הגיע הזמן לקרוא.|read write listen
pass-me|Pass me the _, please.|העבירו לי את הסרגל בבקשה.|ruler scissors book
#forest
in-tree|A _ lives in this tree.|סנאי גר על העץ הזה.|squirrel owl bird
across|We walked across the _.|חצינו את הנהר ברגל.|river bridge field
along|Follow the _ through the forest.|לכו לאורך הנהר דרך היער.|river road bridge
near|We found a _ near the lake.|מצאנו צפרדע ליד האגם.|frog snail turtle
watch|Watch the _ fly away.|צפו בפרפר עף משם.|butterfly bee eagle
dont-pick|Don't pick that _!|אל תקטפו את הפטרייה ההיא!|mushroom flower leaf
between|A _ is sitting between two trees.|שועל יושב בין שני עצים.|fox wolf rabbit
#weather
weather-now|It's _ outside.|גשום בחוץ.|rainy sunny windy
going-to|It's going to _ tonight.|הלילה ירד שלג.|snow rain storm
season-in|We go to the beach in _.|אנחנו הולכים לחוף בקיץ.|summer winter autumn
take-if|Take an _ if it rains.|קחו מטרייה אם ירד גשם.|umbrella coat hat
comes-out|The _ comes out at night.|הירח יוצא בלילה.|moon sun cloud
covered|The ground is covered with _.|האדמה מכוסה בקרח.|ice grass sand
after-rain|After the rain, we saw a _.|אחרי הגשם ראינו קשת בענן.|rainbow cloud star
#transport
by|I go to school by _.|אני נוסע לבית הספר באוטובוס.|bus car bicycle
turn-at|Turn _ at the light.|פנו שמאלה ברמזור.|left right backward
get-on|Get on the _ here.|עלו כאן לרכבת.|train bus tram
waiting-for|We're waiting for a _.|אנחנו מחכים למונית.|taxi bus van
ride-to|Can you ride a _ to the park?|תוכלו לרכוב על אופניים לפארק?|bicycle scooter horse
must|You must wear a _.|חובה לחבוש קסדה.|helmet hat cap
goes-over|The _ goes over the river.|הגשר עובר מעל הנהר.|bridge road train
#ocean
under-boat|The fish is swimming under the _.|הדג שוחה מתחת לסירה.|boat ship canoe
out-of|A _ jumped out of the water.|דולפין קפץ מהמים.|dolphin whale fish
how-many|How many arms does an octopus have?|כמה זרועות יש לתמנון?|eight six ten
on-beach|There was a _ on the beach.|היה צדף על החוף.|shell crab turtle
swim-like|Can you swim like a _?|תוכלו לשחות כמו כריש?|shark dolphin fish
inside|What's inside the oyster? A _.|מה יש בתוך הצדפה? פנינה.|pearl starfish crab
dives|The _ dives deep into the sea.|הלווייתן צולל עמוק לים.|whale seal shark
#sports
throw-to|Throw the _ to me.|זרקו אליי את הכדור.|ball toy shoe
can-action|I can _ very fast.|אני יכול לרוץ מהר מאוד.|run swim skate
lets-play|Let's play _ after school.|בואו נשחק טניס אחרי הלימודים.|tennis soccer golf
won|Our team won a _.|הקבוצה שלנו זכתה בגביע.|trophy medal race
who-can|Who can _ the highest?|מי יכול לקפוץ הכי גבוה?|jump climb fly
better|She can _ better than I can.|היא יודעת לשחות טוב ממני.|swim skate dance
want-to|Do you want to play _ with us?|תרצו לשחק איתנו כדורגל?|soccer tennis volleyball
#time
wake-at|I wake up at _.|אני מתעורר בשבע.|seven six eight
what-time|What time is it? It's _ o'clock.|מה השעה? השעה תשע.|nine eight ten
before-school|Before school, I eat _.|לפני בית הספר אני אוכל ארוחת בוקר.|breakfast lunch dinner
after-lunch|After lunch, I take a _.|אחרי ארוחת הצהריים אני מנמנם.|nap shower bath
every|We read a story every _.|אנחנו קוראים סיפור בכל ערב.|evening morning afternoon
until|Wait until _.|חכו עד הצהריים.|noon evening midnight
in-minutes|I'll be ready in _ minutes.|אהיה מוכן בעוד חמש דקות.|five ten two
#city
works-at|My aunt works at a _.|דודה שלי עובדת בבית חולים.|hospital bank hotel
become|I want to be a _ when I grow up.|אני רוצה להיות כבאי כשאגדל.|firefighter farmer builder
who-paints|Who paints pictures for a living?|מי מצייר תמונות לפרנסתו?|artist scientist astronaut
going-where|Where are they going? To the _.|לאן הם הולכים? לגן החיות.|zoo museum cinema
how-to-get|How do I get to the _?|איך מגיעים לפארק?|park hospital bank
next-to|The bank is next to the _.|הבנק ליד המזרקה.|fountain hotel museum
works-with|A _ works with tools to fix cars.|מכונאי עובד עם כלים כדי לתקן מכוניות.|mechanic teacher singer
#shopping
how-much|How much is this _?|כמה עולה הארנק הזה?|wallet bag watch
looking-for|I'm looking for a _.|אני מחפשת מסרק.|comb sponge toothbrush
can-pay|Can I pay with a _?|אפשר לשלם במטבע?|coin dollar wallet
need-any|Do we need any more _?|צריך עוד שמפו?|shampoo soap sponge
would-buy|I'd like to buy that _.|הייתי רוצה לקנות את התיק ההוא.|bag hat dress
have-you|Have you seen my _?|ראיתם את הרשימה שלי?|list receipt wallet
out-of-stock|We're out of _.|נגמר לנו הסבון.|soap shampoo sponge
#restaurant
request|Can I have some _, please?|אפשר לקבל קצת מים בבקשה?|water milk juice
order-for|I'll have the _ for lunch.|אקח מרק לארוחת צהריים.|soup salad sandwich
without|I'd like tea without _.|אני רוצה תה בלי סוכר.|sugar milk honey
another|Could we have another _?|אפשר לקבל עוד כף?|spoon fork knife
instead|I'll take _ instead of cake.|אקח שוקולד במקום עוגה.|chocolate cake candy
share-with|Let's share a _ with our friends.|בואו נחלוק פיצה עם החברים שלנו.|pizza sandwich burger
for-dessert|What's for dessert? A _!|מה יש לקינוח? עוגייה!|cookie donut waffle
#airport
show-passport|Could you show me your _?|תוכלו להראות לי את הדרכון שלכם?|passport ticket suitcase
belongs-to|Does this _ belong to you?|המזוודה הזאת שייכת לך?|suitcase bag backpack
leaves-at|Our flight leaves at _.|הטיסה שלנו יוצאת בעשר.|ten eight six
gate|Please go to gate _.|גשו בבקשה לשער ארבע.|four five two
dont-forget|Don't forget your _!|אל תשכחו את הכרטיס שלכם!|ticket passport bag
packed|I've packed my _ already.|כבר ארזתי את המצלמה שלי.|camera phone watch
about-to|The plane is about to _.|המטוס עומד לנחות.|land fly leave
#town
greeting|How do you greet a new friend?|איך מברכים חבר חדש?|hello sorry no
thanks-for|Thank you for the _.|תודה על המתנה.|gift letter flower
directions|Excuse me, is there a _ around here?|סליחה, יש כאן חנות בסביבה?|shop park school
could-help|Could you help me find my _?|תוכלו לעזור לי למצוא את הטלפון שלי?|phone key wallet
shall|Shall we meet at the _?|ניפגש בספרייה?|library school park
please-tell|Please tell me your _.|אמרו לי בבקשה מה הכתובת שלכם.|address name story
invitation|Would you like to come to my _?|תרצו לבוא למסיבה שלי?|party wedding school
#story
once-upon|Once upon a time, there lived a _.|היה היה פעם דרקון.|dragon unicorn giant
found-in|The queen found a _ in the forest.|המלכה מצאה כתר ביער.|crown wand ring
turned-into|The frog turned into a _.|הצפרדע הפכה לנסיך.|prince fairy dragon
while|While the king slept, a _ appeared.|בזמן שהמלך ישן הופיעה רוח רפאים.|ghost dragon fairy
so-that|The pirate hid the _ so nobody could find it.|הפיראט החביא את האוצר כדי שאיש לא ימצא אותו.|treasure key map
decided|The princess decided to rescue the _.|הנסיכה החליטה להציל את חד־הקרן.|unicorn king dragon
at-last|At last, they reached the _.|לבסוף הם הגיעו לטירה.|castle cave tower
"""
}
