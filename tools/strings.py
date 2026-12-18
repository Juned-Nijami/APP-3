#!/usr/bin/env python3
"""Source of truth for the app's English and Arabic text.

Run from the repository root:  python3 tools/strings.py
It rewrites FitStart/Resources/Localizable.xcstrings and reports keys used in Swift code that have
no text here, and keys here that no code uses. Edit this file, not the catalog, so the two never drift.

A value is (english, arabic). Either side may be a dict of plural forms
(zero, one, two, few, many, other) for keys with one number.
"""
import json, re, subprocess, sys
S = {
"tab.today":("Today","اليوم"),"tab.plan":("Plan","الخطة"),"tab.progress":("Progress","التقدم"),"tab.settings":("Settings","الإعدادات"),
"common.continue":("Continue","متابعة"),"common.done":("Done","تم"),"common.ok":("OK","حسنًا"),"common.cancel":("Cancel","إلغاء"),"common.save":("Save","حفظ"),
"error.content.title":("The workout content could not be loaded","تعذّر تحميل محتوى التمارين"),
"onboarding.welcome.title":("A short home workout, every day","تمرين منزلي قصير كل يوم"),
"onboarding.welcome.message":("10 to 20 minutes, no equipment, and a clear 4-week plan built for you.","من 10 إلى 20 دقيقة، بدون أدوات، مع خطة واضحة لأربعة أسابيع مصممة لك."),
"onboarding.welcome.start":("Get started","ابدأ الآن"),
"onboarding.goals.title":("What are your goals?","ما أهدافك؟"),
"onboarding.goals.subtitle":("Pick one, or combine two in a single plan.","اختر هدفًا واحدًا، أو اجمع هدفين في خطة واحدة."),
"onboarding.goals.combined":("Combined plan: your workouts will alternate between both goals in one calendar.","خطة مدمجة: ستتناوب تمارينك بين الهدفين في تقويم واحد."),
"goal.strength.title":("Build strength","بناء القوة"),"goal.strength.detail":("Firmer legs, arms and core","ساقان وذراعان وجذع أقوى"),
"goal.moveMore.title":("Move more","حركة أكثر"),"goal.moveMore.detail":("A daily habit that sticks","عادة يومية تستمر"),
"goal.mobility.title":("Mobility and balance","المرونة والتوازن"),"goal.mobility.detail":("Move more freely","تحرّك بحرية أكبر"),
"goal.general.title":("General fitness","لياقة عامة"),"goal.general.detail":("A bit of everything","قليل من كل شيء"),
"onboarding.level.title":("How active are you now?","ما مستوى نشاطك حاليًا؟"),
"onboarding.level.1.title":("New to exercise","جديد على التمارين"),"onboarding.level.1.detail":("About 10 minutes, gentle pace","نحو 10 دقائق بإيقاع هادئ"),
"onboarding.level.2.title":("Getting back into it","أعود إلى التمارين"),"onboarding.level.2.detail":("About 15 minutes","نحو 15 دقيقة"),
"onboarding.level.3.title":("Already active","نشيط بالفعل"),"onboarding.level.3.detail":("About 20 minutes","نحو 20 دقيقة"),
"onboarding.days.title":("How many days per week?","كم يومًا في الأسبوع؟"),
"onboarding.days.subtitle":("Rest days never break your streak.","أيام الراحة لا تقطع سلسلتك."),
"onboarding.reminder.title":("When should we remind you?","متى نذكّرك؟"),
"onboarding.reminder.subtitle":("One reminder on training days. You can change it later.","تذكير واحد في أيام التمرين. يمكنك تغييره لاحقًا."),
"disclaimer.title":("Before you start","قبل أن تبدأ"),
"disclaimer.body":("This app provides general fitness guidance and is not medical advice. Consult your doctor before starting any exercise programme, especially if you have a health condition, an injury, or have been inactive. Stop if you feel pain or dizziness.","يقدّم هذا التطبيق إرشادات لياقة عامة وليس نصيحة طبية. استشر طبيبك قبل بدء أي برنامج تمارين، خاصة إذا كانت لديك حالة صحية أو إصابة أو كنت غير نشيط لفترة. توقف إذا شعرت بألم أو دوار."),
"disclaimer.accept":("I understand","فهمت"),
"onboarding.ready.title":("Your plan is ready","خطتك جاهزة"),
"onboarding.ready.week1":("Your first week","أسبوعك الأول"),
"onboarding.ready.start":("Start week 1","ابدأ الأسبوع الأول"),
"onboarding.error.title":("The plan could not be created","تعذّر إنشاء الخطة"),
"onboarding.error.message":("Please go back and check your answers.","يُرجى الرجوع والتحقق من إجاباتك."),
"today.header.due":("Today’s workout","تمرين اليوم"),"today.header.bonus":("Optional: train anyway","اختياري: تمرّن على أي حال"),
"today.start":("Start workout","ابدأ التمرين"),"today.seeExercises":("See the exercises","عرض التمارين"),"today.nextUp":("Next up","التالي"),
"today.done.title":("Done for today","أنجزت تمرين اليوم"),"today.done.message":("Nice work. Your next workout is ready on your next training day.","عمل رائع. تمرينك التالي جاهز في يوم التمرين القادم."),
"today.rest.title":("Rest day","يوم راحة"),"today.rest.message":("Recovery is part of the plan. Your streak is safe.","الراحة جزء من الخطة. سلسلتك بأمان."),
"today.locked.title":("Week 1 complete","اكتمل الأسبوع الأول"),"today.locked.message":("Unlock weeks 2 to 4 to keep your plan going.","افتح الأسابيع من 2 إلى 4 لتواصل خطتك."),
"paywall.open":("See plans","عرض الباقات"),"paywall.title":("Keep your plan going","واصل خطتك"),
"paywall.message":("Week 1 is free. Unlock weeks 2 to 4 and every plan after that.","الأسبوع الأول مجاني. افتح الأسابيع من 2 إلى 4 وكل الخطط التالية."),
"paywall.benefit.weeks":("All four weeks of your plan","الأسابيع الأربعة كاملة من خطتك"),"paywall.benefit.plans":("A new 4-week plan whenever you finish one","خطة جديدة لأربعة أسابيع كلما أنهيت واحدة"),
"paywall.benefit.offline":("Works fully offline","يعمل بالكامل بدون اتصال"),"settings.data":("Your data","بياناتك"),"data.export":("Export my data","تصدير بياناتي"),"data.export.preview":("Workout data","بيانات التمارين"),
"data.export.footer":("Creates a file with your plan, workouts and weight entries. Nothing leaves this device unless you share the file.","ينشئ ملفًا يحتوي على خطتك وتمارينك وقراءات وزنك. لا شيء يغادر هذا الجهاز إلا إذا شاركت الملف."),
"data.erase":("Erase all data","مسح كل البيانات"),"data.erase.footer":("Removes your plan, history, weight log and reminders from this device. Subscriptions are not affected.","يزيل خطتك وسجلك وسجل الوزن والتذكيرات من هذا الجهاز. الاشتراكات لا تتأثر."),
"data.erase.confirm.title":("Erase all data?","مسح كل البيانات؟"),"data.erase.confirm.message":("This cannot be undone.","لا يمكن التراجع عن هذا الإجراء."),"data.erase.confirm.action":("Erase everything","مسح كل شيء"),
"coach.title":("Coach","المدرب"),
"home.greeting.morning":("Good morning","صباح الخير"),"home.greeting.afternoon":("Good afternoon","نهارك سعيد"),"home.greeting.evening":("Good evening","مساء الخير"),
"home.week.title":("This week","هذا الأسبوع"),"home.steps":("Steps","الخطوات"),"home.steps.connect":("Turn on steps","تفعيل الخطوات"),
"settings.steps":("Show steps","عرض الخطوات"),"settings.steps.goal":("Daily step goal","هدف الخطوات اليومي"),
"settings.steps.footer":("Reads today’s step count from Apple Health for the home screen. The number is not saved by the app and never leaves this device.","يقرأ عدد خطوات اليوم من تطبيق «صحتي» لعرضه في الشاشة الرئيسية. لا يحفظ التطبيق هذا الرقم ولا يغادر جهازك أبدًا."),"home.week.position %lld %lld":("Week %1$lld of %2$lld","الأسبوع %1$lld من %2$lld"),
"coach.firstWorkout":("Your first workout is ready. Start at a pace that feels comfortable.","تمرينك الأول جاهز. ابدأ بإيقاع مريح لك."),
"coach.backOnTrack":("Your plan waited for you. Today’s workout picks up where you left off.","خطتك بانتظارك. تمرين اليوم يكمل من حيث توقفت."),
"coach.restDay":("Today is a rest day in your plan. A short walk is always welcome.","اليوم يوم راحة في خطتك. نزهة قصيرة مرحّب بها دائمًا."),
"coach.onTrack %lld %lld":("%1$lld of %2$lld workouts done this week.","أنجزت %1$lld من %2$lld تمارين هذا الأسبوع."),
"coach.weekDone":("Every planned workout this week is done.","أنجزت كل تمارين هذا الأسبوع المخططة."),

"history.title":("Workout history","سجل التمارين"),"history.empty.title":("No workouts yet","لا توجد تمارين بعد"),"history.empty.message":("Finished workouts appear here.","تظهر هنا التمارين المكتملة."),
"common.close":("Close","إغلاق"),"settings.subscription.manage":("Manage subscription","إدارة الاشتراك"),
"today.finished.title":("Plan complete","اكتملت الخطة"),"today.finished.message":("You finished all four weeks.","أنهيت الأسابيع الأربعة كلها."),
"session.duration":("Duration","المدة"),"session.rounds":("Rounds","الجولات"),"session.goal":("Goal","الهدف"),
"unit.seconds %lld":("%lld s","%lld ث"),"unit.kg %@":("%@ kg","%@ كغ"),"unit.lb %@":("%@ lb","%@ رطل"),
"plan.week %lld":("Week %lld","الأسبوع %lld"),"plan.free":("Free","مجاني"),
"plan.combined":("Combined plan: workouts alternate between your two goals.","خطة مدمجة: تتناوب التمارين بين هدفيك."),
"status.done":("Completed","مكتمل"),"status.next":("Next workout","التمرين التالي"),"status.upcoming":("Upcoming","قادم"),"status.locked":("Locked","مقفل"),
"widget.due":("Workout today","تمرين اليوم"),"widget.streak":("Streak","السلسلة"),"widget.week":("This week","هذا الأسبوع"),"widget.minutes":("Min this week","دقائق الأسبوع"),
"live.work":("Work","تمرين"),"live.rest":("Rest","راحة"),"live.paused":("Paused","متوقف مؤقتًا"),
"focus.fullBody":("Full Body","الجسم كاملًا"),"focus.lower":("Legs & Glutes","الساقان والأرداف"),"focus.upperCore":("Upper Body & Core","الجزء العلوي والجذع"),
"role.warmup":("Warm-up","الإحماء"),"role.work":("Workout","التمرين"),"role.cooldown":("Cool-down","التهدئة"),
"exercise.muscles":("Muscles worked","العضلات المستهدفة"),"exercise.muscles.primary":("Primary","أساسية"),"exercise.muscles.secondary":("Secondary","مساعدة"),
"exercise.howTo":("How to do it","طريقة الأداء"),
"exercise.note":("Move within a range that feels comfortable, and stop if you feel pain.","تحرّك ضمن مدى مريح لك، وتوقف إذا شعرت بألم."),
"player.getReady":("Get ready","استعد"),"player.restNext":("Rest · up next","راحة · التالي"),
"player.position %lld %lld":("%1$lld of %2$lld","%1$lld من %2$lld"),
"player.plus15":("+15 s","+15 ث"),"player.close":("End workout","إنهاء التمرين"),"player.progress":("Workout progress","تقدم التمرين"),"player.timeLeft":("Time left","الوقت المتبقي"),
"player.previous":("Previous exercise","التمرين السابق"),"player.skip":("Skip","تخطي"),"player.pause":("Pause","إيقاف مؤقت"),"player.resume":("Resume","متابعة"),
"player.quit.title":("End this workout?","هل تريد إنهاء هذا التمرين؟"),"player.quit.message":("Progress in this session will be lost.","سيُفقد تقدم هذه الجلسة."),
"player.quit.confirm":("End workout","إنهاء التمرين"),"player.quit.resume":("Keep going","متابعة التمرين"),
"summary.title":("Workout complete","اكتمل التمرين"),"summary.minutes":("Minutes","الدقائق"),"summary.exercises":("Exercises","التمارين"),
"summary.skipped.title":("Workout skipped","تم تخطي التمرين"),"summary.skipped.message":("Every exercise was skipped, so this one was not counted. It will be waiting for you.","تم تخطي كل التمارين، لذلك لم يُحتسب هذا التمرين. سيبقى بانتظارك."),
"progress.currentStreak":("Current streak","السلسلة الحالية"),"progress.bestStreak":("Best streak","أفضل سلسلة"),"progress.totalMinutes":("Total minutes","إجمالي الدقائق"),"progress.workouts":("Workouts","التمارين"),
"progress.calendar":("Your 4 weeks","أسابيعك الأربعة"),"progress.calendar.footer":("Circled days are training days. Rest days never break your streak.","الأيام المحاطة بدائرة هي أيام التمرين. أيام الراحة لا تقطع سلسلتك."),
"calendar.done":("Workout completed","اكتمل التمرين"),"calendar.rest":("Rest day","يوم راحة"),"calendar.today":("Today, training day","اليوم، يوم تمرين"),"calendar.missed":("Missed","فائت"),"calendar.planned":("Training day","يوم تمرين"),
"progress.muscles":("Muscles trained this week","العضلات التي درّبتها هذا الأسبوع"),"progress.muscles.empty":("Complete a workout to see your muscles here.","أكمل تمرينًا لترى عضلاتك هنا."),
"progress.weight":("Weight log","سجل الوزن"),"progress.weight.add":("Add weight","إضافة وزن"),"progress.weight.empty":("Optional. Add an entry to track changes over time.","اختياري. أضف قراءة لمتابعة التغيّر مع الوقت."),
"progress.weight.field.kg":("Weight in kg","الوزن بالكيلوغرام"),"progress.weight.field.lb":("Weight in lb","الوزن بالرطل"),"progress.weight.date":("Date","التاريخ"),
"settings.reminder":("Daily reminder","التذكير اليومي"),"settings.reminder.time":("Reminder time","وقت التذكير"),
"settings.reminder.footer":("One reminder on each training day.","تذكير واحد في كل يوم تمرين."),
"settings.reminder.denied":("Notifications are turned off for this app. Allow them in iOS Settings to get reminders.","الإشعارات متوقفة لهذا التطبيق. اسمح بها من إعدادات iOS لتصلك التذكيرات."),
"settings.units":("Units","الوحدات"),"settings.units.metric":("Metric (kg)","متري (كغ)"),"settings.units.imperial":("Imperial (lb)","إمبراطوري (رطل)"),
"settings.sound":("Sound cues","التنبيهات الصوتية"),"settings.language":("Language","اللغة"),"settings.language.footer":("The language is changed in iOS Settings.","تُغيَّر اللغة من إعدادات iOS."),
"settings.subscription":("Subscription","الاشتراك"),"settings.subscription.plan":("Current plan","الباقة الحالية"),"settings.subscription.free":("Free (week 1)","مجاني (الأسبوع الأول)"),"settings.subscription.pro":("Pro active","برو مفعّل"),
"settings.about":("About","حول"),"settings.privacy":("Privacy policy","سياسة الخصوصية"),"settings.terms":("Terms of use","شروط الاستخدام"),"settings.credits":("Credits","حقوق الصور"),
"credits.illustrations":("Exercise illustrations","رسومات التمارين"),"credits.licence":("Licence","الرخصة"),
"reminder.title":("Time for today’s workout","حان وقت تمرين اليوم"),"reminder.body":("10 to 20 minutes, no equipment. Your plan is ready.","من 10 إلى 20 دقيقة، بدون أدوات. خطتك جاهزة."),
}
M = {"quadriceps":("Quadriceps","عضلات الفخذ الأمامية"),"hamstrings":("Hamstrings","عضلات الفخذ الخلفية"),"glutes":("Glutes","الأرداف"),"calves":("Calves","السمانة"),
"hip_flexors":("Hip flexors","عضلات ثني الورك"),"adductors":("Inner thighs","الفخذ الداخلي"),"abductors":("Outer hips","الورك الخارجي"),"abs":("Abs","عضلات البطن"),"obliques":("Obliques","عضلات البطن الجانبية"),
"lower_back":("Lower back","أسفل الظهر"),"upper_back":("Upper back","أعلى الظهر"),"chest":("Chest","الصدر"),"shoulders":("Shoulders","الكتفان"),"biceps":("Biceps","العضلة ذات الرأسين"),
"triceps":("Triceps","العضلة ثلاثية الرؤوس"),"forearms":("Forearms","الساعدان"),"neck":("Neck","الرقبة")}
for k,v in M.items(): S["muscle."+k]=v
def plural_ar(zero, one, two, few, many, other):
    return {"zero":zero,"one":one,"two":two,"few":few,"many":many,"other":other}
