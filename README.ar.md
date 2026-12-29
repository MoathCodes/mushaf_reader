# mushaf_reader

حزمة Flutter تعرض صفحات مصحف المدينة النبوية كما طُبعت، سطرًا بسطر. وأنت تبني
التطبيق حولها: ألوانك، وعلاماتك المرجعية، وتلاواتك.

[English](https://github.com/MoathCodes/mushaf_reader/blob/main/README.md) ·
[الانتقال إلى 0.4.0](https://github.com/MoathCodes/mushaf_reader/blob/main/MIGRATION.md) ·
[الخطوط](https://github.com/MoathCodes/mushaf_reader/blob/main/FONTS.md)

![صفحتان متقابلتان مع تمييز الآية ٢٥٥ من سورة البقرة](https://raw.githubusercontent.com/MoathCodes/mushaf_reader/main/doc/reader.png)

- الصفحات الـ604 كلها، على أي مقاس شاشة، صفحةً أو صفحتين معًا
- النقر والضغط المطوّل على كل آية، مع تمييزها
- الانتقال إلى صفحة أو آية أو سورة أو جزء أو حزب، والتنقّل من آية إلى آية
- مربع بحث واحد يفهم `2:255` و`البقرة ٢٥٥` و`الجزء ٥` و`kahf` وأي كلمات
- مقاطع من بضع آيات، لبطاقة أو درس
- تعمل بلا إنترنت، ولا تكتب شيئًا على الجهاز
- يقرؤها قارئ الشاشة آيةً آية، بالعربية أو الإنجليزية

## البداية

```bash
flutter pub add mushaf_reader
```

```dart
import 'package:flutter/material.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

void main() => runApp(
  MaterialApp(
    home: Scaffold(
      body: SafeArea(
        child: MushafReader(onAyahTap: (ayah) => debugPrint(ayah.reference)),
      ),
    ),
  ),
);
```

لا تحتاج إلى أي إعداد. وإن أردت تجنّب الإطار الأول الفارغ فحمّل البيانات قبل
`runApp`:

```dart
WidgetsFlutterBinding.ensureInitialized();
await MushafReaderLibrary.ensureInitialized();
```

[المثال](https://github.com/MoathCodes/mushaf_reader/tree/main/example) قارئ صغير
فيه بحث وفهرس ووضع داكن وتنقّل بأسهم لوحة المفاتيح.

## التنقّل

أنشئ متحكّمًا واحدًا، ومرّره إلى القارئ، وأغلقه مع شاشتك.

```dart
final controller = MushafReaderController(initialPage: 50);

MushafReader(controller: controller);

controller.nextPage(animate: true);
controller.jumpToPage(293);
await controller.jumpToSurah(18); // وكذلك jumpToJuz و jumpToHizb
await controller.jumpToAyah(262, select: true); // ينتقل إلى الآية ويميّزها
await controller.selectNextAyah(); // يقلب الصفحة عند الحاجة
```

لكل آية رقم من 1 إلى 6236، و`AyahReference` يحوّل بين الرقمين:

```dart
const AyahReference(surah: 2, ayah: 255).id; // 262
AyahReference.fromId(262); // 2:255
```

اجعل النص المحيط بالقارئ يستمع إلى `controller.page`، فهو يتغيّر مع الصفحة فقط، لا
مع كل تمييز:

```dart
ListenableBuilder(
  listenable: controller.page,
  builder: (context, _) => Text('صفحة ${controller.currentPage}'),
);
```

احفظ موضع القراءة من `onPageSettled`، فهو يُستدعى بعد أن تتوقف الصفحة عن الحركة:

```dart
MushafReader(controller: controller, onPageSettled: savePage);
```

## البحث

```dart
final results = await controller.search('البقرة ٢٥٥');

for (final result in results) {
  switch (result.kind) {
    case QuranSearchKind.ayah:
      print(result.ayah!.readableText);
    case QuranSearchKind.surah:
      print(result.surah!.displayName);
    case QuranSearchKind.juz || QuranSearchKind.hizb || QuranSearchKind.page:
      print('${result.kind.name} ${result.number}');
  }
}
```

يتجاهل البحث التشكيل واختلاف الرسم، ويقبل الأرقام العربية والفارسية واللاتينية.
و`searchAyahs` يبحث في النص وحده، و`searchSurahs` و`searchJuzs` و`searchHizbs` ترشّح
قائمة تعرضها أنت.

## صفحتان معًا

```dart
LayoutBuilder(
  builder: (context, size) => MushafReader(
    controller: controller,
    pagesPerViewport: size.maxWidth > size.maxHeight * 1.2 ? 2 : 1,
  ),
);
```

تبقى الصفحة المعروضة نفسها عند تغيّر عدد الصفحات أو المقاس.

## المظهر

النص أسود على الفاتح وأبيض على الداكن. ويُعرف الوضع الداكن من كون النص المحيط
بالقارئ فاتحًا، كما في `Scaffold` داكن. ويمكنك تغيير أي جزء:

```dart
MushafReader(
  style: MushafStyle.modify(
    ayah: (style) => style.copyWith(color: Colors.brown.shade900),
    activeAyah: (style) => style.copyWith(backgroundColor: Colors.amber),
    juz: (style) => style.copyWith(color: Colors.green),
    backgroundColor: const Color(0xFFFFFBF0),
  ),
);
```

ولاستبدال زخرفة اسم السورة بصورة من عندك استخدم `surahHeaderImage`
و`surahHeaderImageDark`، وتقبلان `.svg` و`.svg.vec` المجهّزة مسبقًا والصور العادية.
ولرسم الزخرفة بنفسك بألوان تطبيقك استخدم `surahHeaderBuilder`، فيصلك العرض المتاح واسم
السورة لتضعه في مكانه.

تتّسع الصفحة دائمًا لمساحتها، فتظهر كاملة بلا تمرير. و`MushafScale(readingBoost: 1.1)`
تكبّرها حتى تملأ العرض، وعندها تُمرَّر إلى أعلى وأسفل. ويمكن للقارئ التكبير بمفتاح
Ctrl أو ⌘ مع عجلة الفأرة أو `+` و`-` و`0`، أو بإصبعين على لوحة اللمس. ولإيقاف ذلك
استخدم `enablePointerZoom: false`.

## التحميل والأخطاء

لا يعرض القارئ شيئًا أثناء التحميل، وإن فشل عرض رسالة قصيرة وزرًّا لإعادة المحاولة.
ويمكنك استبدالهما:

```dart
MushafReader(
  loadingWidget: const Center(child: CircularProgressIndicator()),
  errorBuilder: (context, error, retry) =>
      TextButton(onPressed: retry, child: const Text('إعادة المحاولة')),
);
```

## قارئ الشاشة

تُقرأ كل آية بنصّها العربي ورقمها، ويمكن النقر عليها والضغط عليها مطوّلًا. وتتبع
أسماء الصفحات والسور والأجزاء لغة التطبيق، العربية أو الإنجليزية. ولإضافة لغة أخرى
وسّع `MushafLabels`:

```dart
class TurkishLabels extends MushafLabels {
  const TurkishLabels();

  @override
  String page(int number) => 'Sayfa $number';
}

MushafLabelsScope(labels: const TurkishLabels(), child: MushafReader());
```

## الأجزاء

| الويدجت | ما تعرضه |
| ------- | -------- |
| `MushafReader` | صفحات تُقلَّب بالسحب |
| `MushafPage` | صفحة واحدة |
| `MushafPageRange` | بضع آيات، من صفحة أو أكثر |
| `AyahWidget` | آية واحدة |
| `SurahHeaderWidget` و`SurahNameWidget` | زخرفة السورة، أو اسمها |
| `BasmalahWidget` و`JuzWidget` و`PageNumberWidget` | البسملة، واسم الجزء، ورقم الصفحة |

```dart
MushafPageRange.contiguous(
  startAyahId: const AyahReference(surah: 1, ayah: 6).id!,
  endAyahId: const AyahReference(surah: 2, ayah: 4).id!,
);
```

يعطيك `MushafReader` عند النقر كائن `Ayah` كاملًا. أما `MushafPage` فتعطيك رقم الآية،
و`controller.getAyah(number)` يأتيك بالباقي.

## الحجم والمنصّات

| | |
| - | - |
| ما يُضاف إلى تطبيقك | نحو 60 ميغابايت، معظمها خطوط الصفحات الـ604 |
| الذاكرة | نحو 0.2 ميغابايت لكل صفحة جديدة. وقراءة الصفحات كلها أخذت 106 ميغابايت على لينكس |
| جُرّبت على | أندرويد (محاكي) ولينكس |

ليس في الحزمة شيفرة خاصة بمنصّة، فيُتوقّع أن تعمل على iOS وmacOS وويندوز، لكن لم
يجرّبها أحد بعد. أما الويب فلا يناسبها، لأن Flutter ينزّل هناك الخطوط الـ604 كلها قبل
عرض أول صفحة.

## ما ليس فيها

التلاوة والتفسير والترجمات والعلامات المرجعية والإعدادات. وتجد في الحزمة `Ayah`
و`Surah` و`Juz` و`Hizb` وأرقام الآيات لتربط بها ما تبنيه.

## الترخيص

الشيفرة مرخّصة برخصة [MIT](LICENSE). أما الخطوط **فلا** تشملها هذه الرخصة، فتصاميمها
لمجمع الملك فهد لطباعة المصحف الشريف. اقرأ [FONTS.md](FONTS.md) قبل نشر تطبيق يستخدمها.
