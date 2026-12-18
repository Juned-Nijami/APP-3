#!/usr/bin/env python3
"""Adds exercises to Shared/content/exercises.json and copies their drawings.

Run from the repository root:  python3 tools/add_exercises.py <folder with the source art .txt files>
The art comes from the CC BY-SA 4.0 `assets/art/` folder credited in Shared/CREDITS.md. Each file holds
one SVG path per line, one line per frame. Coordinates are rounded to one decimal place, as for the
first twelve drawings. Exercises already in the catalogue are left as they are.

Each row: id, source file, category, level, impact, per side, roles, seconds, primary, secondary,
English name, Arabic name, English steps, Arabic steps.
"""
import json, re, sys, pathlib

W, U, C = ["work"], ["warmup"], ["cooldown"]
ROWS = [
("forward_lunge","forward-lunge","lower",2,"low",True,W,30,["quadriceps","glutes"],["hamstrings","calves"],"Forward Lunge","الاندفاع الأمامي",
 ["Stand tall, then step one foot forward.","Lower until both knees are bent, front knee over the ankle.","Push back to standing and switch legs."],
 ["قف مستقيمًا ثم اخطُ بقدم واحدة إلى الأمام.","انزل حتى تنثني الركبتان، والركبة الأمامية فوق الكاحل.","ادفع للعودة إلى الوقوف ثم بدّل الساق."]),
("lateral_lunge","lateral-lunge","lower",2,"low",True,W,30,["quadriceps","glutes","adductors"],["hamstrings"],"Side Lunge","الاندفاع الجانبي",
 ["Stand with feet together, hands in front of your chest.","Step wide to one side and sit back into that hip.","Push off to return and switch sides."],
 ["قف والقدمان متلاصقتان واليدان أمام الصدر.","اخطُ خطوة واسعة إلى جانب واجلس للخلف على ذلك الورك.","ادفع للعودة ثم بدّل الجانب."]),
("wall_sit","wall-sit","lower",1,"low",False,W,30,["quadriceps"],["glutes","calves"],"Wall Sit","الجلوس على الحائط",
 ["Lean your back flat against a wall.","Slide down until your knees are bent, feet under your knees.","Hold, breathing steadily, then slide back up."],
 ["أسند ظهرك مسطحًا إلى الحائط.","انزلق للأسفل حتى تنثني ركبتاك والقدمان تحت الركبتين.","اثبت وتنفّس بانتظام ثم اصعد."]),
("split_squat","bodyweight-split-squat","lower",2,"low",True,W,30,["quadriceps","glutes"],["hamstrings","calves"],"Split Squat","القرفصاء المنقسمة",
 ["Stand with one foot forward and one back.","Lower straight down until both knees are bent.","Press up through the front foot. Switch legs halfway."],
 ["قف بقدم إلى الأمام وأخرى إلى الخلف.","انزل مباشرة للأسفل حتى تنثني الركبتان.","اصعد بالضغط على القدم الأمامية، وبدّل الساق في منتصف الوقت."]),
("single_leg_glute_bridge","single-leg-glute-bridge","lower",2,"low",True,W,30,["glutes","hamstrings"],["lower_back","abs"],"Single-Leg Glute Bridge","جسر الأرداف بساق واحدة",
 ["Lie on your back with one knee bent and the other leg lifted.","Press through the heel on the floor and lift your hips.","Lower slowly. Switch legs halfway."],
 ["استلقِ على ظهرك مع ثني ركبة ورفع الساق الأخرى.","اضغط بالكعب الذي على الأرض وارفع الوركين.","انزل ببطء، وبدّل الساق في منتصف الوقت."]),
("glute_bridge_march","glute-bridge-march","lower",1,"low",False,W,30,["glutes","hamstrings"],["abs","hip_flexors"],"Glute Bridge March","مسير جسر الأرداف",
 ["Lie on your back, knees bent, and lift your hips.","Keep your hips level and lift one knee towards your chest.","Lower the foot and lift the other knee."],
 ["استلقِ على ظهرك مع ثني الركبتين وارفع الوركين.","حافظ على استواء الوركين وارفع ركبة نحو صدرك.","أنزل القدم وارفع الركبة الأخرى."]),
("donkey_kick","donkey-kick","lower",1,"low",True,W,30,["glutes"],["hamstrings","abs"],"Donkey Kick","ركلة الحمار",
 ["Start on hands and knees with a flat back.","Keep the knee bent and lift one foot towards the ceiling.","Lower with control. Switch legs halfway."],
 ["ابدأ على اليدين والركبتين مع ظهر مستوٍ.","أبقِ الركبة مثنية وارفع قدمًا نحو السقف.","انزل بتحكّم، وبدّل الساق في منتصف الوقت."]),
("fire_hydrant","fire-hydrant","lower",1,"low",True,W,30,["glutes","abductors"],["abs"],"Fire Hydrant","رفع الساق الجانبي على الأربع",
 ["Start on hands and knees with a flat back.","Keep the knee bent and lift one leg out to the side.","Lower with control. Switch legs halfway."],
 ["ابدأ على اليدين والركبتين مع ظهر مستوٍ.","أبقِ الركبة مثنية وارفع ساقًا إلى الجانب.","انزل بتحكّم، وبدّل الساق في منتصف الوقت."]),
("side_leg_raise","side-lying-leg-raise","lower",1,"low",True,W,30,["abductors","glutes"],["obliques"],"Side-Lying Leg Raise","رفع الساق مستلقيًا على الجانب",
 ["Lie on your side with your legs straight and stacked.","Lift the top leg without rolling your hips back.","Lower slowly. Switch sides halfway."],
 ["استلقِ على جانبك والساقان ممدودتان فوق بعضهما.","ارفع الساق العليا دون أن يميل الوركان للخلف.","انزل ببطء، وبدّل الجانب في منتصف الوقت."]),
("curtsy_lunge","curtsy-lunge","lower",2,"low",True,W,30,["glutes","quadriceps"],["adductors","hamstrings"],"Curtsy Lunge","الاندفاع المتقاطع",
 ["Stand tall with your hands on your hips.","Step one foot back and across behind the other, then bend both knees.","Return to standing and switch sides."],
 ["قف مستقيمًا واليدان على الخصر.","ارجع بقدم للخلف متقاطعة خلف الأخرى ثم اثنِ الركبتين.","عد إلى الوقوف ثم بدّل الجانب."]),
("jump_squat","jump-squat","lower",3,"medium",False,W,30,["quadriceps","glutes"],["calves","hamstrings"],"Jump Squat","القرفصاء مع القفز",
 ["Lower into a squat with your chest up.","Push through your feet and jump straight up.","Land softly with bent knees and go into the next squat."],
 ["انزل إلى وضع القرفصاء مع رفع الصدر.","ادفع بقدميك واقفز مباشرة للأعلى.","اهبط بلطف مع ثني الركبتين وانتقل إلى القرفصاء التالية."]),
("push_up","push-up","upper",3,"low",False,W,30,["chest","triceps"],["shoulders","abs"],"Push-Up","تمرين الضغط",
 ["Start in a straight line from head to heels, hands under your shoulders.","Bend your elbows and lower your chest towards the floor.","Press back up, keeping your body straight."],
 ["ابدأ بجسم مستقيم من الرأس إلى الكعبين واليدان تحت الكتفين.","اثنِ المرفقين وأنزل صدرك نحو الأرض.","ادفع للأعلى مع بقاء الجسم مستقيمًا."]),
("wide_push_up","wide-push-up","upper",3,"low",False,W,30,["chest"],["shoulders","triceps","abs"],"Wide Push-Up","الضغط الواسع",
 ["Start in a straight line with your hands wider than your shoulders.","Lower your chest towards the floor.","Press back up, keeping your body straight."],
 ["ابدأ بجسم مستقيم واليدان أوسع من الكتفين.","أنزل صدرك نحو الأرض.","ادفع للأعلى مع بقاء الجسم مستقيمًا."]),
("pike_push_up","pike-push-up","upper",3,"low",False,W,30,["shoulders","triceps"],["chest","abs"],"Pike Push-Up","ضغط الهرم",
 ["From hands and feet, lift your hips high so your body forms a triangle.","Bend your elbows and lower your head towards the floor.","Press back up to the triangle."],
 ["من وضع اليدين والقدمين، ارفع الوركين عاليًا ليشكّل جسمك مثلثًا.","اثنِ المرفقين وأنزل رأسك نحو الأرض.","ادفع للعودة إلى شكل المثلث."]),
("superman","superman","upper",1,"low",False,W,30,["lower_back","upper_back"],["glutes","shoulders"],"Superman","تمرين سوبرمان",
 ["Lie face down with your arms stretched forward.","Lift your arms, chest and legs a little off the floor.","Pause, then lower slowly."],
 ["استلقِ على بطنك والذراعان ممدودتان للأمام.","ارفع الذراعين والصدر والساقين قليلًا عن الأرض.","توقف لحظة ثم انزل ببطء."]),
("reverse_snow_angel","reverse-snow-angel","upper",1,"low",False,W,30,["upper_back","shoulders"],["lower_back"],"Reverse Snow Angel","ملاك الثلج المعكوس",
 ["Lie face down with your arms by your sides, hands just off the floor.","Sweep your arms out and up until they are overhead.","Sweep them back to your sides."],
 ["استلقِ على بطنك والذراعان بجانبك واليدان مرفوعتان قليلًا عن الأرض.","حرّك ذراعيك للخارج وللأعلى حتى تصلا فوق الرأس.","أعدهما إلى جانبيك."]),
("prone_y_raise","prone-y-raise","upper",2,"low",False,W,30,["upper_back","shoulders"],["lower_back"],"Prone Y Raise","رفع الذراعين بشكل Y",
 ["Lie face down with your arms forward in a Y shape, thumbs up.","Lift both arms off the floor, squeezing your shoulder blades.","Lower slowly."],
 ["استلقِ على بطنك والذراعان للأمام بشكل حرف Y والإبهامان للأعلى.","ارفع الذراعين عن الأرض مع ضمّ لوحي الكتف.","انزل ببطء."]),
("inchworm","inchworm","upper",2,"low",False,W,30,["shoulders","abs"],["hamstrings","chest"],"Inchworm","مشية الدودة",
 ["Stand tall, then fold forward and place your hands on the floor.","Walk your hands forward until your body is in a straight line.","Walk your hands back to your feet and stand up."],
 ["قف مستقيمًا ثم انحنِ للأمام وضع يديك على الأرض.","امشِ بيديك للأمام حتى يصبح جسمك في خط مستقيم.","عد بيديك إلى قدميك ثم قف."]),
("crunch","crunch","core",1,"low",False,W,30,["abs"],["obliques"],"Crunch","تمرين المعدة",
 ["Lie on your back, knees bent, hands lightly behind your head.","Curl your shoulders off the floor without pulling on your neck.","Lower slowly."],
 ["استلقِ على ظهرك مع ثني الركبتين واليدان خلف الرأس بخفة.","ارفع كتفيك عن الأرض دون شدّ الرقبة.","انزل ببطء."]),
("bicycle_crunch","bicycle-crunch","core",2,"low",False,W,30,["abs","obliques"],["hip_flexors"],"Bicycle Crunch","تمرين الدراجة",
 ["Lie on your back, hands behind your head, knees lifted.","Bring one elbow towards the opposite knee while the other leg stretches out.","Switch sides in a smooth pedalling motion."],
 ["استلقِ على ظهرك واليدان خلف الرأس والركبتان مرفوعتان.","قرّب مرفقًا من الركبة المعاكسة بينما تمتد الساق الأخرى.","بدّل الجانبين بحركة تبديل سلسة."]),
("reverse_crunch","reverse-crunch","core",2,"low",False,W,30,["abs"],["hip_flexors"],"Reverse Crunch","تمرين المعدة العكسي",
 ["Lie on your back with your knees bent above your hips.","Curl your hips off the floor, bringing your knees towards your chest.","Lower slowly without swinging."],
 ["استلقِ على ظهرك والركبتان مثنيتان فوق الوركين.","ارفع الوركين عن الأرض مقرّبًا الركبتين من الصدر.","انزل ببطء دون تأرجح."]),
("flutter_kick","flutter-kick","core",2,"low",False,W,30,["abs","hip_flexors"],["quadriceps"],"Flutter Kicks","رفرفة الساقين",
 ["Lie on your back with your legs straight and lower back pressed down.","Lift both feet a little off the floor.","Kick up and down in small, quick movements."],
 ["استلقِ على ظهرك والساقان ممدودتان وأسفل الظهر ملتصق بالأرض.","ارفع القدمين قليلًا عن الأرض.","حرّك الساقين للأعلى والأسفل بحركات صغيرة وسريعة."]),
("lying_leg_raise","lying-leg-raise","core",2,"low",False,W,30,["abs","hip_flexors"],["quadriceps"],"Lying Leg Raise","رفع الساقين مستلقيًا",
 ["Lie on your back with your legs straight.","Lift both legs until they point to the ceiling.","Lower slowly, keeping your lower back on the floor."],
 ["استلقِ على ظهرك والساقان ممدودتان.","ارفع الساقين حتى تتجها نحو السقف.","انزل ببطء مع بقاء أسفل الظهر على الأرض."]),
("russian_twist","russian-twist","core",2,"low",False,W,30,["obliques","abs"],["hip_flexors"],"Seated Twist","الدوران جلوسًا",
 ["Sit with your knees bent and lean back a little with a straight back.","Turn your shoulders to one side, hands together.","Turn to the other side at a steady pace."],
 ["اجلس مع ثني الركبتين ومِل للخلف قليلًا بظهر مستقيم.","أدر كتفيك إلى جانب واليدان متشابكتان.","أدر إلى الجانب الآخر بإيقاع ثابت."]),
("side_plank","side-plank","core",2,"low",True,W,30,["obliques"],["abs","shoulders","glutes"],"Side Plank","البلانك الجانبي",
 ["Lie on your side, elbow under your shoulder.","Lift your hips so your body is in a straight line.","Hold. Switch sides halfway."],
 ["استلقِ على جانبك والمرفق تحت الكتف.","ارفع الوركين ليصبح جسمك في خط مستقيم.","اثبت، وبدّل الجانب في منتصف الوقت."]),
("mountain_climber","mountain-climber","cardio",2,"medium",False,W,30,["abs","hip_flexors"],["shoulders","quadriceps"],"Mountain Climbers","متسلق الجبال",
 ["Start in a straight line on your hands and toes.","Bring one knee towards your chest.","Switch legs quickly, keeping your hips low."],
 ["ابدأ بجسم مستقيم على اليدين وأصابع القدمين.","قرّب ركبة من صدرك.","بدّل الساقين بسرعة مع بقاء الوركين منخفضين."]),
("plank_shoulder_tap","plank-shoulder-tap","core",2,"low",False,W,30,["abs","shoulders"],["obliques","chest"],"Plank Shoulder Tap","لمس الكتف في وضع البلانك",
 ["Start in a straight line on your hands and toes, feet apart.","Lift one hand and tap the opposite shoulder.","Switch hands, keeping your hips still."],
 ["ابدأ بجسم مستقيم على اليدين وأصابع القدمين والقدمان متباعدتان.","ارفع يدًا والمس الكتف المعاكس.","بدّل اليدين مع ثبات الوركين."]),
("jumping_jack","jumping-jack","cardio",2,"medium",False,W,30,["calves","shoulders"],["quadriceps","glutes"],"Jumping Jacks","قفز الجاك",
 ["Stand with your feet together and arms by your sides.","Jump your feet apart and raise your arms overhead.","Jump back to the start and repeat."],
 ["قف والقدمان متلاصقتان والذراعان بجانبك.","اقفز مع فتح القدمين ورفع الذراعين فوق الرأس.","اقفز عائدًا إلى البداية وكرّر."]),
("high_knees","high-knees","cardio",2,"medium",False,W,30,["hip_flexors","quadriceps"],["calves","abs"],"High Knees","رفع الركبتين عاليًا",
 ["Stand tall with your arms bent.","Run on the spot, lifting each knee to hip height.","Stay light on your feet and keep your chest up."],
 ["قف مستقيمًا مع ثني الذراعين.","اركض في مكانك رافعًا كل ركبة إلى مستوى الورك.","كن خفيفًا على قدميك وأبقِ صدرك مرفوعًا."]),
("skater_hop","skater-hop","cardio",2,"medium",False,W,30,["glutes","quadriceps"],["calves","abductors"],"Skater Hops","قفزات المتزلج",
 ["Stand on one leg with a slight bend in the knee.","Hop sideways and land softly on the other leg.","Hop back and keep moving side to side."],
 ["قف على ساق واحدة مع ثني خفيف في الركبة.","اقفز جانبًا واهبط بلطف على الساق الأخرى.","اقفز عائدًا واستمر بالحركة من جانب إلى آخر."]),
("toe_touch","toe-touch","mobility",1,"low",False,U,30,["hamstrings"],["lower_back","calves"],"Standing Toe Reach","الوصول إلى أصابع القدم وقوفًا",
 ["Stand tall with your feet hip-width apart.","Fold forward slowly and reach towards your toes with soft knees.","Roll back up to standing and repeat."],
 ["قف مستقيمًا والقدمان بعرض الوركين.","انحنِ للأمام ببطء ومدّ يديك نحو أصابع قدميك مع ركبتين مرتخيتين.","اصعد ببطء إلى الوقوف وكرّر."]),
("lunge_twist","worlds-greatest-stretch","mobility",1,"low",True,U,30,["hip_flexors","upper_back"],["hamstrings","shoulders"],"Lunge with Twist","الاندفاع مع الدوران",
 ["Step into a long lunge and place both hands on the floor.","Reach one arm up to the ceiling, turning your chest.","Bring the hand down and switch sides halfway."],
 ["اخطُ إلى اندفاع طويل وضع يديك على الأرض.","مدّ ذراعًا نحو السقف مع إدارة الصدر.","أنزل اليد، وبدّل الجانب في منتصف الوقت."]),
("childs_pose","childs-pose","mobility",1,"low",False,C,40,["lower_back"],["upper_back","shoulders","glutes"],"Child’s Pose","وضعية الطفل",
 ["Kneel and sit back towards your heels.","Reach your arms forward and rest your forehead down.","Breathe slowly and hold."],
 ["اجثُ على ركبتيك واجلس للخلف نحو كعبيك.","مدّ ذراعيك للأمام وأرح جبهتك.","تنفّس ببطء واثبت."]),
("butterfly_stretch","butterfly-stretch","mobility",1,"low",False,C,40,["adductors"],["glutes","lower_back"],"Butterfly Stretch","تمدد الفراشة",
 ["Sit tall with the soles of your feet together.","Let your knees fall out to the sides.","Lean forward a little with a straight back and hold."],
 ["اجلس مستقيمًا وباطنا القدمين متلاصقان.","دع ركبتيك تنخفضان إلى الجانبين.","مِل قليلًا للأمام بظهر مستقيم واثبت."]),
("hip_flexor_stretch","kneeling-hip-flexor-stretch","mobility",1,"low",True,C,40,["hip_flexors"],["quadriceps","glutes"],"Kneeling Hip Stretch","تمدد الورك على الركبة",
 ["Kneel on one knee with the other foot in front.","Shift your hips forward until you feel a stretch at the front of the hip.","Hold, then switch sides."],
 ["انزل على ركبة واحدة والقدم الأخرى أمامك.","حرّك الوركين للأمام حتى تشعر بتمدد في مقدمة الورك.","اثبت ثم بدّل الجانب."]),
("quad_stretch","standing-quad-stretch","mobility",1,"low",True,C,40,["quadriceps"],["hip_flexors"],"Standing Thigh Stretch","تمدد الفخذ الأمامي وقوفًا",
 ["Stand tall, holding a wall for balance if you like.","Bend one knee and hold the ankle behind you.","Keep your knees close together, hold, then switch legs."],
 ["قف مستقيمًا واستند إلى حائط للتوازن إن شئت.","اثنِ ركبة وأمسك الكاحل خلفك.","أبقِ الركبتين متقاربتين واثبت ثم بدّل الساق."]),
("seated_forward_fold","seated-forward-fold-stretch","mobility",1,"low",False,C,40,["hamstrings"],["lower_back","calves"],"Seated Forward Fold","الانحناء الأمامي جلوسًا",
 ["Sit with both legs straight in front of you.","Hinge forward from the hips and reach towards your feet.","Hold where you feel a gentle stretch."],
 ["اجلس والساقان ممدودتان أمامك.","مِل للأمام من الوركين ومدّ يديك نحو قدميك.","اثبت عند الشعور بتمدد لطيف."]),
("shoulder_stretch","cross-body-shoulder-stretch","mobility",1,"low",True,C,40,["shoulders"],["upper_back"],"Shoulder Stretch","تمدد الكتف",
 ["Bring one arm straight across your chest.","Use the other arm to draw it gently closer.","Hold, then switch arms."],
 ["مدّ ذراعًا مستقيمة عبر صدرك.","استخدم الذراع الأخرى لتقريبها بلطف.","اثبت ثم بدّل الذراع."]),
("calf_stretch","wall-calf-stretch","mobility",1,"low",True,C,40,["calves"],["hamstrings"],"Wall Calf Stretch","تمدد الساق على الحائط",
 ["Place your hands on a wall and step one foot back.","Press the back heel into the floor with the leg straight.","Hold, then switch legs."],
 ["ضع يديك على حائط وأرجع قدمًا للخلف.","اضغط الكعب الخلفي على الأرض والساق مستقيمة.","اثبت ثم بدّل الساق."]),
]