S.update({
"legal.privacy.body":('Last updated: 18 December 2026\n\nThis app is designed to work without collecting your personal data.\n\n**What the app stores**\n• Your answers from setup: goals, activity level, days per week, reminder time and units.\n• Your plan, the workouts you finish (date, duration, number of exercises) and, if you choose to add them, your weight entries.\nAll of this is stored only on your device, in the app’s own storage, which iOS encrypts while your device is locked.\n• If you turn on Steps, the app reads today’s step count from Apple Health to show it on the home screen. The app does not save this number, and the number never leaves your device.\n• If you turn on Heart rate, the app reads your heart rate readings from Apple Health to show them on the Progress screen. The app does not save them. They are added to a progress report only if you choose that, and a report leaves your device only when you share it yourself.\n• If you turn on Save workouts to Health, the app writes each finished workout (its type, start time and end time) to Apple Health, where Apple’s own privacy rules apply. Nothing else is written to Health, and you can delete these workouts in the Health app.\n\n**What leaves your device**\n• Nothing is sent to us or to anyone else. The app has no account, no server, no analytics, no advertising and no tracking.\n• Your device backup (iCloud or computer) includes the app’s data, so you can restore it on a new device. These backups are managed by Apple and by you.\n• If you export your data or share a progress report, the file goes only where you choose to share it.\n• Purchases are handled by Apple. We never receive your payment details.\n\n**Notifications**\nIf you allow them, the app schedules workout reminders on your device. They contain no personal data.\n\n**Your choices**\n• Settings → Your data → Export my data creates a copy of everything the app stores.\n• Settings → Your data → Erase all data deletes it from this device. Deleting the app also deletes it.\n\n**Health information**\nThe app is not a medical device and does not collect health records. Weight entries are optional.\n\n**Children**\nThe app is not directed at children under 13.\n\n**Changes**\nIf this policy changes, the new version comes with an app update and a new date.\n\n**Contact**\nUse the support link on the app’s App Store page.','آخر تحديث: 18 ديسمبر 2026\n\nصُمّم هذا التطبيق ليعمل دون جمع بياناتك الشخصية.\n\n**ما الذي يحفظه التطبيق**\n• إجاباتك عند الإعداد: الأهداف ومستوى النشاط وعدد الأيام في الأسبوع ووقت التذكير والوحدات.\n• خطتك والتمارين التي تُنهيها (التاريخ والمدة وعدد التمارين)، وقراءات وزنك إن اخترت إضافتها.\nكل ذلك محفوظ على جهازك فقط، في مساحة التخزين الخاصة بالتطبيق، ويشفّرها نظام iOS عندما يكون جهازك مقفلًا.\n• إذا فعّلت الخطوات، يقرأ التطبيق عدد خطوات اليوم من تطبيق «صحتي» لعرضه في الشاشة الرئيسية. لا يحفظ التطبيق هذا الرقم، ولا يغادر الرقم جهازك أبدًا.\n• إذا فعّلت معدل نبض القلب، يقرأ التطبيق قراءات نبض القلب من تطبيق «صحتي» لعرضها في شاشة التقدم. لا يحفظها التطبيق. تُضاف إلى تقرير التقدم فقط إذا اخترت ذلك، ولا يغادر التقرير جهازك إلا عندما تشاركه بنفسك.\n• إذا فعّلت حفظ التمارين في «صحتي»، يكتب التطبيق كل تمرين مكتمل (نوعه ووقت بدايته ونهايته) في تطبيق «صحتي»، حيث تنطبق قواعد الخصوصية الخاصة بـ Apple. لا يُكتب أي شيء آخر في «صحتي»، ويمكنك حذف هذه التمارين من تطبيق «صحتي».\n\n**ما الذي يغادر جهازك**\n• لا يُرسَل أي شيء إلينا أو إلى أي جهة أخرى. لا يوجد في التطبيق حساب أو خادم أو تحليلات أو إعلانات أو تتبّع.\n• تتضمن النسخة الاحتياطية لجهازك (على iCloud أو على الكمبيوتر) بيانات التطبيق، لتتمكن من استعادتها على جهاز جديد. تديرها Apple وتديرها أنت.\n• إذا صدّرت بياناتك، فلا يذهب الملف إلا إلى حيث تختار مشاركته.\n• تتولى Apple عمليات الشراء، ولا نتلقى بيانات الدفع الخاصة بك.\n\n**الإشعارات**\nإذا سمحت بها، يجدول التطبيق تذكيرات التمارين على جهازك. لا تحتوي هذه التذكيرات على أي بيانات شخصية.\n\n**خياراتك**\n• الإعدادات ← بياناتك ← تصدير بياناتي: ينشئ نسخة من كل ما يحفظه التطبيق.\n• الإعدادات ← بياناتك ← مسح كل البيانات: يحذفها من هذا الجهاز. ويؤدي حذف التطبيق أيضًا إلى حذفها.\n\n**المعلومات الصحية**\nالتطبيق ليس جهازًا طبيًا ولا يجمع سجلات صحية. إضافة قراءات الوزن اختيارية.\n\n**الأطفال**\nالتطبيق غير موجّه للأطفال دون سن 13 عامًا.\n\n**التغييرات**\nإذا تغيّرت هذه السياسة، تأتي النسخة الجديدة مع تحديث للتطبيق وتاريخ جديد.\n\n**التواصل**\nاستخدم رابط الدعم في صفحة التطبيق على App Store.'),
"legal.terms.body":('Last updated: 16 December 2026\n\n**1. Not medical advice.** The app provides general fitness guidance for healthy adults. It does not diagnose, treat or prevent any condition. Consult your doctor before starting any exercise programme. Stop if you feel pain, dizziness or shortness of breath. You exercise at your own risk.\n\n**2. Subscriptions.** Week 1 of your first plan is free. Continuing needs a monthly or yearly subscription, each with a 7-day free trial for new subscribers. Payment is charged to your Apple ID when the trial ends. The subscription renews automatically unless you cancel at least 24 hours before the end of the current period. You can manage or cancel it in your Apple ID settings or in Settings → Subscription. Refunds are handled by Apple.\n\n**3. Licence.** Your use of the app is also governed by Apple’s Standard Licensed Application End User License Agreement (EULA).\n\n**4. Content.** Exercise illustrations belong to their authors and are used under the CC BY-SA 4.0 licence; see Credits.\n\n**5. No warranty.** The app is provided as is. To the extent permitted by law, we are not liable for injury or loss arising from use of the app.\n\n**6. Changes.** These terms may change with an app update; the date above shows the latest version.\n\n**Contact:** use the support link on the app’s App Store page.','آخر تحديث: 16 ديسمبر 2026\n\n**1. ليست نصيحة طبية.** يقدّم التطبيق إرشادات لياقة عامة للبالغين الأصحاء، ولا يشخّص أي حالة أو يعالجها أو يقي منها. استشر طبيبك قبل بدء أي برنامج تمارين، وتوقف إذا شعرت بألم أو دوار أو ضيق في التنفس. تمارس التمارين على مسؤوليتك.\n\n**2. الاشتراكات.** الأسبوع الأول من خطتك الأولى مجاني. تتطلب المتابعة اشتراكًا شهريًا أو سنويًا، ولكلٍّ منهما تجربة مجانية لمدة 7 أيام للمشتركين الجدد. يُخصم المبلغ من حساب Apple عند انتهاء التجربة. يتجدد الاشتراك تلقائيًا ما لم تُلغِه قبل 24 ساعة على الأقل من نهاية الفترة الحالية. يمكنك إدارته أو إلغاؤه من إعدادات حساب Apple أو من الإعدادات ← الاشتراك. تتولى Apple طلبات الاسترداد.\n\n**3. الترخيص.** يخضع استخدامك للتطبيق أيضًا لاتفاقية ترخيص المستخدم النهائي القياسية من Apple \u200f(EULA).\n\n**4. المحتوى.** رسومات التمارين ملك لأصحابها وتُستخدم بموجب رخصة CC BY-SA 4.0، راجع صفحة حقوق الصور.\n\n**5. دون ضمان.** يُقدَّم التطبيق «كما هو». وبالقدر الذي يسمح به القانون، لا نتحمل المسؤولية عن أي إصابة أو خسارة ناتجة عن استخدام التطبيق.\n\n**6. التغييرات.** قد تتغير هذه الشروط مع تحديث للتطبيق، ويوضح التاريخ أعلاه أحدث نسخة.\n\n**التواصل:** استخدم رابط الدعم في صفحة التطبيق على App Store.'),
"unit.minutes %lld":({"one":"%lld min","other":"%lld min"},
    plural_ar("%lld دقيقة","دقيقة واحدة","دقيقتان","%lld دقائق","%lld دقيقة","%lld دقيقة")),
"count.exercises %lld":({"one":"%lld exercise","other":"%lld exercises"},
    plural_ar("لا تمارين","تمرين واحد","تمرينان","%lld تمارين","%lld تمرينًا","%lld تمرين")),
"onboarding.ready.perWeek %lld":({"one":"%lld workout a week for 4 weeks.","other":"%lld workouts a week for 4 weeks."},
    plural_ar("%lld تمرين في الأسبوع لمدة 4 أسابيع.","تمرين واحد في الأسبوع لمدة 4 أسابيع.","تمرينان في الأسبوع لمدة 4 أسابيع.","%lld تمارين في الأسبوع لمدة 4 أسابيع.","%lld تمرينًا في الأسبوع لمدة 4 أسابيع.","%lld تمرين في الأسبوع لمدة 4 أسابيع.")),
"onboarding.ready.length %lld":({"one":"About %lld minute each.","other":"About %lld minutes each."},
    plural_ar("نحو %lld دقيقة لكل تمرين.","نحو دقيقة واحدة لكل تمرين.","نحو دقيقتين لكل تمرين.","نحو %lld دقائق لكل تمرين.","نحو %lld دقيقة لكل تمرين.","نحو %lld دقيقة لكل تمرين.")),
"coach.keepStreak %lld":({"one":"You are on a %lld-day streak. Today’s workout keeps it going.","other":"You are on a %lld-day streak. Today’s workout keeps it going."},
    plural_ar("سلسلتك الآن %lld يوم. تمرين اليوم يبقيها مستمرة.","سلسلتك الآن يوم واحد. تمرين اليوم يبقيها مستمرة.","سلسلتك الآن يومان. تمرين اليوم يبقيها مستمرة.","سلسلتك الآن %lld أيام. تمرين اليوم يبقيها مستمرة.","سلسلتك الآن %lld يومًا. تمرين اليوم يبقيها مستمرة.","سلسلتك الآن %lld يوم. تمرين اليوم يبقيها مستمرة.")),
"coach.milestone %lld":({"one":"%lld workout completed in total.","other":"%lld workouts completed in total."},
    plural_ar("أكملت %lld تمرين في المجموع.","أكملت تمرينًا واحدًا في المجموع.","أكملت تمرينين في المجموع.","أكملت %lld تمارين في المجموع.","أكملت %lld تمرينًا في المجموع.","أكملت %lld تمرين في المجموع.")),
"credits.bodyMap":("Body map","خريطة الجسم"),
"settings.figure":("Body map figure","شكل خريطة الجسم"),"settings.figure.male":("Male","ذكر"),"settings.figure.female":("Female","أنثى"),
"error.store.title":("Your data could not be opened","تعذّر فتح بياناتك"),
"error.store.message":("Nothing has been deleted. Please update the app, or contact support through the App Store page.","لم يُحذف أي شيء. يُرجى تحديث التطبيق أو التواصل مع الدعم عبر صفحة التطبيق على App Store."),
"recovery.title":("Your plan could not be loaded","تعذّر تحميل خطتك"),
"recovery.message":("Your history and weight log are safe. Build a new plan to carry on.","سجلك وسجل الوزن بأمان. أنشئ خطة جديدة لتواصل."),
"recovery.startOver":("Build a new plan","إنشاء خطة جديدة"),
"today.resume":("Resume workout","متابعة التمرين"),
"nextPlan.title":("Your next 4 weeks","أسابيعك الأربعة القادمة"),
"nextPlan.stepUp":("Step up a level","الانتقال إلى مستوى أعلى"),
"nextPlan.repeat":("Repeat this level","تكرار هذا المستوى"),
"nextPlan.footer":("Same goals and days per week. To change them, use Settings → New plan.","الأهداف وعدد الأيام نفسها. لتغييرها استخدم الإعدادات ← خطة جديدة."),
"nextPlan.footer.pro":("New plans are part of Pro.","الخطط الجديدة جزء من الاشتراك برو."),
"settings.plan":("Plan","الخطة"),"settings.plan.current":("Current level","المستوى الحالي"),
"settings.plan.level %lld":("Level %lld","المستوى %lld"),
"settings.plan.new":("New plan","خطة جديدة"),
"settings.plan.footer":("Choose new goals, level or days. Your streak, history and weight log are kept.","اختر أهدافًا أو مستوى أو أيامًا جديدة. تبقى سلسلتك وسجلك وسجل الوزن كما هي."),
"settings.appearance":("Appearance","المظهر"),"settings.appearance.system":("System","حسب النظام"),"settings.appearance.light":("Light","فاتح"),"settings.appearance.dark":("Dark","داكن"),
"player.announce.work %@":("Start: %@","ابدأ: %@"),
"player.announce.rest %@":("Rest. Next: %@","راحة. التالي: %@"),
})

