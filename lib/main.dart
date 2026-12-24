import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const neon = Color(0xFF39FF14);
const cats = {'f': '🏳️ خمن المنتخب من علمه', 'p': '👟 خمن اللاعب من مسيرته', 'q': '🧠 معلومات كرة القدم', 'c': '🏆 الأندية والبطولات'};
const levels = ['سهل', 'متوسط', 'صعب', 'أسطوري'];
const avatars = ['⚽', '🦁', '🦅', '🐺', '🧤', '👑'];
late SharedPreferences store;
late List questions;

int getI(String k) => store.getInt(k) ?? 0;
Future<void> add(String k, int v) => store.setInt(k, getI(k) + v);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  store = await SharedPreferences.getInstance();
  questions = jsonDecode(await rootBundle.loadString('assets/questions.json'));
  runApp(MaterialApp(
    title: 'FOOTBALL CHALLENGE',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(primary: neon, onPrimary: Colors.black)),
    builder: (_, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
    home: const Home(),
  ));
}

Widget page(String title, List<Widget> children) => Scaffold(
      appBar: AppBar(title: Text(title), backgroundColor: Colors.black),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: children)),
    );

Widget big(String text, VoidCallback? onTap) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(60)),
          onPressed: onTap,
          child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
    );

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  Future<void> open(Widget w) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final claimed = store.getString('daily') == today;
    return page('⚽ FOOTBALL CHALLENGE', [
      Text('🪙 ${getI('coins')}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 32, color: neon)),
      big('تحديات أوف لاين', () => open(const Categories())),
      big('الملف الشخصي', () => open(const Profile())),
      big('الإعدادات', () => open(const Settings())),
      big(claimed ? 'استلمت مكافأة اليوم ✓' : 'المكافأة اليومية: 20 🪙', claimed ? null : () async {
        await store.setString('daily', today);
        await add('coins', 20);
        setState(() {});
      }),
    ]);
  }
}

class Categories extends StatelessWidget {
  const Categories({super.key});
  @override
  Widget build(BuildContext context) => page('اختر التحدي', [
        for (final c in cats.entries)
          big(c.value, () => Navigator.push(context, MaterialPageRoute(builder: (_) => page(c.value, [
                    for (var l = 0; l < 4; l++)
                      Builder(builder: (ctx) => big(levels[l], () => Navigator.push(ctx,
                          MaterialPageRoute(builder: (_) => Quiz(c.key, l))))),
                  ])))),
      ]);
}

class Quiz extends StatefulWidget {
  final String cat;
  final int level;
  const Quiz(this.cat, this.level, {super.key});
  @override
  State<Quiz> createState() => _QuizState();
}

class _QuizState extends State<Quiz> {
  late final List list = questions.where((q) => q[0] == widget.cat && q[1] == widget.level).toList()..shuffle();
  late List<String> options;
  final hidden = <String>{};
  int index = 0, lives = 3, score = 0, right = 0, time = 15;
  String? picked;
  bool done = false;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    options = List<String>.from(list[index].sublist(3))..shuffle();
    hidden.clear();
    picked = null;
    time = 15;
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => time--);
      if (time <= 0) answer('');
    });
  }

  void answer(String a) {
    if (picked != null) return;
    timer?.cancel();
    if (store.getBool('sound') ?? true) SystemSound.play(SystemSoundType.click);
    setState(() {
      picked = a;
      if (a == list[index][3]) {
        right++;
        score += [10, 20, 30, 50][widget.level];
      } else {
        lives--;
      }
    });
  }

  Future<void> next() async {
    if (lives > 0 && index < list.length - 1) {
      setState(() {
        index++;
        load();
      });
      return;
    }
    setState(() => done = true);
    await add('points', score);
    await add('coins', score ~/ 5);
    if (lives > 0) await add('completed', 1);
    if (lives > 0 && right * 2 > list.length) await add('wins', 1);
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (done) {
      return page('النتيجة', [
        Text('الإجابات الصحيحة: $right من ${list.length}\nالنقاط: $score\nالعملات: ${score ~/ 5}',
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 24)),
        big('رجوع', () => Navigator.pop(context)),
      ]);
    }
    final q = list[index];
    return page('${'❤️' * lives}   ⏱ $time', [
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(border: Border.all(color: neon, width: 2), borderRadius: BorderRadius.circular(16)),
        child: Text(q[2], textAlign: TextAlign.center, style: TextStyle(fontSize: widget.cat == 'f' ? 90 : 22)),
      ),
      for (final o in options)
        if (!hidden.contains(o))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  foregroundColor: Colors.white,
                  backgroundColor: picked == null ? null : o == q[3] ? Colors.green.shade800 : o == picked ? Colors.red.shade800 : null),
              onPressed: () => answer(o),
              child: Text(o, style: const TextStyle(fontSize: 18)),
            ),
          ),
      if (picked == null)
        big('حذف إجابتين (10 🪙)', getI('coins') < 10 || hidden.isNotEmpty ? null : () async {
          final wrong = options.where((o) => o != q[3]).take(2).toList();
          setState(() => hidden.addAll(wrong));
          await add('coins', -10);
          if (mounted) setState(() {});
        })
      else
        big('التالي', next),
    ]);
  }
}

class Profile extends StatefulWidget {
  const Profile({super.key});
  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  @override
  Widget build(BuildContext context) {
    final a = getI('avatar');
    return page('الملف الشخصي', [
      Text(avatars[a], textAlign: TextAlign.center, style: const TextStyle(fontSize: 80)),
      big('تغيير الصورة', () async {
        await store.setInt('avatar', (a + 1) % avatars.length);
        setState(() {});
      }),
      TextFormField(
          initialValue: store.getString('name') ?? '',
          decoration: const InputDecoration(labelText: 'اسم اللاعب'),
          onChanged: (v) => store.setString('name', v)),
      for (final row in [
        'المستوى: ${getI('points') ~/ 100 + 1}',
        'مجموع النقاط: ${getI('points')}',
        'الانتصارات: ${getI('wins')}',
        'التحديات المكتملة: ${getI('completed')}',
      ])
        ListTile(title: Text(row)),
    ]);
  }
}

class Settings extends StatefulWidget {
  const Settings({super.key});
  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  @override
  Widget build(BuildContext context) => page('الإعدادات', [
        SwitchListTile(
            title: const Text('صوت النقر'),
            value: store.getBool('sound') ?? true,
            onChanged: (v) async {
              await store.setBool('sound', v);
              setState(() {});
            }),
        big('مسح كل التقدم', () async {
          final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
                title: const Text('هل أنت متأكد؟'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                  TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('مسح')),
                ],
              ));
          if (ok == true) await store.clear();
          if (mounted) setState(() {});
        }),
      ]);
}