def rounded(path):
    return re.sub(r"-?\d+\.\d+", lambda m: ("%.1f" % float(m.group())).rstrip("0").rstrip(".") if "." in "%.1f" % float(m.group()) else m.group(), path)

def main(source):
    root = pathlib.Path("Shared/content")
    catalog = json.loads((root / "exercises.json").read_text(encoding="utf-8"))
    have = {e["id"] for e in catalog["exercises"]}
    added = 0
    for (eid, src, cat, level, impact, side, roles, sec, prim, secd, en, ar, en_steps, ar_steps) in ROWS:
        if eid in have:
            continue
        frames = [l for l in (pathlib.Path(source) / (src + ".txt")).read_text(encoding="utf-8").split("\n") if l.strip()]
        assert len(frames) == 3, (eid, len(frames))
        (root / "art" / (eid + ".txt")).write_text("\n".join(rounded(f.strip()) for f in frames) + "\n", encoding="utf-8")
        catalog["exercises"].append({
            "id": eid, "name": {"en": en, "ar": ar}, "instructions": {"en": en_steps, "ar": ar_steps},
            "category": cat, "primaryMuscles": prim, "secondaryMuscles": secd, "level": level, "impact": impact,
            "mode": "timed", "defaultDurationSec": sec, "defaultReps": None, "perSide": side, "roles": roles,
            "illustration": {"asset": eid, "frames": 3, "credit": "workout_guide"},
        })
        added += 1
    (root / "exercises.json").write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("added", added, "total", len(catalog["exercises"]))

if __name__ == "__main__":
    main(sys.argv[1])