S.update({
"tab.play":("Play","تمرّن"),
"play.quick.title":("Quick workouts","تمارين سريعة"),"play.quick.subtitle":("5 to 20 minutes, any time. No plan needed.","من 5 إلى 20 دقيقة في أي وقت، بدون خطة."),
"play.quick.tag":("Quick workout","تمرين سريع"),
"play.preset.wake":("Wake-up","تنشيط الصباح"),"play.preset.core":("Core and arms","الجذع والذراعان"),"play.preset.legs":("Leg day","يوم الساقين"),
"play.preset.full":("Whole body","الجسم كله"),"play.preset.strong":("Strong legs","ساقان أقوى"),"play.preset.max":("Full session","جلسة كاملة"),
"play.build.title":("Build your own","صمّم تمرينك"),"play.build.focus":("Focus","التركيز"),
"play.repeat":("Repeat your last quick workout","كرّر آخر تمرين سريع"),
"play.footer":("Quick workouts count towards your minutes, streak and badges. They do not replace the workouts of your plan. Workouts up to 10 minutes are free.","تُحتسب التمارين السريعة ضمن دقائقك وسلسلتك وشاراتك، ولا تحلّ محل تمارين خطتك. التمارين حتى 10 دقائق مجانية."),
"library.title":("Exercise library","مكتبة التمارين"),"library.subtitle":("Every exercise, with steps and muscles","كل التمارين مع الخطوات والعضلات"),
"library.search":("Search exercises","ابحث في التمارين"),"library.filter":("Show","عرض"),"library.filter.all":("All exercises","كل التمارين"),"library.filter.favorites":("Favourites","المفضلة"),
"library.favorite":("Add to favourites","إضافة إلى المفضلة"),"library.unfavorite":("Remove from favourites","إزالة من المفضلة"),
"library.empty":("No exercises found","لا توجد تمارين مطابقة"),"library.empty.favorites":("No favourites yet","لا توجد مفضلة بعد"),
"category.lower":("Legs and glutes","الساقان والأرداف"),"category.upper":("Upper body","الجزء العلوي"),"category.core":("Core","الجذع"),"category.cardio":("Cardio","تمارين القلب"),"category.mobility":("Mobility","المرونة"),
"badge.title":("Badges","الشارات"),"badge.subtitle":("Earned from your own workouts.","تكسبها من تمارينك."),
"badge.earnedCount %lld %lld":("%1$lld of %2$lld earned","%1$lld من %2$lld مكتسبة"),"badge.earned":("Earned","مكتسبة"),
"badge.progress %lld %lld":("%1$lld of %2$lld","%1$lld من %2$lld"),
"badge.firstWorkout":("First workout","أول تمرين"),"badge.workouts10":("10 workouts","10 تمارين"),"badge.workouts25":("25 workouts","25 تمرينًا"),"badge.workouts50":("50 workouts","50 تمرينًا"),"badge.workouts100":("100 workouts","100 تمرين"),
"badge.streak3":("3-day streak","سلسلة 3 أيام"),"badge.streak7":("7-day streak","سلسلة 7 أيام"),"badge.streak14":("14-day streak","سلسلة 14 يومًا"),"badge.streak30":("30-day streak","سلسلة 30 يومًا"),
"badge.minutes60":("60 active minutes","60 دقيقة نشطة"),"badge.minutes300":("300 active minutes","300 دقيقة نشطة"),"badge.minutes1000":("1,000 active minutes","1000 دقيقة نشطة"),
"badge.perfectWeek":("A full week","أسبوع كامل"),"badge.perfectWeeks4":("4 full weeks","4 أسابيع كاملة"),"badge.planDone":("Plan finished","إكمال الخطة"),"badge.quick5":("5 quick workouts","5 تمارين سريعة"),
"graph.activity":("Activity","النشاط"),"graph.range":("Time range","الفترة"),"graph.range.week":("7 days","7 أيام"),"graph.range.month":("30 days","30 يومًا"),"graph.range.quarter":("12 weeks","12 أسبوعًا"),
"graph.metric":("Show","عرض"),"graph.style":("Graph type","نوع الرسم"),"graph.style.bar":("Bars","أعمدة"),"graph.style.line":("Line","خط"),"graph.style.area":("Area","مساحة"),
"graph.heat.title":("Last 16 weeks","آخر 16 أسبوعًا"),"graph.heat.footer":("One square per day, Monday at the top. Darker means more active minutes.","مربع لكل يوم، والاثنين في الأعلى. اللون الأغمق يعني دقائق نشطة أكثر."),
"graph.heat.less":("Less","أقل"),"graph.heat.more":("More","أكثر"),
"graph.heat.summary %lld %lld":("%1$lld active days in the last %2$lld weeks","%1$lld يومًا نشطًا في آخر %2$lld أسبوعًا"),
"graph.focus":("Workout types","أنواع التمارين"),
"heart.title":("Heart rate","معدل نبض القلب"),"heart.connect":("Turn on heart rate","تفعيل معدل نبض القلب"),"heart.latest":("Latest","آخر قراءة"),"heart.resting":("Resting","وقت الراحة"),"heart.average":("Average heart rate","متوسط نبض القلب"),
"heart.empty":("No heart rate readings in Apple Health yet. They come from a watch or sensor that saves to Health, and reading must be allowed in the Health app.","لا توجد قراءات لنبض القلب في تطبيق «صحتي» بعد. تأتي القراءات من ساعة أو مستشعر يحفظ في «صحتي»، ويجب السماح بالقراءة من تطبيق «صحتي»."),
"heart.footer":("Read from Apple Health and shown for your information only. This app is not a medical device.","تُقرأ من تطبيق «صحتي» وتُعرض للعلم فقط. هذا التطبيق ليس جهازًا طبيًا."),
"unit.bpm %lld":({"one":"%lld bpm","other":"%lld bpm"},plural_ar("%lld نبضة/د","%lld نبضة/د","%lld نبضة/د","%lld نبضة/د","%lld نبضة/د","%lld نبضة/د")),
"settings.heart":("Show heart rate","عرض معدل نبض القلب"),
"settings.heart.footer":("Reads heart rate from Apple Health for the Progress screen and, if you choose, your reports. The app does not save the readings.","يقرأ نبض القلب من تطبيق «صحتي» لشاشة التقدم، ولتقاريرك إن اخترت ذلك. لا يحفظ التطبيق هذه القراءات."),
"settings.voice":("Spoken coach","المدرب الصوتي"),
"report.open":("Create a report","إنشاء تقرير"),"report.title":("Progress report","تقرير التقدم"),
"report.period":("Period","الفترة"),"report.period.week":("Last 7 days","آخر 7 أيام"),"report.period.month":("Last 30 days","آخر 30 يومًا"),"report.period.all":("All time","كل الفترة"),
"report.includeHeart":("Include heart rate","تضمين نبض القلب"),
"report.section.activity":("Active minutes","الدقائق النشطة"),"report.section.focus":("Workout types","أنواع التمارين"),"report.section.weekdays":("Workouts by weekday","التمارين حسب أيام الأسبوع"),"report.section.details":("Details","التفاصيل"),
"report.consistency":("Consistency","الالتزام"),"report.activeDays":("Active days","الأيام النشطة"),"report.plannedDays":("Active days of planned days","الأيام النشطة من الأيام المخططة"),
"report.average":("Average workout","متوسط التمرين"),"report.longest":("Longest workout","أطول تمرين"),"report.muscles":("Main muscles trained","أهم العضلات المدرَّبة"),
"report.footer %@":("Created with Workout Daily on %@. A record of activity logged in the app, not medical advice.","أُنشئ بتطبيق Workout Daily في %@. سجل للنشاط المدوَّن في التطبيق وليس نصيحة طبية."),
"report.share.image":("Share as picture","مشاركة كصورة"),"report.share.pdf":("Share as PDF","مشاركة كملف PDF"),"report.share.text":("Share as text","مشاركة كنص"),
"report.note":("The report is made on your phone. It goes only where you share it, for example to a trainer or a doctor, or to social media.","يُنشأ التقرير على هاتفك، ولا يذهب إلا إلى حيث تشاركه، مثل مدرب أو طبيب أو وسائل التواصل."),
"paywall.benefit.quick":("Every quick workout, including 15 and 20 minutes","كل التمارين السريعة، ومنها 15 و20 دقيقة"),
})

