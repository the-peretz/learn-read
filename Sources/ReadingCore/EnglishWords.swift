extension EnglishCatalog {
    // Each section starts with its permanent world ID. Each following row is
    // a dictionary headword, a picture cue and its Hebrew sense.
    static let themedWords: [EnglishWord] = {
        var world = ""
        var result: [EnglishWord] = []
        for row in vocabulary.split(separator: "\n") {
            if row.first == "#" {
                world = String(row.dropFirst())
            } else {
                let fields = row.split(separator: " ", maxSplits: 2).map(String.init)
                precondition(fields.count == 3, "Malformed vocabulary row: \(row)")
                var picture = fields[1]
                if #unavailable(macOS 15.4), fields[0] == "shovel" {
                    picture = fields[2] // Older system fonts lack the shovel emoji.
                }
                result.append(EnglishWord(fields[0], fields[2], picture, world))
            }
        }
        return result
    }()

    private static let vocabulary = """
#abc
alphabet 🔤 אלפבית
letter 🔠 אות
sound 🔊 צליל
name 📛 שם
word 💬 מילה
question ❓ שאלה
answer 🙋 תשובה
listen 👂 להקשיב
speak 🗣️ לדבר
look 👀 להסתכל
read 📖 לקרוא
write ✍️ לכתוב
point 👆 להצביע
choose 👉 לבחור
match 🧩 להתאים
repeat 🔁 לחזור על
find 🔍 למצוא
start ▶️ להתחיל
stop 🛑 לעצור
learn 🧠 ללמוד
island 🏝️ אי
anchor ⚓ עוגן
bell 🔔 פעמון
box 📦 קופסה
candle 🕯️ נר
drum 🥁 תוף
envelope ✉️ מעטפה
flag 🚩 דגל
gift 🎁 מתנה
heart ❤️ לב
ink 🖋️ דיו
jar 🫙 צנצנת
key 🔑 מפתח
lamp 💡 מנורה
magnet 🧲 מגנט
nest 🪺 קן
owl 🦉 ינשוף
quilt 🛏️ שמיכת טלאים
ring 💍 טבעת
star ⭐ כוכב
umbrella ☂️ מטרייה
violin 🎻 כינור
whistle 😗 לשרוק
xylophone 🎶 קסילופון
yarn 🧶 חוט צמר
zipper 🤐 רוכסן
#rainbow
rainbow 🌈 קשת בענן
color 🎨 צבע
red 🔴 אדום
orange 🟠 כתום
yellow 🟡 צהוב
green 🟢 ירוק
blue 🔵 כחול
purple 🟣 סגול
pink 🩷 ורוד
brown 🟤 חום
black ⚫ שחור
white ⚪ לבן
gray 🩶 אפור
gold 🥇 זהב
silver 🥈 כסף (מתכת)
bright 🔆 בהיר
dark 🌑 כהה
light 🔦 אור
shape 🔶 צורה
circle ⭕ עיגול
square 🟦 ריבוע
triangle 🔺 משולש
rectangle ▬ מלבן
diamond 🔷 מעוין
oval 🥚 אליפסה
line ➖ קו
dot • נקודה
stripe 🦓 פס
curve 〰️ עיקול
corner 📐 פינה
side ◀️ צד
round ⚽ עגול
big 🐘 גדול
small 🐜 קטן
tall 🦒 גבוה
short 📏 קצר
long 🐍 ארוך
wide ↔️ רחב
thin 🪡 דק
thick 📚 עבה
straight ⬆️ ישר
flat 🫓 שטוח
smooth 🪞 חלק
rough 🪨 מחוספס
paint 🖌️ לצבוע
mix 🎨 לערבב
#numbers
zero 0️⃣ אפס
one 1️⃣ אחת
two 2️⃣ שתיים
three 3️⃣ שלוש
four 4️⃣ ארבע
five 5️⃣ חמש
six 6️⃣ שש
seven 7️⃣ שבע
eight 8️⃣ שמונה
nine 9️⃣ תשע
ten 🔟 עשר
eleven 11 אחת עשרה
twelve 12 שתים עשרה
thirteen 13 שלוש עשרה
fourteen 14 ארבע עשרה
fifteen 15 חמש עשרה
sixteen 16 שש עשרה
seventeen 17 שבע עשרה
eighteen 18 שמונה עשרה
nineteen 19 תשע עשרה
twenty 20 עשרים
thirty 30 שלושים
forty 40 ארבעים
fifty 50 חמישים
sixty 60 שישים
seventy 70 שבעים
eighty 80 שמונים
ninety 90 תשעים
hundred 💯 מאה
thousand 1000 אלף
number 🔢 מספר
count 🧮 לספור
plus ➕ ועוד
minus ➖ פחות
equal 🟰 שווה
half ½ חצי
quarter ¼ רבע
whole 🍕 שלם
pair 🧦 זוג
more ➕ יותר
less ➖ פחות בכמות
many 👨‍👩‍👧‍👦 רבים
few •• מעטים
all 💯 הכול
none ∅ אף אחד
add ➕ להוסיף
share 🤲 לחלוק
#animals
animal 🐾 בעל חיים
pet 🐕 חיית מחמד
puppy 🐶 גור כלבים
kitten 🐱 גור חתולים
rabbit 🐰 ארנב
mouse 🐭 עכבר
hamster 🐹 אוגר
rat 🐀 חולדה
horse 🐴 סוס
donkey 🫏 חמור
cow 🐮 פרה
bull 🐂 שור
pig 🐷 חזיר
sheep 🐑 כבשה
lamb 🐑 טלה
goat 🐐 עז
chicken 🐔 תרנגולת
rooster 🐓 תרנגול
chick 🐥 אפרוח
duck 🦆 ברווז
goose 🪿 אווז
turkey 🦃 תרנגול הודו
bird 🐦 ציפור
parrot 🦜 תוכי
penguin 🐧 פינגווין
peacock 🦚 טווס
lion 🦁 אריה
tiger 🐯 טיגריס
leopard 🐆 נמר
elephant 🐘 פיל
giraffe 🦒 ג'ירפה
zebra 🦓 זברה
monkey 🐒 קוף
gorilla 🦍 גורילה
panda 🐼 פנדה
koala 🐨 קואלה
kangaroo 🦘 קנגורו
camel 🐪 גמל
hippo 🦛 היפופוטם
rhino 🦏 קרנף
crocodile 🐊 תנין
snake 🐍 נחש
lizard 🦎 לטאה
frog 🐸 צפרדע
paw 🐾 כף רגל של חיה
tail 🦊 זנב
feather 🪶 נוצה
wing 🪽 כנף
bark 🐕📣 לנבוח
meow 🐈💬 ליילל כמו חתול
roar 🦁📣 לשאוג
#family
family 👪 משפחה
parent 🧑‍🍼 אבא או אמא
baby 👶 תינוק
child 🧒 ילד או ילדה
boy 👦 ילד
girl 👧 ילדה
brother 👦🏻 אח
sister 👧🏻 אחות
son 👨‍👦 בן במשפחה
daughter 👨‍👧 בת במשפחה
grandmother 👵 סבתא
grandfather 👴 סבא
aunt 👩‍🦱 דודה
uncle 👨‍🦱 דוד
cousin 🧒🏻 בן או בת של דוד או דודה
twin 👯 תאום
husband 🤵 בן זוג נשוי
wife 👰 בת זוג נשואה
woman 👩 אישה
man 👨 גבר
person 🧑 אדם
adult 🧑‍🦰 מבוגר
friend 🧑‍🤝‍🧑 חבר
neighbor 🏘️ שכן
guest 🚪🧑 אורח
young 👶 צעיר
old 👴 זקן
together 🫂 יחד
alone 🧍 לבד
home 🏠 בית
birthday 🎂 יום הולדת
party 🥳 מסיבה
wedding 💒 חתונה
photo 🖼️ תמונה
camera 📷 מצלמה
hug 🫂 לחבק
kiss 😘 לנשק
help 🤝 לעזור
visit 🏡 לבקר
call 📞 להתקשר
care 🫶 לדאוג
love ❤️ לאהוב
meet 🤝 לפגוש
welcome 🤗 ברוכים הבאים
#house
house 🏡 בית
room 🚪 חדר
bedroom 🛏️ חדר שינה
bathroom 🛁 חדר רחצה
kitchen 🍳 מטבח
garden 🌷 גינה
garage 🚗🏠 מוסך ביתי
roof 🏠 גג
wall 🧱 קיר
floor 👣 רצפה
ceiling 💡 תקרה
stairs 🪜 מדרגות
door 🚪 דלת
window 🪟 חלון
chair 🪑 כיסא
sofa 🛋️ ספה
table 🍽️ שולחן
bed 🛏️ מיטה
pillow 🛌 כרית
blanket 🛏️ שמיכה
sheet 🛌 סדין
rug 🟫 שטיח
mirror 🪞 מראה
bath 🛁 אמבטיה
shower 🚿 מקלחת
toilet 🚽 אסלה
sink 🚰 כיור
towel 🧖 מגבת
soap 🧼 סבון
toothbrush 🪥 מברשת שיניים
broom 🧹 מטאטא
bucket 🪣 דלי
basket 🧺 סל
laundry 🧺 כביסה
shelf 📚 מדף
drawer 🗄️ מגירה
television 📺 טלוויזיה
phone ☎️ טלפון
clock 🕰️ שעון
fan 🪭 מניפה
plug 🔌 תקע
battery 🔋 סוללה
lock 🔒 מנעול
clean 🧽 לנקות
sweep 🧹 לטאטא
wash 🧼 לרחוץ
open 🔓 לפתוח
close 🔐 לסגור
#toys
toy 🧸 צעצוע
bear 🐻 דוב
doll 🎎 בובה
robot 🤖 רובוט
train 🚂 רכבת
kite 🪁 עפיפון
balloon 🎈 בלון
puzzle 🧩 פאזל
game 🎮 משחק
dice 🎲 קוביות משחק
card 🃏 קלף משחק
block 🧱 קוביית בנייה
brick 🧱 לבנה
top 🌀 סביבון
yo-yo 🪀 יו יו
marble 🔮 גולה
bubble 🫧 בועה
rocket 🚀 טיל
truck 🚚 משאית
tractor 🚜 טרקטור
boat ⛵ סירה
plane ✈️ מטוס
dinosaur 🦕 דינוזאור
puppet 🎭 בובת תיאטרון
swing 🪢🪑 נדנדה
slide 🛝 מגלשה
playground 🛝 מגרש משחקים
sand 🏖️ חול
shovel 🪏 את חפירה
wheel 🛞 גלגל
rope 🪢 חבל
string 🧵 חוט
play 🕹️ לשחק
build 🏗️ לבנות
break 💔 לשבור
hide 🫣 להתחבא
seek 🔎 לחפש
push 🫸 לדחוף
pull 🪢 למשוך
roll 🎲 לגלגל
spin 🌀 להסתובב
bounce 🏀 להקפיץ
turn 🔄 תור
fun 🎉 כיף
#fashion
clothes 👚 בגדים
shirt 👕 חולצה
pants 👖 מכנסיים
jeans 👖 ג'ינס
shorts 🩳 מכנסיים קצרים
dress 👗 שמלה
skirt 👗 חצאית
coat 🧥 מעיל
jacket 🧥 ז'קט
sweater 🧶 סוודר
uniform 🥋 מדים
suit 🤵 חליפה
tie 👔 עניבה
sock 🧦 גרב
shoe 👞 נעל
boot 👢 מגף
sandal 👡 סנדל
sneaker 👟 נעל ספורט
slipper 🩴 נעל בית
hat 🎩 כובע
cap 🧢 כובע מצחייה
scarf 🧣 צעיף
glove 🧤 כפפה
belt 🥋 חגורה
bag 👜 תיק
purse 👛 ארנק קטן
glasses 👓 משקפיים
sunglasses 🕶️ משקפי שמש
watch ⌚ שעון יד
necklace 📿 שרשרת
earring 👂💎 עגיל
bow 🎀 פפיון
button 🔘 כפתור
pocket 👖 כיס
sleeve 👕 שרוול
thread 🧵 חוט תפירה
needle 🪡 מחט
sew 🪡 לתפור
wear 👚 ללבוש
fit 👠 להתאים במידה
size 📏 מידה
new 🆕 חדש
soft 🧸 רך
wet 💦 רטוב
dry 🌵 יבש
#food
food 🍱 אוכל
apple 🍎 תפוח
banana 🍌 בננה
pear 🍐 אגס
peach 🍑 אפרסק
plum 🟣 שזיף
cherry 🍒 דובדבן
grape 🍇 ענב
melon 🍈 מלון
watermelon 🍉 אבטיח
lemon 🍋 לימון
lime 🍋‍🟩 ליים
strawberry 🍓 תות שדה
blueberry 🫐 אוכמנית
pineapple 🍍 אננס
mango 🥭 מנגו
kiwi 🥝 קיווי
coconut 🥥 קוקוס
avocado 🥑 אבוקדו
fruit 🍇 פרי
vegetable 🥕 ירק
carrot 🥕 גזר
potato 🥔 תפוח אדמה
tomato 🍅 עגבנייה
cucumber 🥒 מלפפון
pepper 🫑 פלפל
onion 🧅 בצל
garlic 🧄 שום
corn 🌽 תירס
lettuce 🥬 חסה
broccoli 🥦 ברוקולי
eggplant 🍆 חציל
pea 🫛 גרגר אפונה
bean 🫘 גרגר שעועית
olive 🫒 זית
pumpkin 🎃 דלעת
mushroom 🍄 פטרייה
nut 🌰 אגוז
peanut 🥜 בוטן
bread 🍞 לחם
cheese 🧀 גבינה
egg 🥚 ביצה
milk 🥛 חלב
butter 🧈 חמאה
rice 🍚 אורז
meat 🥩 בשר
honey 🍯 דבש
salt 🧂 מלח
sugar 🍬 סוכר
flour 🌾 קמח
oil 🫗 שמן
fresh 🌱 טרי
sweet 🍭 מתוק
sour 🍋 חמוץ
#body
body 🧍 גוף
head 👤 ראש
face 🙂 פנים
hair 💇 שיער
eye 👁️ עין
ear 👂 אוזן
nose 👃 אף
mouth 👄 פה
tooth 🦷 שן
tongue 👅 לשון
lip 👄 שפה בפה
chin 🧔 סנטר
cheek 😊 לחי
neck 🧣 צוואר
shoulder 🤷 כתף
arm 💪 זרוע
hand ✋ יד
finger ☝️ אצבע
thumb 👍 אגודל
nail 💅 ציפורן
leg 🦵 רגל
knee 🦵 ברך
foot 🦶 כף רגל
toe 🦶 אצבע ברגל
back 🔙 גב
stomach 🤰 בטן
bone 🦴 עצם
brain 🧠 מוח
blood 🩸 דם
skin 🖐️ עור
muscle 💪 שריר
see 👀 לראות
hear 👂 לשמוע
smell 👃 להריח
taste 👅 לטעום
touch 🖐️ לגעת
breathe 🌬️ לנשום
cough 😷 להשתעל
sneeze 🤧 להתעטש
blink 😉 למצמץ
clap 👏 למחוא כפיים
wave 👋 לנופף
brush 🪥 להבריש
hurt 🤕 לכאוב
sick 🤒 חולה
healthy 💪 בריא
#feelings
feeling 💭 רגש
happy 😀 שמח
sad 😢 עצוב
angry 😠 כועס
scared 😨 מפוחד
surprised 😲 מופתע
excited 🤩 נרגש
tired 😴 עייף
bored 🥱 משועמם
shy 🫣 ביישן
proud 🥹 גאה
calm 😌 רגוע
worried 😟 מודאג
confused 😕 מבולבל
silly 🤪 שטותי
funny 😂 מצחיק
kind 🫶 אדיב
brave 🦁 אמיץ
friendly 🤗 ידידותי
lonely 😔 בודד
curious 🧐 סקרן
hungry 😋 רעב
thirsty 🥵 צמא
full 😌🍽️ שבע
good 👍 טוב
bad 👎 רע
nice 😊 נחמד
quiet 🤫 שקט
loud 📢 רועש
smile 😃 לחייך
laugh 🤣 לצחוק
cry 😭 לבכות
frown ☹️ להזעיף פנים
feel 💗 להרגיש
think 🤔 לחשוב
know 🧠 לדעת
like 👍 לחבב
want 🙋 לרצות
need 🙏 להזדקק
hope 🤞 לקוות
wish 🌠 משאלה
dream 💭 חלום
sorry 🙏 סליחה
thank 🙏 להודות
#school
school 🏫 בית ספר
teacher 👩‍🏫 מורה
student 🧑‍🎓 תלמיד
class 🧑‍🏫 כיתה
lesson 📖 שיעור
book 📕 ספר
notebook 📓 מחברת
page 📄 עמוד
paper 📃 נייר
pen 🖊️ עט
pencil ✏️ עיפרון
crayon 🖍️ צבע שעווה
marker 🖊️ טוש
ruler 📏 סרגל
scissors ✂️ מספריים
glue 🧴 דבק
clip 📎 אטב נייר
backpack 🎒 תרמיל
desk 🗄️ שולחן כתיבה
board 📋 לוח
computer 💻 מחשב
keyboard ⌨️ מקלדת
screen 🖥️ מסך
printer 🖨️ מדפסת
map 🗺️ מפה
globe 🌍 גלובוס
library 📚 ספרייה
math 🧮 חשבון
science 🔬 מדע
music 🎵 מוזיקה
art 🎨 אומנות
homework 📝 שיעורי בית
test 📋 מבחן
idea 💡 רעיון
rule 📏 כלל
draw ✍️ לצייר
cut ✂️ לגזור
fold 📄 לקפל
spell 🔡 לאיית
ask 🙋 לשאול
show 🫴 להראות
study 📖 ללמוד
teach 👩‍🏫 ללמד
sit 🪑 לשבת
stand 🧍 לעמוד
raise 🙋 להרים
try 💪 לנסות
finish 🏁 לסיים
#forest
forest 🌲 יער
tree 🌳 עץ
leaf 🍃 עלה
branch 🌿 ענף
root 🫚 שורש
wood 🪵 עץ כחומר
pine 🌲 אורן
plant 🪴 צמח
seed 🌱 זרע
grass 🌾 דשא
flower 🌼 פרח
rose 🌹 ורד
tulip 🌷 פרח הצבעוני
sunflower 🌻 חמנייה
cactus 🌵 קקטוס
rock 🪨 סלע
mountain ⛰️ הר
hill 🏞️ גבעה
river 🏞️ נהר
lake 🏞️ אגם
path 🛤️ שביל
tent ⛺ אוהל
fire 🔥 אש
camp 🏕️ מחנה
wolf 🐺 זאב
fox 🦊 שועל
deer 🦌 אייל
squirrel 🐿️ סנאי
hedgehog 🦔 קיפוד
bat 🦇 עטלף
eagle 🦅 עיט
insect 🐛 חרק
bee 🐝 דבורה
butterfly 🦋 פרפר
ant 🐜 נמלה
beetle 🪲 חיפושית
spider 🕷️ עכביש
web 🕸️ קורי עכביש
snail 🐌 חילזון
worm 🪱 תולעת
caterpillar 🐛 זחל
mosquito 🦟 יתוש
ladybug 🐞 פרת משה רבנו
grow 🌱 לגדול
climb 🧗 לטפס
pick 🌼 לקטוף
#weather
weather 🌤️ מזג אוויר
sky 🌌 שמיים
moon 🌙 ירח
cloud ☁️ ענן
rain 🌧️ גשם
snow ❄️ שלג
ice 🧊 קרח
wind 💨 רוח
storm ⛈️ סערה
thunder 🌩️ רעם
lightning ⚡ ברק
fog 🌫️ ערפל
drop 💧 טיפה
snowman ⛄ איש שלג
snowflake ❄️ פתית שלג
sunny ☀️ שמשי
cloudy ☁️ מעונן
rainy 🌧️ גשום
windy 🌬️ עם רוחות חזקות
hot 🥵 חם
cold 🥶 קר
warm 🧣 חמים
cool 🍃 קריר
temperature 🌡️ טמפרטורה
season 🍂 עונה
spring 🌸 אביב
summer 🏖️ קיץ
autumn 🍁 סתיו
winter 🌨️ חורף
sunrise 🌅 זריחה
sunset 🌇 שקיעה
earth 🌍 כדור הארץ
planet 🪐 כוכב לכת
space 🌌 חלל
comet ☄️ שביט
air 🌬️ אוויר
shine ✨ לזרוח
blow 🌬️ לנשוף
freeze 🧊 לקפוא
melt 🫠 להימס
fall 🍂 ליפול
clear 🌤️ בהיר ללא עננים
#transport
car 🚗 מכונית
bus 🚌 אוטובוס
taxi 🚕 מונית
van 🚐 רכב מסחרי
bicycle 🚲 אופניים
scooter 🛴 קורקינט
motorcycle 🏍️ אופנוע
ambulance 🚑 אמבולנס
tram 🚊 חשמלית
subway 🚇 רכבת תחתית
helicopter 🚁 מסוק
ship 🚢 אונייה
ferry ⛴️ מעבורת
traffic 🚦 תנועה בכביש
road 🛣️ כביש
street 🏙️ רחוב
bridge 🌉 גשר
tunnel 🚇 מנהרה
station 🚉 תחנה
sign 🪧 שלט
crosswalk 🚸 מעבר חצייה
driver 🧑🚗 נהג
seat 💺 מושב
engine ⚙️ מנוע
tire 🛞 צמיג
fuel ⛽ דלק
helmet 🪖 קסדה
drive 🚘 לנהוג
ride 🚴 לרכוב
cross 🚶 לחצות
wait ⏳ לחכות
go 🟢 ללכת
slow 🐢 איטי
fast 🏎️ מהיר
left ⬅️ שמאלה
right ➡️ ימינה
up ⬆️ למעלה
down ⬇️ למטה
forward ⏩ קדימה
backward ⏪ אחורה
north ⬆️ צפון
south ⬇️ דרום
east ➡️ מזרח
west ⬅️ מערב
#ocean
ocean 🌊 אוקיינוס
sea 🌊 ים
beach 🏖️ חוף
water 💧 מים
shell 🐚 צדף
coral 🪸 אלמוג
fish 🐟 דג
shark 🦈 כריש
whale 🐋 לווייתן
dolphin 🐬 דולפין
octopus 🐙 תמנון
squid 🦑 דיונון
crab 🦀 סרטן
lobster 🦞 לובסטר
shrimp 🦐 חסילון
jellyfish 🪼 מדוזה
seal 🦭 כלב ים
turtle 🐢 צב
starfish 🌊⭐ כוכב ים
seahorse 🌊🐴 סוסון ים
oyster 🦪 צדפה
pearl ⚪ פנינה
fin 🦈 סנפיר
aquarium 🐠 אקווריום
diver 🤿 צוללן
sailor ⚓ מַלָּח באונייה
captain 🧑‍✈️🚢 רב חובל
canoe 🛶 קאנו
raft 🪵🛟 רפסודה
sail ⛵ מפרש
net 🥅 רשת
hook 🪝 קרס
port 🚢 נמל
swim 🏊 לשחות
dive 🤿 לצלול
float 🛟 לצוף
surf 🏄 לגלוש בגלים
row 🚣 לחתור
deep 🌊 עמוק
shallow 🏝️ רדוד
under ⬇️ מתחת
above ⬆️ מעל
below ⬇️ מתחת ל־
#sports
sport 🏅 ספורט
team 👥 קבוצה
player ⛹️ שחקן
coach 📣 מאמן
race 🏁 מרוץ
goal 🥅 שער
score 💯 ניקוד
medal 🏅 מדליה
trophy 🏆 גביע
winner 🥇 מנצח
champion 🏆 אלוף
field 🏟️ מגרש
pool 🏊 בריכה
soccer ⚽ כדורגל
basketball 🏀 כדורסל
baseball ⚾ בייסבול
tennis 🎾 טניס
volleyball 🏐 כדורעף
football 🏈 פוטבול
golf ⛳ גולף
hockey 🏒 הוקי
ski 🎿 לגלוש בסקי
skate ⛸️ להחליק על הקרח
skateboard 🛹 סקייטבורד
run 🏃 לרוץ
walk 🚶 ללכת ברגל
jump 🤸 לקפוץ
kick 🦵 לבעוט
throw 🤾 לזרוק
catch 🧤 לתפוס
hit 🏏 לחבוט
pass 🤾 למסור כדור
dance 💃 לרקוד
stretch 🧘 להתמתח
bend 🙇 להתכופף
lift 🏋️ להרים משקל
move 🏃 לזוז
exercise 🤸 להתעמל
practice 🏌️ להתאמן
win 🏆 לנצח
lose 😞 להפסיד
strong 💪 חזק
weak 🥀 חלש
high ⬆️ גבוה
low ⬇️ נמוך
#time
time 🕰️ זמן
second ⏱️ שנייה
minute ⏲️ דקה
hour 🕐 שעה
day 🌞 יום
week 📅 שבוע
month 🗓️ חודש
year 📆 שנה
calendar 📅 לוח שנה
morning 🌅 בוקר
noon 🕛 צהריים
afternoon 🌤️ אחר הצהריים
evening 🌆 ערב
night 🌙 לילה
midnight 🌃 חצות
today 📍📅 היום
yesterday ⬅️📅 אתמול
tomorrow 📅➡️ מחר
now ⏰ עכשיו
later ⏳ מאוחר יותר
early 🌄 מוקדם
late 🌃 מאוחר
before ⏮️ לפני
after ⏭️ אחרי
first 🥇 ראשון
last 🏁 אחרון
next ⏭️ הבא
always ♾️ תמיד
sometimes 🔀 לפעמים
never 🚫 אף פעם
again 🔁 שוב
soon 🔜 בקרוב
weekend 🏖️ סוף שבוע
holiday 🎉 חג
alarm ⏰ שעון מעורר
wake 🌅 להתעורר
sleep 😴 לישון
rest 🛌 לנוח
nap 💤 תנומה
breakfast 🍳 ארוחת בוקר
lunch 🥪 ארוחת צהריים
dinner 🍽️ ארוחת ערב
routine 🔁 שגרה
plan 🗓️ תוכנית
#city
city 🏙️ עיר
building 🏢 בניין
office 🏢 משרד
hospital 🏥 בית חולים
bank 🏦 בנק
hotel 🏨 מלון
factory 🏭 מפעל
store 🏬 חנות
market 🛒 שוק
park 🌳 פארק
zoo 🦁 גן חיות
museum 🏛️ מוזיאון
theater 🎭 תיאטרון
cinema 🎦 קולנוע
stadium 🏟️ אצטדיון
tower 🗼 מגדל
fountain ⛲ מזרקה
job 💼 עבודה
work 🧑‍💻 לעבוד
doctor 👩‍⚕️ רופאה
nurse 🧑‍⚕️ אח או אחות בסיעוד
dentist 🦷 רופא שיניים
firefighter 🧑‍🚒 כבאי
police 👮 משטרה
farmer 👩‍🌾 חקלאית
builder 👷 בנאי
artist 🧑‍🎨 אומן או אומנית
singer 🧑‍🎤 זמר
actor 🎭 שחקן תיאטרון
scientist 🧑‍🔬 מדען
engineer 🧑‍🔧 מהנדס
mechanic 🔧 מכונאי
astronaut 🧑‍🚀 אסטרונאוט
writer ✍️ סופר
worker 👷 עובד
boss 💼 מנהל
tool 🛠️ כלי עבודה
hammer 🔨 פטיש
ladder 🪜 סולם
fix 🛠️ לתקן
save 🛟 להציל
busy 🐝 עסוק
safe 🦺 בטוח
#shopping
mall 🏬 קניון
shop 🏪 חנות
cart 🛒 עגלת קניות
money 💰 כסף
coin 🪙 מטבע
dollar 💵 דולר
price 🏷️ מחיר
sale 🏷️ מבצע
receipt 🧾 קבלה
wallet 👛 ארנק
cash 💵 מזומן
customer 🛍️ לקוח
cashier 🧾 קופאי
change 🪙 עודף
list 📝 רשימה
package 📦 חבילה
bottle 🍾 בקבוק
can 🥫 קופסת שימורים
tube 🧴 שפופרת
detergent 🧴 חומר ניקוי
cloth 🧵 בד
tissue 🤧 ממחטת נייר
shampoo 🧴 שמפו
comb 🪮 מסרק
sponge 🧽 ספוג
toothpaste 🪥 משחת שיניים
cream 🧴 קרם
perfume 🌸 בושם
lipstick 💄 שפתון
buy 🛍️ לקנות
sell 🏷️ למכור
pay 💳 לשלם
cost 💰 לעלות כסף
carry 🛍️ לשאת
bring 🤲 להביא
take 🫴 לקחת
give 🎁 לתת
return ↩️ להחזיר
cheap 🪙 זול
expensive 💎 יקר
heavy 🏋️ כבד
empty 🫙 ריק
enough 👍 מספיק
#restaurant
restaurant 🍽️ מסעדה
chef 👨‍🍳 שף
waiter 🤵🍽️ מלצר
menu 📜 תפריט
meal 🍱 ארוחה
plate 🍽️ צלחת
bowl 🥣 קערה
cup ☕ ספל
glass 🥛 כוס
fork 🍴 מזלג
knife 🔪 סכין
spoon 🥄 כף
chopsticks 🥢 מקלות אכילה
straw 🥤 קשית
napkin 🧻 מפית
pot 🍲 סיר
pan 🍳 מחבת
apron 🧑‍🍳 סינר
soup 🍜 מרק
salad 🥗 סלט
sandwich 🥪 כריך
pizza 🍕 פיצה
burger 🍔 המבורגר
fries 🍟 צ'יפס
pasta 🍝 פסטה
noodle 🍜 אטרייה
sushi 🍣 סושי
pancake 🥞 פנקייק
waffle 🧇 ופל
dessert 🍨 קינוח
cake 🍰 עוגה
cookie 🍪 עוגייה
chocolate 🍫 שוקולד
candy 🍬 ממתק
donut 🍩 סופגנייה
popcorn 🍿 פופקורן
snack 🥨 חטיף
juice 🧃 מיץ
tea 🍵 תה
coffee ☕ קפה
drink 🥤 לשתות
eat 🍴 לאכול
cook 🍳 לבשל
bake 🧑‍🍳 לאפות
pour 🫗 למזוג
order 📝 להזמין
please 🙏 בבקשה
delicious 😋 טעים
#airport
airport 🛫 נמל תעופה
pilot 🧑‍✈️ טייס
passenger 💺 נוסע
flight 🛩️ טיסה
ticket 🎫 כרטיס נסיעה
passport 🛂 דרכון
suitcase 🧳 מזוודה
luggage 🛅 מטען
gate 🚪 שער יציאה
runway 🛫 מסלול המראה
wheelchair 🦽 כיסא גלגלים
elevator 🛗 מעלית
security 🛂 אבטחה
label 🏷️ תווית
trip 🧳 טיול
vacation 🏝️ חופשה
country 🗺️ מדינה
world 🌍 עולם
language 💬 שפה
visitor 🧳 מבקר
tourist 📸 תייר
guide 🧭 מדריך
destination 📍 יעד
compass 🧭 מצפן
pack 🧳 לארוז
travel 🌍 לטייל
fly ✈️ לעוף
land 🛬 לנחות
leave 🛫 לעזוב
arrive 🛬 להגיע
check ✅ לבדוק
follow 👣 ללכת בעקבות
stay 🏨 להישאר
come 👋 לבוא
near 📍 קרוב
far 🔭 רחוק
here 👇 כאן
there 👉 שם
inside 📥 בפנים
outside 📤 בחוץ
ready 👍 מוכן
lost 🧭 אבוד
#town
town 🏘️ עיירה
village 🏡 כפר
farm 🚜 חווה
mail 📬 דואר
stamp 📮 בול
address 📍 כתובת
message 💬 הודעה
news 📰 חדשות
newspaper 🗞️ עיתון
radio 📻 רדיו
internet 🌐 אינטרנט
email 📧 דואר אלקטרוני
hello 👋 שלום
goodbye 👋 להתראות
yes ✅ כן
no ❌ לא
maybe 🤷 אולי
okay 👌 בסדר
thanks 🙏 תודה
excuse 🙏 לסלוח
talk 🗣️ לשוחח
say 💬 לומר
tell 🗣️ לספר
understand 💡 להבין
remember 🧠 לזכור
forget 🤷 לשכוח
agree 👍 להסכים
send 📤 לשלוח
receive 📥 לקבל
invite 💌 להזמין אורח
join 🤝 להצטרף
live 🏠 לגור
borrow 📚 לקחת בהשאלה
lend 🤲 להשאיל
keep 🔒 לשמור
put 📥 לשים
use 🛠️ להשתמש
make 🧑‍🔧 להכין
do ✅ לעשות
begin ▶️ להתחיל
end 🏁 סוף
important ❗ חשוב
different 🔀 שונה
same 🟰 זהה
#story
story 📖 סיפור
tale 📜 מעשייה
king 🤴 מלך
queen 👸 מלכה
prince 🤴 נסיך
princess 👸 נסיכה
castle 🏰 טירה
crown 👑 כתר
knight 🛡️ אביר
shield 🛡️ מגן
sword ⚔️ חרב
dragon 🐉 דרקון
unicorn 🦄 חד־קרן
fairy 🧚 פיה
wizard 🧙 קוסם
witch 🧙‍♀️ מכשפה
magic ✨ קסם
wand 🪄 שרביט
giant 🧌 ענק
monster 👾 מפלצת
ghost 👻 רוח רפאים
alien 👽 חייזר
hero 🦸 גיבור
pirate 🏴‍☠️ שודד ים
treasure 💰 אוצר
chest 🧰 תיבה
jewel 💎 אבן חן
secret 🤫 סוד
adventure 🗺️ הרפתקה
journey 🧳 מסע
cave 🕳️ מערה
doorway 🚪 פתח דלת
shadow 👤 צל
darkness 🌑 חושך
song 🎶 שיר
sing 🎤 לשיר
imagine 💭 לדמיין
believe ✨ להאמין
escape 🏃 לברוח
rescue 🛟 לחלץ
appear 🪄 להופיע
disappear 💨 להיעלם
happen ❗ לקרות
promise 🤞 להבטיח
once 1️⃣ פעם אחת
finally 🏁 לבסוף
"""
}