S.update({
"challenge.title":("This week’s challenge","تحدي هذا الأسبوع"),"challenge.done":("Done. Well earned.","تم. أحسنت."),
"challenge.goal.workouts %lld":({"one":"Finish %lld workout","other":"Finish %lld workouts"},plural_ar("أكمل %lld تمرين","أكمل تمرينًا واحدًا","أكمل تمرينين","أكمل %lld تمارين","أكمل %lld تمرينًا","أكمل %lld تمرين")),
"challenge.goal.minutes %lld":({"one":"Be active for %lld minute","other":"Be active for %lld minutes"},plural_ar("تمرّن %lld دقيقة","تمرّن دقيقة واحدة","تمرّن دقيقتين","تمرّن %lld دقائق","تمرّن %lld دقيقة","تمرّن %lld دقيقة")),
"challenge.goal.quick %lld":({"one":"Do %lld quick workout","other":"Do %lld quick workouts"},plural_ar("أنجز %lld تمرين سريع","أنجز تمرينًا سريعًا واحدًا","أنجز تمرينين سريعين","أنجز %lld تمارين سريعة","أنجز %lld تمرينًا سريعًا","أنجز %lld تمرين سريع")),
"challenge.daysLeft %lld":({"one":"%lld day left","other":"%lld days left"},plural_ar("لم يبقَ أي يوم","بقي يوم واحد","بقي يومان","بقيت %lld أيام","بقي %lld يومًا","بقي %lld يوم")),
"challenge.won %lld":({"one":"%lld weekly challenge completed so far","other":"%lld weekly challenges completed so far"},plural_ar("لم تكمل أي تحدٍّ أسبوعي بعد","أكملت تحديًا أسبوعيًا واحدًا حتى الآن","أكملت تحديين أسبوعيين حتى الآن","أكملت %lld تحديات أسبوعية حتى الآن","أكملت %lld تحديًا أسبوعيًا حتى الآن","أكملت %lld تحدٍّ أسبوعي حتى الآن")),
"intent.quick.title":("Start a quick workout","ابدأ تمرينًا سريعًا"),"intent.quick.description":("Opens the quick workouts.","يفتح التمارين السريعة."),
"intent.today.title":("Open today’s workout","افتح تمرين اليوم"),"intent.today.description":("Opens today’s workout.","يفتح تمرين اليوم."),
"intent.progress.title":("Show my progress","اعرض تقدمي"),"intent.progress.description":("Opens your progress.","يفتح صفحة تقدمك."),
"settings.healthSave":("Save workouts to Health","حفظ التمارين في «صحتي»"),
"settings.healthSave.footer":("Adds each finished workout to Apple Health with its start and end time. No calories or other estimates are added.","يضيف كل تمرين مكتمل إلى تطبيق «صحتي» مع وقت بدايته ونهايته. لا تُضاف سعرات حرارية أو تقديرات أخرى."),
"report.share.card":("Share a square card","مشاركة بطاقة مربعة"),
})

out={"sourceLanguage":"en","strings":{},"version":"1.0"}
def unit(value):
    if isinstance(value, dict):
        return {"variations":{"plural":{form:{"stringUnit":{"state":"translated","value":text}} for form,text in value.items()}}}
    return {"stringUnit":{"state":"translated","value":value}}
for k in sorted(S):
    en,ar=S[k]
    out["strings"][k]={"extractionState":"manual","localizations":{"ar":unit(ar),"en":unit(en)}}
json.dump(out,open("FitStart/Resources/Localizable.xcstrings","w"),ensure_ascii=False,indent=2,sort_keys=True)
used=subprocess.run(r'''grep -rhE '"[a-z][A-Za-z0-9]*(\.[A-Za-z0-9]+)+' FitStart --include=*.swift | grep -vE 'accessibilityIdentifier|verbatim:' | grep -oE '"[a-z][A-Za-z0-9]*(\.[A-Za-z0-9]+)+( \\\([^"]*\))?"' | sort -u''',shell=True,capture_output=True,text=True).stdout.split("\n")
norm=lambda k: re.sub(r'%(lld|@)','%',k)
have={norm(k) for k in S}
skip=re.compile(r'^(debug|settings\.(soundCues|appearance|bodyFigure|stepsEnabled|stepGoal|heartEnabled|voiceCues|chartStyle|favorites|healthSave)$)|^link\.|fill|^figure|^chart|^list\.|^exclam|^square|circle|^moon|^arrow|^bed\.|^wifi\.|^slider|^waveform|^text\.quote|^doc\.|^photo|^books|^play\.(circle|library|build\.start)|^bolt|^medal|^stopwatch|^trophy|^heart$|^lock|^line\.3|^graph\.style$|^chevron\.|^calendar\.badge|^checkmark|^externaldrive|^pro\.(monthly|yearly)$|^workout-in-progress|^cue-|^b\d')
missing=[]
for u in used:
    u=u.strip('"')
    if not u or skip.search(u): continue
    n=re.sub(r'\\\((?:[^()]|\([^()]*\))*\)','%',u)
    if n not in have: missing.append(u)
print("missing:",missing)
usednorm={re.sub(r'\\\((?:[^()]|\([^()]*\))*\)','%',u.strip('"')) for u in used}
print("unused:",[k for k in S if norm(k) not in usednorm and not k.startswith("muscle.")])
if missing: sys.exit(1)
